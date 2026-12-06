# Shared logic for the Astral Party Thai Mod launcher (window, command line, diagnostics).
# Dot-source this file. It defines constants and functions only.

$AppId = "2622000"
$ModVersion = "1.4.2"
$ModRepo = "runarissu/Astral-Party-Thai-Mod"
$GameExeRel = "8vJXnINT\AstralParty_INT.exe"
$GameProcessName = "AstralParty_INT"
$ModRoot = $PSScriptRoot
$LocalLow = Join-Path $env:USERPROFILE "AppData\LocalLow\feimo\AstralParty_INT"
$DataDir = Join-Path $env:APPDATA "AstralPartyThai"
$SettingsPath = Join-Path $DataDir "settings.json"
$LogPath = Join-Path $DataDir "launcher.log"
$InstallerPath = Join-Path $ModRoot "install.ps1"
$LauncherBat = Join-Path $ModRoot "Launch Astral Party Thai.bat"
$InstallLogPath = Join-Path $env:TEMP "astral-party-thai-install.log"
# Present while a restore is waiting for Steam to put the original DLL back.
$RestoreMarkerPath = Join-Path $DataDir "restore-pending"

function Write-AppLog([string]$Message) {
    New-Item -ItemType Directory -Path $DataDir -Force | Out-Null
    Add-Content -LiteralPath $LogPath -Encoding UTF8 -Value ("{0} {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Message)
}

function Get-Settings {
    $s = [pscustomobject]@{ LaunchMode = "steam"; GameDir = ""; CloseOnPlay = $false }
    if (Test-Path -LiteralPath $SettingsPath -PathType Leaf) {
        try {
            $saved = Get-Content -LiteralPath $SettingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($name in "LaunchMode", "GameDir", "CloseOnPlay") {
                if ($null -ne $saved.$name) { $s.$name = $saved.$name }
            }
        } catch {
            Write-AppLog "Settings file unreadable, using defaults: $($_.Exception.Message)"
        }
    }
    $s
}

function Save-Settings($settings) {
    New-Item -ItemType Directory -Path $DataDir -Force | Out-Null
    $settings | ConvertTo-Json | Set-Content -LiteralPath $SettingsPath -Encoding UTF8
}

function Read-Acf($path) {
    $values = @{}
    foreach ($m in [regex]::Matches((Get-Content -LiteralPath $path -Raw), '"(\w+)"\s+"([^"]*)"')) {
        if (-not $values.ContainsKey($m.Groups[1].Value)) { $values[$m.Groups[1].Value] = $m.Groups[2].Value }
    }
    $values
}

function Get-SteamLibraries {
    $roots = @()
    $steamPath = (Get-ItemProperty "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue).SteamPath
    if ($steamPath) { $roots += ($steamPath -replace '/', '\') }
    foreach ($v in "ProgramFiles(x86)", "ProgramFiles") {
        $p = [Environment]::GetEnvironmentVariable($v)
        if ($p) { $roots += "$p\Steam" }
    }
    $libs = @()
    foreach ($r in ($roots | Select-Object -Unique)) {
        if (-not (Test-Path -LiteralPath "$r\steamapps")) { continue }
        $libs += $r
        $vdf = "$r\steamapps\libraryfolders.vdf"
        if (Test-Path -LiteralPath $vdf) {
            foreach ($m in [regex]::Matches((Get-Content -LiteralPath $vdf -Raw), '"path"\s+"([^"]+)"')) {
                $libs += ($m.Groups[1].Value -replace '\\\\', '\')
            }
        }
    }
    $libs | Select-Object -Unique
}

# Returns Dir, Manifest, BuildId and Updating for the installed game, or $null when not found.
function Get-GameInstall($settings) {
    $dir = $null
    $manifest = $null
    if ($settings.GameDir -and (Test-Path -LiteralPath (Join-Path $settings.GameDir "8vJXnINT"))) {
        $dir = $settings.GameDir.TrimEnd('\')
        $acf = Join-Path (Split-Path -Parent (Split-Path -Parent $dir)) "appmanifest_$AppId.acf"
        if (Test-Path -LiteralPath $acf -PathType Leaf) { $manifest = Read-Acf $acf }
    } else {
        foreach ($lib in Get-SteamLibraries) {
            $acf = "$lib\steamapps\appmanifest_$AppId.acf"
            if (Test-Path -LiteralPath $acf -PathType Leaf) {
                $manifest = Read-Acf $acf
                $dir = "$lib\steamapps\common\$($manifest.installdir)"
                break
            }
        }
    }
    if (-not $dir -or -not (Test-Path -LiteralPath (Join-Path $dir "8vJXnINT"))) { return $null }
    $updating = (-not $manifest) -or ($manifest.StateFlags -ne "4") -or ($manifest.buildid -ne $manifest.TargetBuildID)
    [pscustomobject]@{ Dir = $dir; Manifest = $manifest; BuildId = $manifest.buildid; Updating = $updating }
}

function Get-BundleCache($gameDir) {
    $c = Join-Path $gameDir "8vJXnINT\AstralParty_INT_Data\com.unity.addressables\AssetBundles"
    if (Test-Path -LiteralPath $c) { return $c }
    $c = Join-Path $LocalLow "com.unity.addressables\AssetBundles"
    if (Test-Path -LiteralPath $c) { return $c }
    $null
}

function Read-Lines($path) {
    Get-Content -LiteralPath $path | Where-Object { $_.Trim() } | ForEach-Object { $_.Trim() }
}

function Get-Sha256($path) {
    $stream = [IO.File]::OpenRead($path)
    try {
        ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($stream))).Replace("-", "").ToLowerInvariant()
    } finally {
        $stream.Dispose()
    }
}

function Test-SameFile($a, $b) {
    (Test-Path -LiteralPath $a -PathType Leaf) -and (Test-Path -LiteralPath $b -PathType Leaf) -and ((Get-Sha256 $a) -eq (Get-Sha256 $b))
}

# mod = the Thai-patched bundle, vanilla = the original bundle, unknown = neither (game updated), missing = no file
function Get-DllBundleState($dst, $entry) {
    if (-not (Test-Path -LiteralPath $dst -PathType Leaf) -or -not $entry) { return "missing" }
    $h = Get-Sha256 $dst
    if ($h -eq $entry.mod_sha256) { return "mod" }
    if ($entry.previous_mod_sha256 -contains $h) { return "outdated" }
    if ($h -eq $entry.vanilla_sha256) { return "vanilla" }
    "unknown"
}

# State: NoGame, Updating, Ready, NotApplied, NeedsRepair, GameUpdated
function Get-ModState($game) {
    $r = [pscustomobject]@{ State = "NoGame"; Build = ""; Dll = "missing"; TranslationFiles = $false; Detail = "" }
    if (-not $game) {
        $r.Detail = "ไม่พบ Astral Party ใน Steam ตั้งค่าโฟลเดอร์เกมได้ที่หน้าตั้งค่า"
        return $r
    }
    $r.Build = $game.BuildId
    if ($game.Updating) {
        $r.State = "Updating"
        $r.Detail = "Steam กำลังอัปเดตเกม รอให้เสร็จก่อนแล้วเปิดใหม่"
        return $r
    }
    $cache = Get-BundleCache $game.Dir
    if (-not $cache) {
        $r.Detail = "ไม่พบโฟลเดอร์ข้อมูลของเกม ให้เปิดเกมผ่าน Steam อย่างน้อย 1 ครั้ง"
        return $r
    }
    $hashes = Get-Content -LiteralPath (Join-Path $ModRoot "bundles\hotupdate_dll\_bundle_hashes.json") -Raw | ConvertFrom-Json
    $paths = @(Read-Lines (Join-Path $ModRoot "bundles\hotupdate_dll\_cache_paths.txt"))
    $states = @($paths | ForEach-Object { Get-DllBundleState (Join-Path $cache "$_\__data") $hashes.$_ })
    if ($states -contains "unknown" -or $states -contains "missing") { $r.Dll = "unknown" }
    elseif (($states | Select-Object -Unique).Count -eq 1) { $r.Dll = $states[0] }
    else { $r.Dll = "mixed" }
    $r.TranslationFiles = (Test-SameFile (Join-Path $ModRoot "data\clean_thai.tsv") (Join-Path $LocalLow "clean_thai.tsv")) -and
                          (Test-SameFile (Join-Path $ModRoot "data\localization_Thai.xml") (Join-Path $LocalLow "localization_Thai.xml"))
    switch ($r.Dll) {
        "mod" {
            if ($r.TranslationFiles) { $r.State = "Ready" }
            elseif (Test-Path -LiteralPath $RestoreMarkerPath) { $r.State = "RestorePending"; $r.Detail = "กำลังถอนม็อด รอ Steam คืนไฟล์เกม" }
            else { $r.State = "NeedsRepair"; $r.Detail = "ไฟล์แปลไทยไม่ครบ กดซ่อมม็อดเพื่อแก้" }
        }
        "vanilla" {
            $r.State = "NotApplied"
            $r.Detail = "ยังไม่ได้ติดตั้งม็อด"
            Remove-Item -LiteralPath $RestoreMarkerPath -Force -ErrorAction SilentlyContinue
        }
        "outdated" { $r.State = "NeedsRepair"; $r.Detail = "มีม็อดเวอร์ชันใหม่กว่า กดเล่นเกมเพื่ออัปเดตม็อดอัตโนมัติ" }
        "mixed" { $r.State = "NeedsRepair"; $r.Detail = "ไฟล์ม็อดติดตั้งไม่ครบ กดซ่อมม็อดเพื่อแก้" }
        default {
            $r.State = "GameUpdated"
            $r.Detail = "เกมมีการอัปเดตที่ม็อดยังไม่รองรับ รอการอัปเดตม็อดก่อนติดตั้ง"
        }
    }
    $r
}

function Test-GameRunning {
    [bool](Get-Process -Name $GameProcessName -ErrorAction SilentlyContinue)
}

function Test-Admin {
    ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function ConvertTo-PsLiteral([string]$value) {
    "'" + $value.Replace("'", "''") + "'"
}

# Starts install.ps1 for the given game folder in a hidden PowerShell that writes its output to $InstallLogPath.
# Returns the process (exit code = install result). Elevates via UAC unless -NoElevate or already admin.
function Start-InstallerProcess($game, [switch]$NoElevate) {
    if (Test-Path -LiteralPath $InstallLogPath) { Remove-Item -LiteralPath $InstallLogPath -Force }
    $wrapper = Join-Path $env:TEMP ("astral-party-thai-run-{0}.ps1" -f [guid]::NewGuid().ToString("N"))
    $log = ConvertTo-PsLiteral $InstallLogPath
    $body = @"
`$LASTEXITCODE = 0
try {
    & $(ConvertTo-PsLiteral $InstallerPath) -GameDir $(ConvertTo-PsLiteral $game.Dir) *>&1 | Out-File -LiteralPath $log -Encoding utf8
    `$code = `$LASTEXITCODE
    if (`$null -eq `$code) { `$code = 0 }
    exit `$code
} catch {
    `$_ | Out-String | Out-File -LiteralPath $log -Encoding utf8 -Append
    exit 1
}
"@
    Set-Content -LiteralPath $wrapper -Value $body -Encoding UTF8
    $argList = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden", "-File", "`"$wrapper`"")
    if ((Test-Admin) -or $NoElevate) {
        Start-Process -FilePath "powershell.exe" -ArgumentList $argList -WindowStyle Hidden -PassThru
    } else {
        Start-Process -FilePath "powershell.exe" -ArgumentList $argList -Verb RunAs -WindowStyle Hidden -PassThru
    }
}

# Deletes the translation files this mod placed in LocalLow. Returns the names removed.
function Remove-TranslationFiles {
    $removed = @()
    foreach ($name in "clean_thai.tsv", "localization_Thai.xml") {
        $f = Join-Path $LocalLow $name
        if (Test-Path -LiteralPath $f -PathType Leaf) { Remove-Item -LiteralPath $f -Force; $removed += $name }
    }
    $removed
}

# Thai is enabled only for games started here: the patched DLL checks ASTRAL_PARTY_THAI=1.
# Steam's own launch does not set it, so the same install shows the original language there.
function Ensure-SteamRunning {
    if (Get-Process -Name steam -ErrorAction SilentlyContinue) { return }
    Start-Process "steam://open/main"
    for ($i = 0; $i -lt 60; $i++) {
        Start-Sleep -Seconds 1
        if (Get-Process -Name steam -ErrorAction SilentlyContinue) { Start-Sleep -Seconds 5; return }
    }
    throw "Steam did not start. Open Steam, then launch again."
}

# Localization bundle: the Thai copy lives only in session\localization and is swapped into the game cache
# while the game runs through the launcher. The original is restored when the game closes.
$LocRel = "f138d1971657be74d0155ab4d3cae489\88832ae14730ab412af613c096a0330a\__data"
$LocModPath = Join-Path $ModRoot "session\localization\$LocRel"
$SessionDir = Join-Path $DataDir "session"
$LocBackupPath = Join-Path $SessionDir "localization-original.bin"

function Get-LocTarget($game) {
    $cache = Get-BundleCache $game.Dir
    if ($cache) { Join-Path $cache $LocRel }
}

function Enable-SessionLocalization($game) {
    $target = Get-LocTarget $game
    if (-not $target -or -not (Test-Path -LiteralPath $target -PathType Leaf)) { throw "Localization bundle not found in the game cache. Launch the game once in Steam." }
    New-Item -ItemType Directory -Path $SessionDir -Force | Out-Null
    if ((Get-Sha256 $target) -ne (Get-Sha256 $LocModPath)) {
        Copy-Item -LiteralPath $target -Destination $LocBackupPath -Force
        Copy-Item -LiteralPath $LocModPath -Destination $target -Force
    }
}

function Restore-OriginalLocalization($game) {
    $target = Get-LocTarget $game
    if (-not $target -or -not (Test-Path -LiteralPath $LocBackupPath -PathType Leaf)) { return }
    if ((Get-Sha256 $target) -eq (Get-Sha256 $LocModPath)) { Copy-Item -LiteralPath $LocBackupPath -Destination $target -Force }
}

# Hidden watcher: after the game has closed (30 s, so a Steam relaunch does not count), restores the original bundle.
function Start-LocalizationWatcher($game) {
    $watcher = Join-Path $env:TEMP ("astral-party-thai-watch-{0}.ps1" -f [guid]::NewGuid().ToString("N"))
    $body = @"
`$target = $(ConvertTo-PsLiteral (Get-LocTarget $game))
`$backup = $(ConvertTo-PsLiteral $LocBackupPath)
`$mod = $(ConvertTo-PsLiteral $LocModPath)
`$deadline = (Get-Date).AddHours(12)
`$seen = `$false; `$missing = 0; `$waited = 0
while ((Get-Date) -lt `$deadline) {
    Start-Sleep -Seconds 5
    if (Get-Process -Name $GameProcessName -ErrorAction SilentlyContinue) { `$seen = `$true; `$missing = 0 }
    elseif (`$seen) { `$missing += 5; if (`$missing -ge 30) { break } }
    else { `$waited += 5; if (`$waited -ge 180) { break } }
}
if ((Get-FileHash -LiteralPath `$target).Hash -eq (Get-FileHash -LiteralPath `$mod).Hash) { Copy-Item -LiteralPath `$backup -Destination `$target -Force }
Remove-Item -LiteralPath `$MyInvocation.MyCommand.Path -Force -ErrorAction SilentlyContinue
"@
    Set-Content -LiteralPath $watcher -Value $body -Encoding UTF8
    $argList = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden", "-File", "`"$watcher`"")
    Start-Process -FilePath "powershell.exe" -ArgumentList $argList -WindowStyle Hidden
}

# The patched DLL shows Thai only when ASTRAL_PARTY_THAI=1 (set here, never by Steam).
# SteamAppId/SteamGameId make Steamworks treat this as a Steam launch, so it does not relaunch the game and drop the flag.
function Start-Game($game, $settings) {
    Ensure-SteamRunning
    Enable-SessionLocalization $game
    Start-LocalizationWatcher $game
    $exe = Join-Path $game.Dir $GameExeRel
    $env:ASTRAL_PARTY_THAI = "1"
    $env:SteamAppId = $AppId
    $env:SteamGameId = $AppId
    try {
        Start-Process -FilePath $exe -WorkingDirectory (Split-Path -Parent $exe)
    } finally {
        Remove-Item Env:ASTRAL_PARTY_THAI, Env:SteamAppId, Env:SteamGameId -ErrorAction SilentlyContinue
    }
    Write-AppLog "Started game through the launcher (Thai on)"
}

function New-GameShortcut($game) {
    $lnk = Join-Path ([Environment]::GetFolderPath("Desktop")) "Astral Party Thai.lnk"
    $shell = New-Object -ComObject WScript.Shell
    $s = $shell.CreateShortcut($lnk)
    $target = if ($env:ASTRAL_PARTY_EXE) { $env:ASTRAL_PARTY_EXE } else { Join-Path $ModRoot "Astral Party Thai.exe" }
    $s.TargetPath = $target
    $s.WorkingDirectory = Split-Path -Parent $target
    if ($game) { $s.IconLocation = "$(Join-Path $game.Dir $GameExeRel),0" }
    $s.Description = "Astral Party พร้อมแปลไทย"
    $s.Save()
    Write-AppLog "Desktop shortcut created: $lnk"
    $lnk
}

function Get-Diagnostics($settings, $game) {
    $state = Get-ModState $game
    [pscustomobject]@{
        Mode        = $settings.LaunchMode
        GameDir     = if ($game) { $game.Dir } else { "" }
        SteamBuild  = $state.Build
        Updating    = if ($game) { $game.Updating } else { $null }
        State       = $state.State
        DllBundle   = $state.Dll
        TranslationFiles = $state.TranslationFiles
        GameRunning = Test-GameRunning
        Detail      = $state.Detail
        Settings    = $SettingsPath
        Log         = $LogPath
    }
}
