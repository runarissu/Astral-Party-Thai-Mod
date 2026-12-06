# Command-line launcher. Same logic as the window (core.ps1).
# Usage:
#   .\launch.ps1              apply the mod if needed, then start the game
#   .\launch.ps1 -CheckOnly   report the state only (exit 0 = ready)
#   .\launch.ps1 -CreateShortcut   put the launcher shortcut on the Desktop
#   .\launch.ps1 -Direct      start AstralParty_INT.exe instead of Steam
# Exit codes: 0 ok, 1 error or not ready, 2 Steam is still updating the game

param(
    [switch]$CheckOnly,
    [switch]$CreateShortcut,
    [switch]$Direct
)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\core.ps1"

$settings = Get-Settings
if ($Direct) { $settings.LaunchMode = "direct" }
$game = Get-GameInstall $settings
if (-not $game) { Write-Host "Astral Party was not found in Steam."; exit 1 }
if ($game.Updating) { Write-Host "Steam is still updating Astral Party. Launch again when it finishes."; exit 2 }
if ($CreateShortcut) { New-GameShortcut $game | Out-Null; Write-Host "Desktop shortcut created."; exit 0 }

$state = Get-ModState $game
Write-Host "State: $($state.State). $($state.Detail)"
if ($CheckOnly) { if ($state.State -eq "Ready") { exit 0 } else { exit 1 } }
if ($state.State -eq "GameUpdated") { Write-Host "Mod does not support this game version yet."; exit 1 }

if ($state.State -ne "Ready") {
    Write-Host "Applying the Thai mod (approve the Windows prompt)..."
    $proc = Start-InstallerProcess $game
    $proc.WaitForExit()
    if ($proc.ExitCode -ne 0 -and (Test-Path -LiteralPath $InstallLogPath)) { Get-Content -LiteralPath $InstallLogPath -Tail 12 }
    $state = Get-ModState $game
    if ($state.State -ne "Ready") { Write-Host "Mod could not be applied: $($state.Detail)"; exit 1 }
    Write-Host "Mod applied."
}

Start-Game $game $settings
Write-Host "Game started."
exit 0
