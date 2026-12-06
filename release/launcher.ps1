# Astral Party Thai Mod - launcher window.
# Double-click "Launch Astral Party Thai.bat" (or the Desktop shortcut).
# Optional hero image: assets\hero.jpg (cropped to fill). Without it a text wordmark is shown.
# -Diagnose prints the current state and exits (useful for bug reports).

param([switch]$Diagnose)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\core.ps1"

if ($Diagnose) {
    $settings = Get-Settings
    Get-Diagnostics $settings (Get-GameInstall $settings) | Format-List
    exit 0
}

# Sharp text on high-DPI screens: opt this process into per-monitor DPI awareness before any window is created.
Add-Type -Namespace Native -Name Dpi -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr value);'
try { [void][Native.Dpi]::SetProcessDpiAwarenessContext([IntPtr]::new(-4)) } catch { }Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @"
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

public static class Ui {
    public static GraphicsPath Rounded(RectangleF r, float radius) {
        var p = new GraphicsPath();
        float d = radius * 2;
        p.AddArc(r.X, r.Y, d, d, 180, 90);
        p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
        p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
        p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
        p.CloseFigure();
        return p;
    }
}

public class AppForm : Form {
    public AppForm() { DoubleBuffered = true; }
}

// Filled rounded button. Optional icon glyph on the left.
public class RoundButton : Button {
    public Color Fill = Color.FromArgb(91, 91, 214);
    public Color HoverFill = Color.FromArgb(76, 76, 200);
    public Color DisabledFill = Color.FromArgb(226, 229, 238);
    public Color TextColor = Color.White;
    public Color DisabledText = Color.FromArgb(150, 156, 172);
    public Color Border = Color.Transparent;
    public float Radius = 14;
    public string Glyph = "";
    public Font IconFont;
    public bool Vertical;
    public Color IconColor = Color.FromArgb(91, 91, 214);
    private bool hover;

    public RoundButton() {
        FlatStyle = FlatStyle.Flat;
        FlatAppearance.BorderSize = 0;
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true);
    }
    protected override void OnMouseEnter(EventArgs e) { hover = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { hover = false; Invalidate(); base.OnMouseLeave(e); }
    protected override void OnEnabledChanged(EventArgs e) { Cursor = Enabled ? Cursors.Hand : Cursors.Default; Invalidate(); base.OnEnabledChanged(e); }
    protected override void OnPaint(PaintEventArgs e) {
        var g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.Clear(Parent != null ? Parent.BackColor : SystemColors.Control);
        var r = new RectangleF(0, 0, Width - 1, Height - 1);
        Color c = !Enabled ? DisabledFill : (hover ? HoverFill : Fill);
        using (var path = Ui.Rounded(r, Radius))
        using (var brush = new SolidBrush(c))
            g.FillPath(brush, path);
        if (Border.A > 0)
            using (var path = Ui.Rounded(r, Radius))
            using (var pen = new Pen(Border, 1))
                g.DrawPath(pen, path);
        if (Vertical) {
            TextRenderer.DrawText(g, Glyph, IconFont, new Rectangle(0, 14, Width, 30), Enabled ? IconColor : DisabledText, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter);
            TextRenderer.DrawText(g, Text, Font, new Rectangle(4, Height - 34, Width - 8, 24), Enabled ? TextColor : DisabledText, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis);
            return;
        }
        int left = 0;
        if (!string.IsNullOrEmpty(Glyph) && IconFont != null) {
            left = 46;
            TextRenderer.DrawText(g, Glyph, IconFont, new Rectangle(16, 0, 26, Height), Enabled ? TextColor : DisabledText,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter);
        }
        TextRenderer.DrawText(g, Text, Font, new Rectangle(left, 0, Width - left, Height), Enabled ? TextColor : DisabledText,
            TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis);
    }
}

// Status chip: coloured dot + label.
public class Pill : Control {
    public Color Dot = Color.Gray;
    public Color Background = Color.FromArgb(255, 255, 255);
    public Color TextColor = Color.FromArgb(28, 32, 44);

    public Pill() {
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true);
    }
    protected override void OnPaint(PaintEventArgs e) {
        var g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.Clear(Parent != null ? Parent.BackColor : SystemColors.Control);
        var r = new RectangleF(0, 0, Width - 1, Height - 1);
        using (var path = Ui.Rounded(r, Height / 2f))
        using (var brush = new SolidBrush(Background))
            g.FillPath(brush, path);
        using (var brush = new SolidBrush(Dot))
            g.FillEllipse(brush, 14, Height / 2f - 4, 8, 8);
        TextRenderer.DrawText(g, Text, Font, new Rectangle(30, 0, Width - 36, Height), TextColor,
            TextFormatFlags.Left | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine);
    }
}

// Settings-style row: icon disc, title, description, chevron. Selected rows get a coloured outline.
public class ToolRow : Control {
    public string Glyph = "";
    public string Title = "";
    public string Description = "";
    public Color Tint = Color.FromArgb(91, 91, 214);
    public bool Selected;
    public Color Outline = Color.FromArgb(226, 230, 240);
    public Font TitleFont;
    public Font DescFont;
    public Font IconFont;
    public Color Surface = Color.FromArgb(255, 255, 255);
    public Color SurfaceHover = Color.FromArgb(243, 245, 250);
    public Color TextColor = Color.FromArgb(28, 32, 44);
    public Color MutedColor = Color.FromArgb(100, 108, 126);
    private bool hover;

    public ToolRow() {
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true);
        Cursor = Cursors.Hand;
    }
    protected override void OnMouseEnter(EventArgs e) { hover = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { hover = false; Invalidate(); base.OnMouseLeave(e); }
    protected override void OnEnabledChanged(EventArgs e) { Cursor = Enabled ? Cursors.Hand : Cursors.Default; Invalidate(); base.OnEnabledChanged(e); }
    protected override void OnPaint(PaintEventArgs e) {
        var g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.Clear(Parent != null ? Parent.BackColor : SystemColors.Control);
        bool on = Enabled;
        var r = new RectangleF(0, 0, Width - 1, Height - 1);
        using (var path = Ui.Rounded(r, 14))
        using (var brush = new SolidBrush(on && hover ? SurfaceHover : Surface))
            g.FillPath(brush, path);
        using (var path = Ui.Rounded(r, 14))
        using (var pen = new Pen(Selected ? Tint : Outline, Selected ? 2 : 1))
            g.DrawPath(pen, path);

        var disc = new Rectangle(16, (Height - 40) / 2, 40, 40);
        using (var brush = new SolidBrush(Color.FromArgb(on ? 44 : 18, Tint)))
            g.FillEllipse(brush, disc);
        TextRenderer.DrawText(g, Glyph, IconFont, disc, on ? Tint : Color.FromArgb(170, 176, 190),
            TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter);

        int tx = 72;
        int tw = Width - tx - 56;
        TextRenderer.DrawText(g, Title, TitleFont, new Rectangle(tx, 6, tw, 28), on ? TextColor : Color.FromArgb(150, 156, 172),
            TextFormatFlags.Left | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis);
        TextRenderer.DrawText(g, Description, DescFont, new Rectangle(tx, 35, tw, 20), on ? MutedColor : Color.FromArgb(170, 176, 190),
            TextFormatFlags.Left | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis);
        TextRenderer.DrawText(g, "\uE76C", IconFont, new Rectangle(Width - 36, (Height - 24) / 2, 24, 24), MutedColor,
            TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter);
    }
}

// Flat light panel (painted behind child labels too) with an optional logo.
public class LogoPanel : Panel {
    public Image Logo;
    public RectangleF LogoBox;
    public bool Cover;

    public LogoPanel() {
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true);
    }
    protected override void OnPaintBackground(PaintEventArgs e) {
        e.Graphics.Clear(BackColor);
    }
    protected override void OnPaint(PaintEventArgs e) {
        if (Logo == null) return;
        var g = e.Graphics;
        g.InterpolationMode = InterpolationMode.HighQualityBicubic;
        float s = Cover ? Math.Max(LogoBox.Width / Logo.Width, LogoBox.Height / Logo.Height) : Math.Min(LogoBox.Width / Logo.Width, LogoBox.Height / Logo.Height);
        float w = Logo.Width * s, h = Logo.Height * s;
        g.DrawImage(Logo, LogoBox.X + (LogoBox.Width - w) / 2f, LogoBox.Y + (LogoBox.Height - h) / 2f, w, h);
    }
}
"@

# ---- Design tokens ----
function New-Color($r, $g, $b) { [System.Drawing.Color]::FromArgb($r, $g, $b) }
$cBg = New-Color 246 247 251
$cHero = New-Color 236 239 247
$cText = New-Color 28 32 44
$cMuted = New-Color 100 108 126
$cAccent = New-Color 91 91 214
$cAccentHover = New-Color 76 76 200
$cSurface = New-Color 255 255 255
$cSurfaceHover = New-Color 243 245 250
$cBorder = New-Color 226 230 240
$cOk = New-Color 22 163 74
$cWarn = New-Color 217 119 6
$cBad = New-Color 220 38 38
$cIdle = New-Color 100 108 126

$families = (New-Object System.Drawing.Text.InstalledFontCollection).Families | ForEach-Object { $_.Name }
# Bundled IBM Plex Sans Thai (fonts\). Registered for this process only; falls back to system Thai fonts.
Add-Type -Namespace Native -Name Gdi -MemberDefinition '[DllImport("gdi32.dll", CharSet = CharSet.Unicode)] public static extern int AddFontResourceEx(string name, uint fl, IntPtr pdv);'
foreach ($ff in "IBMPlexSansThai-Regular.ttf", "IBMPlexSansThai-Bold.ttf") { $fp = Join-Path $ModRoot "fonts\$ff"; if (Test-Path -LiteralPath $fp) { [void][Native.Gdi]::AddFontResourceEx($fp, 0x10, [IntPtr]::Zero) } }
$pfc = New-Object System.Drawing.Text.PrivateFontCollection
$regFont = Join-Path $ModRoot "fonts\IBMPlexSansThai-Regular.ttf"
if (Test-Path -LiteralPath $regFont) {
    $pfc.AddFontFile($regFont)
    $boldFont = Join-Path $ModRoot "fonts\IBMPlexSansThai-Bold.ttf"
    if (Test-Path -LiteralPath $boldFont) { $pfc.AddFontFile($boldFont) }
}
$fontName = if ($pfc.Families.Count -gt 0) { $pfc.Families[0] } elseif ($families -contains "Leelawadee UI") { "Leelawadee UI" } else { "Segoe UI" }
$iconName = if ($families -contains "Segoe MDL2 Assets") { "Segoe MDL2 Assets" } else { $fontName }
$fHero = New-Object System.Drawing.Font($fontName, 14, [System.Drawing.FontStyle]::Bold)
$fTitle = New-Object System.Drawing.Font($fontName, 15, [System.Drawing.FontStyle]::Bold)
$fRowTitle = New-Object System.Drawing.Font($fontName, 10, [System.Drawing.FontStyle]::Bold)
$fBody = New-Object System.Drawing.Font($fontName, 9.5)
$fCaption = New-Object System.Drawing.Font($fontName, 8.5)
$fChip = New-Object System.Drawing.Font($fontName, 9, [System.Drawing.FontStyle]::Bold)
$fPlay = New-Object System.Drawing.Font($fontName, 13, [System.Drawing.FontStyle]::Bold)
$fButton = New-Object System.Drawing.Font($fontName, 10, [System.Drawing.FontStyle]::Bold)
$fIcon = New-Object System.Drawing.Font($iconName, 13)

function New-Label($text, $x, $y, $w, $h, $font, $color) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $text
    $l.Location = [System.Drawing.Point]::new($x, $y)
    $l.Size = [System.Drawing.Size]::new($w, $h)
    $l.Font = $font
    $l.ForeColor = $color
    $l.BackColor = [System.Drawing.Color]::Transparent
    $l.UseCompatibleTextRendering = $false
    $l.AutoSize = $false
    $l
}

function New-ToolRow($glyph, $title, $desc, $tint, $x, $y, $w) {
    $row = New-Object ToolRow
    $row.Glyph = [string][char]$glyph
    $row.Title = $title
    $row.Description = $desc
    $row.Tint = $tint
    $row.TitleFont = $fRowTitle
    $row.DescFont = $fCaption
    $row.IconFont = $fIcon
    $row.TextColor = $cText
    $row.MutedColor = $cMuted
    $row.Location = [System.Drawing.Point]::new($x, $y)
    $row.Size = [System.Drawing.Size]::new($w, 60)
    $row
}

function Get-HeroImage {
    foreach ($name in "assets\hero.jpg", "assets\hero.png") {
        $path = Join-Path $ModRoot $name
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            $bytes = [System.IO.File]::ReadAllBytes($path)
            return [System.Drawing.Image]::FromStream((New-Object System.IO.MemoryStream (,$bytes)))
        }
    }
    $null
}

# ---- State ----
$script:settings = Get-Settings
$script:game = $null
$script:state = $null
$script:op = $null
$script:pendingPlay = $false

# ---- Window ----
$form = New-Object AppForm
$form.Text = "Astral Party Thai"
$form.ClientSize = [System.Drawing.Size]::new(960, 620)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedSingle"
$form.MaximizeBox = $false
$form.BackColor = $cBg
$form.Font = $fBody

# # ---- # ---- Layout: game-launcher style (hero image, status card, bottom action bar) ----
$W = 960
$HeroH = 470
$cSlate = New-Color 71 85 105
$fHeadline = New-Object System.Drawing.Font($fontName, 16, [System.Drawing.FontStyle]::Bold)
$fWordmark = New-Object System.Drawing.Font($fontName, 30, [System.Drawing.FontStyle]::Bold)
$fTile = New-Object System.Drawing.Font($fontName, 9, [System.Drawing.FontStyle]::Bold)
$fIconTile = New-Object System.Drawing.Font($iconName, 17)
$fIconPlay = New-Object System.Drawing.Font($iconName, 16)
$tip = New-Object System.Windows.Forms.ToolTip
$center = [System.Drawing.ContentAlignment]::MiddleCenter
$alignLeft = [System.Drawing.ContentAlignment]::MiddleLeft

$hero = New-Object LogoPanel
$hero.BackColor = $cHero
$hero.Location = [System.Drawing.Point]::new(0, 0)
$hero.Size = [System.Drawing.Size]::new($W, $HeroH)
$hero.Logo = Get-HeroImage
$hero.LogoBox = [System.Drawing.RectangleF]::new(0, 0, $W, $HeroH)
$hero.Cover = $true
$form.Controls.Add($hero)

$lblWordmark = New-Label "ASTRAL PARTY" 0 209 $W 52 $fWordmark $cText
$lblWordmark.TextAlign = $center
$hero.Controls.Add($lblWordmark)
if ($hero.Logo) { $lblWordmark.Visible = $false }

$lblFooter = New-Label "v$ModVersion" 852 14 84 22 $fCaption $cMuted
$lblFooter.BackColor = New-Color 255 255 255
$lblFooter.TextAlign = [System.Drawing.ContentAlignment]::MiddleRight
$hero.Controls.Add($lblFooter)

$card = New-Object System.Windows.Forms.Panel
$card.BackColor = New-Color 255 255 255
$card.Size = [System.Drawing.Size]::new(300, 110)
$card.Location = [System.Drawing.Point]::new($W - 300 - 24, $HeroH - 110 - 22)
$hero.Controls.Add($card)

$chip = New-Object Pill
$chip.Location = [System.Drawing.Point]::new(16, 14)
$chip.Size = [System.Drawing.Size]::new(170, 28)
$chip.Font = $fChip
$chip.TextColor = $cText
$chip.Background = New-Color 240 243 250
$card.Controls.Add($chip)

$lblHead = New-Label "" 16 46 268 30 $fHeadline $cText
$lblHead.TextAlign = $alignLeft
$lblDesc = New-Label "" 16 76 268 20 $fBody $cMuted
$lblDesc.TextAlign = $alignLeft
$card.Controls.AddRange(@($lblHead, $lblDesc))

$lblStatus = New-Label "" 28 6 904 20 $fCaption $cMuted
$lblStatus.TextAlign = $center

$line = New-Object System.Windows.Forms.Panel
$line.Location = [System.Drawing.Point]::new(0, 470)
$line.Size = [System.Drawing.Size]::new($W, 1)
$line.BackColor = $cBorder
$form.Controls.Add($line)

$bar = New-Object System.Windows.Forms.Panel
$bar.Location = [System.Drawing.Point]::new(0, 471)
$bar.Size = [System.Drawing.Size]::new($W, 149)
$bar.BackColor = $cSurface
$form.Controls.Add($bar)

$progress = New-Object System.Windows.Forms.ProgressBar
$progress.Location = [System.Drawing.Point]::new(0, 0)
$progress.Size = [System.Drawing.Size]::new($W, 3)
$progress.Style = "Marquee"
$progress.MarqueeAnimationSpeed = 25
$progress.Visible = $false
$bar.Controls.AddRange(@($progress, $lblStatus))

function New-Tile($glyph, $label, $tint, $x) {
    $b = New-Object RoundButton
    $b.Vertical = $true
    $b.Glyph = [string][char]$glyph
    $b.Text = $label
    $b.Font = $fTile
    $b.IconFont = $fIconTile
    $b.IconColor = $tint
    $b.Fill = $cSurface
    $b.HoverFill = $cSurfaceHover
    $b.DisabledFill = $cSurfaceHover
    $b.TextColor = $cText
    $b.DisabledText = $cIdle
    $b.Border = $cBorder
    $b.Radius = 14
    $b.Location = [System.Drawing.Point]::new($x, 30)
    $b.Size = [System.Drawing.Size]::new(104, 88)
    $b
}

$rowUpdate = New-Tile 0xE895 "อัปเดต" $cAccent 28
$rowVerify = New-Tile 0xE73E "ตรวจไฟล์" $cOk 142
$rowSettings = New-Tile 0xE713 "ตั้งค่า" $cSlate 256
$rowLogs = New-Tile 0xE8A5 "บันทึก" $cSlate 370
$rowFolder = New-Tile 0xE8B7 "โฟลเดอร์เกม" $cSlate 484
$rowRestore = New-Tile 0xE7A7 "ถอนม็อด" $cSlate 598
$tip.SetToolTip($rowUpdate, "ตรวจสอบเวอร์ชันม็อดล่าสุดจาก GitHub")
$tip.SetToolTip($rowVerify, "ให้ Steam ตรวจไฟล์เกมให้ครบ")
$tip.SetToolTip($rowSettings, "โฟลเดอร์เกม วิธีเปิด และทางลัด")
$tip.SetToolTip($rowLogs, "เปิดไฟล์ log สำหรับแจ้งปัญหา")
$tip.SetToolTip($rowFolder, "เปิดโฟลเดอร์ติดตั้ง Astral Party")
$tip.SetToolTip($rowRestore, "ถอนม็อดและกลับเป็นภาษาเดิม")

$btnPlay = New-Object RoundButton
$btnPlay.Location = [System.Drawing.Point]::new(720, 30)
$btnPlay.Size = [System.Drawing.Size]::new(212, 88)
$btnPlay.Font = $fPlay
$btnPlay.IconFont = $fIconPlay
$btnPlay.Fill = $cAccent
$btnPlay.HoverFill = $cAccentHover
$btnPlay.DisabledFill = New-Color 226 229 238
$btnPlay.TextColor = New-Color 255 255 255
$btnPlay.DisabledText = New-Color 150 156 172
$btnPlay.Radius = 18
$bar.Controls.AddRange(@($rowUpdate, $rowVerify, $rowSettings, $rowLogs, $rowFolder, $rowRestore, $btnPlay))
# ---- Behaviour ----
function Set-Status([string]$message, $color) {
    $lblStatus.Text = if ($message.Length -gt 110) { $message.Substring(0, 107) + "..." } else { $message }
    $lblStatus.ForeColor = if ($color) { $color } else { $cMuted }
}

function Add-Log([string]$message, $color) {
    Set-Status $message $color
    Write-AppLog $message
}

function Show-LogTail($path) {
    if (Test-Path -LiteralPath $path -PathType Leaf) {
        $last = Get-Content -LiteralPath $path -Tail 3 -Encoding UTF8 | Where-Object { $_.Trim() } | Select-Object -Last 1
        if ($last) { Write-AppLog "installer: $last" }
    }
}

function Set-Chip($text, $dot) {
    $chip.Text = $text
    $chip.Dot = $dot
    $chip.Invalidate()
}

function Update-View {
    $busy = $null -ne $script:op
    $running = Test-GameRunning
    $st = if ($running) { "Running" } elseif ($script:state) { $script:state.State } else { "Error" }
    $hasGame = [bool]$script:game

    $view = switch ($st) {
        "Running"     { @{ Head = "กำลังเล่นอยู่"; Desc = "ปิดเกมก่อนจึงจะคืนค่าได้"; Chip = "กำลังทำงาน"; Dot = $cOk; Play = "กำลังเล่นอยู่"; On = $false; Glyph = $null } }
        "Ready"       { @{ Head = "พร้อมเล่นแล้ว"; Desc = "กดเล่นเกมได้เลย"; Chip = "พร้อมเล่น"; Dot = $cOk; Play = "เล่นเกม"; On = $true; Glyph = [string][char]0xE768 } }
        "NotApplied"  { @{ Head = "ยังไม่ได้ติดตั้งม็อด"; Desc = "กดเล่นเกม ระบบจะติดตั้งให้อัตโนมัติ"; Chip = "ยังไม่ติดตั้ง"; Dot = $cWarn; Play = "ติดตั้งและเล่น"; On = $true; Glyph = [string][char]0xE768 } }
        "NeedsRepair" { @{ Head = "ม็อดไม่สมบูรณ์"; Desc = "ไฟล์บางส่วนหายไป กดเพื่อซ่อม"; Chip = "ต้องซ่อม"; Dot = $cWarn; Play = "ซ่อมและเล่น"; On = $true; Glyph = [string][char]0xE768 } }
        "GameUpdated" { @{ Head = "เกมอัปเดตแล้ว"; Desc = "ม็อดยังไม่รองรับเวอร์ชันนี้"; Chip = "ไม่รองรับ"; Dot = $cWarn; Play = "เล่นแบบไม่มีม็อด"; On = $true; Glyph = $null } }
        "RestorePending" { @{ Head = "กำลังถอนม็อด"; Desc = $script:state.Detail; Chip = "กำลังถอน"; Dot = $cIdle; Play = "เล่นเกม"; On = $true; Glyph = $null } }
        "Updating"    { @{ Head = "Steam กำลังอัปเดตเกม"; Desc = "รออัปเดตเสร็จก่อนนะ"; Chip = "กำลังอัปเดต"; Dot = $cIdle; Play = "รอ Steam"; On = $false; Glyph = $null } }
        "NoGame"      { @{ Head = "ไม่พบเกม"; Desc = "ตั้งโฟลเดอร์เกมได้ในหน้าตั้งค่า"; Chip = "ไม่พบเกม"; Dot = $cBad; Play = "เล่นเกม"; On = $false; Glyph = $null } }
        default       { @{ Head = "เกิดข้อผิดพลาด"; Desc = if ($script:state) { $script:state.Detail } else { "" }; Chip = "ผิดพลาด"; Dot = $cBad; Play = "เล่นเกม"; On = $false; Glyph = $null } }
    }
    if ($busy) { $view.On = $false; $view.Play = "กำลังติดตั้ง..." }

    $lblHead.Text = $view.Head
    $lblDesc.Text = $view.Desc
    Set-Chip $view.Chip $view.Dot
    $btnPlay.Text = $view.Play
    $btnPlay.Enabled = $view.On
    $btnPlay.Glyph = if ($view.Glyph) { $view.Glyph } else { "" }

    $canAct = -not $running -and -not $busy
    $rowUpdate.Enabled = $true
    $rowRestore.Enabled = $canAct -and ($st -in "Ready", "NeedsRepair", "GameUpdated")
    $rowVerify.Enabled = $canAct -and $hasGame
    $rowFolder.Enabled = $hasGame
    $rowSettings.Enabled = -not $busy
    $rowLogs.Enabled = $true

    $lblFooter.Text = if ($script:state -and $script:state.Build) { "v$ModVersion" }
}

function Refresh-State {
    try {
        $script:game = Get-GameInstall $script:settings
        $script:state = Get-ModState $script:game
    } catch {
        Write-AppLog "State check failed: $($_.Exception.Message)"
        $script:state = [pscustomobject]@{ State = "Error"; Build = ""; Dll = "unknown"; TranslationFiles = $false; Detail = "ตรวจสอบสถานะไม่สำเร็จ: $($_.Exception.Message)" }
    }
    Update-View
}

function Start-GameNow {
    try {
        Start-Game $script:game $script:settings
        Add-Log "เปิดเกมแล้ว" $cOk
        if ($script:settings.CloseOnPlay) { $form.Close() }
    } catch {
        Add-Log "เปิดเกมไม่สำเร็จ: $($_.Exception.Message)" $cBad
    }
}

function Start-Apply {
    if (-not $script:game) { return }
    try {
        $proc = Start-InstallerProcess $script:game
    } catch {
        $script:pendingPlay = $false
        Add-Log "ยังไม่ได้รับสิทธิ์ผู้ดูแลระบบ จึงยังไม่ได้ติดตั้งม็อด" $cWarn
        Update-View
        return
    }
    $script:op = @{ Kind = "apply"; Proc = $proc }
    $progress.Visible = $true
    Add-Log "กำลังติดตั้งม็อด (อาจมีหน้าต่างขอสิทธิ์ผู้ดูแล)" $cMuted
    Update-View
}

$btnPlay.Add_Click({
    if (-not $script:state) { return }
    if ($script:state.State -in "Ready", "RestorePending") { Start-GameNow; return }
    if ($script:state.State -eq "GameUpdated") {
        $answer = [System.Windows.Forms.MessageBox]::Show("ม็อดยังไม่รองรับเกมเวอร์ชันนี้ ต้องการเปิดเกมแบบไม่มีม็อดหรือไม่", "Astral Party Thai", "YesNo", "Question")
        if ($answer -eq "Yes") { Start-GameNow }
        return
    }
    $script:pendingPlay = $true
    Start-Apply
})

# ---- Mod update check: GitHub latest release, run in a background job so the window never blocks ----
$script:update = $null
$script:updateError = $null
$script:updateJob = $null

function Update-UpdateRow {
    $t = $rowUpdate
    $t.IconColor = $cAccent
    if ($script:updateJob) { $t.Text = "กำลังตรวจ"; $tip.SetToolTip($t, "กำลังตรวจสอบเวอร์ชันล่าสุด") }
    elseif ($script:updateError) { $t.Text = "ตรวจไม่ได้"; $tip.SetToolTip($t, "ตรวจสอบไม่ได้ ลองใหม่อีกครั้ง") }
    elseif ($script:update -and $script:update.Newer) { $t.Text = "มีอัปเดต"; $t.IconColor = $cOk; $tip.SetToolTip($t, "มีเวอร์ชัน v$($script:update.Version) กดเพื่อดาวน์โหลด") }
    elseif ($script:update) { $t.Text = "อัปเดต"; $tip.SetToolTip($t, "เป็นเวอร์ชันล่าสุดแล้ว (v$ModVersion)") }
    else { $t.Text = "อัปเดต"; $tip.SetToolTip($t, "กดเพื่อตรวจสอบเวอร์ชันล่าสุด") }
    $t.Invalidate()
}

function Start-UpdateCheck {
    if ($script:updateJob) { return }
    $script:updateError = $null
    $script:updateJob = Start-Job -ScriptBlock {
        param($repo, $current)
        $headers = @{ "User-Agent" = "AstralPartyThai-Launcher"; "Accept" = "application/vnd.github+json" }
        $r = Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases/latest" -Headers $headers -TimeoutSec 10
        $tag = $r.tag_name -replace '^v', ''
        [pscustomobject]@{ Version = $tag; Url = $r.html_url; Newer = ([version]$tag -gt [version]$current) }
    } -ArgumentList $ModRepo, $ModVersion
    Update-UpdateRow
}

function Complete-UpdateCheck {
    $job = $script:updateJob
    if (-not $job -or $job.State -in @("Running", "NotStarted")) { return }
    $script:updateJob = $null
    try {
        $script:update = @(Receive-Job -Job $job -ErrorAction Stop)[0]
        Write-AppLog "Update check: latest v$($script:update.Version), installed v$ModVersion"
    } catch {
        $script:update = $null
        $script:updateError = $_.Exception.Message
        Write-AppLog "Update check failed: $($script:updateError)"
    }
    Remove-Job -Job $job -Force
    Update-UpdateRow
}

$rowUpdate.Add_Click({
    if ($script:update -and $script:update.Newer) {
        Start-Process $script:update.Url
        Add-Log "เปิดหน้าดาวน์โหลดม็อดเวอร์ชันใหม่แล้ว" $cOk
        return
    }
    Start-UpdateCheck
})

$rowRestore.Add_Click({
    if (-not $rowRestore.Enabled) { return }
    $answer = [System.Windows.Forms.MessageBox]::Show("ถอนม็อดและกลับเป็นภาษาเดิมใช่ไหม?`n`nSteam จะตรวจไฟล์เกมให้ อาจใช้เวลาสักครู่", "ถอนม็อด", "YesNo", "Warning")
    if ($answer -ne "Yes") { return }
    if ($script:game -and -not (Test-GameRunning)) { Restore-OriginalLocalization $script:game }
    $removed = Remove-TranslationFiles
    New-Item -ItemType File -Path $RestoreMarkerPath -Force | Out-Null
    Start-Process "steam://validate/$AppId"
    Write-AppLog "Restore requested: removed [$($removed -join ', ')] and started Steam validation"
    Add-Log "ถอนม็อดแล้ว Steam กำลังคืนไฟล์เกม" $cOk
    Refresh-State
})

$rowVerify.Add_Click({
    if (-not $rowVerify.Enabled) { return }
    Start-Process "steam://validate/$AppId"
    Add-Log "ให้ Steam ตรวจไฟล์เกมแล้ว ถ้าม็อดหาย กดเล่นเกมอีกครั้ง" $cMuted
})

$rowLogs.Add_Click({
    New-Item -ItemType Directory -Path $DataDir -Force | Out-Null
    if (Test-Path -LiteralPath $LogPath -PathType Leaf) { Invoke-Item $LogPath } else { Invoke-Item $DataDir }
})

$rowFolder.Add_Click({ if ($script:game) { Invoke-Item $script:game.Dir } })

function Show-Settings {
    $dlg = New-Object AppForm
    $dlg.Text = "ตั้งค่า"
    $dlg.ClientSize = [System.Drawing.Size]::new(520, 520)
    $dlg.StartPosition = "CenterParent"
    $dlg.FormBorderStyle = "FixedDialog"
    $dlg.MaximizeBox = $false
    $dlg.MinimizeBox = $false
    $dlg.BackColor = $cBg
    $dlg.Font = $fBody
    $dlg.Icon = $form.Icon

    $lblTitle = New-Label "ตั้งค่า" 28 24 464 30 $fTitle $cText
    $lblWay = New-Label "การเปิดเกม" 28 72 464 18 $fCaption $cMuted
    $optInfo = New-ToolRow 0xE768 "เล่นจากหน้าต่างนี้" "เปิดจาก Steam โดยตรงจะเป็นภาษาเดิม" $cAccent 28 94 464
    $optInfo.Selected = $true
    $optInfo.Cursor = [System.Windows.Forms.Cursors]::Default

    $lblDirHead = New-Label "โฟลเดอร์เกม" 28 240 464 18 $fCaption $cMuted
    $txtDir = New-Object System.Windows.Forms.TextBox
    $txtDir.Location = [System.Drawing.Point]::new(28, 262)
    $txtDir.Size = [System.Drawing.Size]::new(370, 26)
    $txtDir.BackColor = $cSurface
    $txtDir.ForeColor = $cText
    $txtDir.BorderStyle = "FixedSingle"
    $txtDir.Font = $fBody
    $txtDir.Text = $script:settings.GameDir
    $btnBrowse = New-Object RoundButton
    $btnBrowse.Text = "เลือก..."
    $btnBrowse.Location = [System.Drawing.Point]::new(410, 258)
    $btnBrowse.Size = [System.Drawing.Size]::new(82, 34)
    $btnBrowse.Font = $fButton
    $btnBrowse.Fill = $cSurface
    $btnBrowse.HoverFill = $cSurfaceHover
    $btnBrowse.TextColor = $cText
    $btnBrowse.Radius = 10
    $btnBrowse.Border = $cBorder
    $btnBrowse.Add_Click({
        $picker = New-Object System.Windows.Forms.FolderBrowserDialog
        $picker.Description = "เลือกโฟลเดอร์ Astral Party (มีโฟลเดอร์ 8vJXnINT)"
        if ($picker.ShowDialog($dlg) -eq "OK") { $txtDir.Text = $picker.SelectedPath }
    })
    $lblDirHint = New-Label "เว้นว่างเพื่อหาเกมจาก Steam อัตโนมัติ" 28 296 464 18 $fCaption $cMuted

    $chkClose = New-Object System.Windows.Forms.CheckBox
    $chkClose.Text = "ปิด Launcher หลังเปิดเกม"
    $chkClose.Location = [System.Drawing.Point]::new(28, 334)
    $chkClose.Size = [System.Drawing.Size]::new(464, 24)
    $chkClose.ForeColor = $cText
    $chkClose.BackColor = $cBg
    $chkClose.Font = $fBody
    $chkClose.Checked = [bool]$script:settings.CloseOnPlay

    $btnShortcut = New-Object RoundButton
    $btnShortcut.Text = "สร้างทางลัด"
    $btnShortcut.Location = [System.Drawing.Point]::new(28, 378)
    $btnShortcut.Size = [System.Drawing.Size]::new(240, 38)
    $btnShortcut.Font = $fButton
    $btnShortcut.Fill = $cSurface
    $btnShortcut.HoverFill = $cSurfaceHover
    $btnShortcut.TextColor = $cText
    $btnShortcut.Radius = 10
    $btnShortcut.Border = $cBorder
    $btnShortcut.Add_Click({
        $game = Get-GameInstall ([pscustomobject]@{ GameDir = $txtDir.Text; LaunchMode = "steam" })
        $lnk = New-GameShortcut $game
        [System.Windows.Forms.MessageBox]::Show("สร้างทางลัดบนเดสก์ท็อปแล้ว", "ทางลัด", "OK", "Information") | Out-Null
    })

    $btnSave = New-Object RoundButton
    $btnSave.Text = "บันทึก"
    $btnSave.Location = [System.Drawing.Point]::new(300, 456)
    $btnSave.Size = [System.Drawing.Size]::new(92, 38)
    $btnSave.Font = $fButton
    $btnSave.Fill = $cAccent
    $btnSave.HoverFill = $cAccentHover
    $btnSave.TextColor = New-Color 255 255 255
    $btnSave.Radius = 12
    $btnCancel = New-Object RoundButton
    $btnCancel.Text = "ยกเลิก"
    $btnCancel.Location = [System.Drawing.Point]::new(402, 456)
    $btnCancel.Size = [System.Drawing.Size]::new(90, 38)
    $btnCancel.Font = $fButton
    $btnCancel.Fill = $cSurface
    $btnCancel.HoverFill = $cSurfaceHover
    $btnCancel.TextColor = $cText
    $btnCancel.Radius = 12
    $btnCancel.Border = $cBorder
    $btnCancel.Add_Click({ $dlg.Close() })
    $btnSave.Add_Click({
        $dir = $txtDir.Text.Trim().TrimEnd('\')
        if ($dir -and -not (Test-Path -LiteralPath (Join-Path $dir "8vJXnINT"))) {
            [System.Windows.Forms.MessageBox]::Show("โฟลเดอร์นี้ไม่ใช่โฟลเดอร์ Astral Party (ไม่พบ 8vJXnINT)", "ตั้งค่า", "OK", "Warning") | Out-Null
            return
        }
        $script:settings.LaunchMode = "launcher"
        $script:settings.GameDir = $dir
        $script:settings.CloseOnPlay = $chkClose.Checked
        Save-Settings $script:settings
        Add-Log "บันทึกการตั้งค่าแล้ว" $cOk
        $dlg.Close()
        Refresh-State
    })

    $dlg.Controls.AddRange(@($lblTitle, $lblWay, $optInfo, $lblDirHead, $txtDir, $btnBrowse, $lblDirHint, $chkClose, $btnShortcut, $btnSave, $btnCancel))
    $dlg.AcceptButton = $btnSave
    $dlg.CancelButton = $btnCancel
    [void]$dlg.ShowDialog($form)
    $dlg.Dispose()
}

$rowSettings.Add_Click({ if ($rowSettings.Enabled) { Show-Settings } })

# Background install finished: report the result and continue Play if requested.
$opTimer = New-Object System.Windows.Forms.Timer
$opTimer.Interval = 500
$opTimer.Add_Tick({
    Complete-UpdateCheck
    if ($script:op -and $script:op.Proc.HasExited) {
        $op = $script:op
        $script:op = $null
        $progress.Visible = $false
        $code = $op.Proc.ExitCode
        Show-LogTail $InstallLogPath
        Refresh-State
        if ($code -eq 0 -and $script:state.State -eq "Ready") {
            Add-Log "ติดตั้งม็อดสำเร็จ" $cOk
            if ($script:pendingPlay) { $script:pendingPlay = $false; Start-GameNow }
        } else {
            $script:pendingPlay = $false
            Add-Log "ติดตั้งม็อดไม่สำเร็จ (รหัส $code) ดูรายละเอียดในไฟล์บันทึก" $cBad
            if ($script:state.State -eq "GameUpdated") {
                [System.Windows.Forms.MessageBox]::Show("เกมอัปเดตแล้ว ม็อดยังไม่รองรับเวอร์ชันนี้ รอการอัปเดตม็อด", "Astral Party Thai", "OK", "Warning") | Out-Null
            }
        }
    }
    Update-View
})
$opTimer.Start()

$refreshTimer = New-Object System.Windows.Forms.Timer
$refreshTimer.Interval = 6000
$refreshTimer.Add_Tick({ if (-not $script:op) { Refresh-State } })
$refreshTimer.Start()

if ($script:game) {
    $exe = Join-Path $script:game.Dir $GameExeRel
    if (Test-Path -LiteralPath $exe) { $form.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon($exe) }
}

try {
    Refresh-State
    if ($script:game -and -not (Test-GameRunning)) { Restore-OriginalLocalization $script:game }
    if ($script:game) { $exeIcon = Join-Path $script:game.Dir $GameExeRel; if (Test-Path -LiteralPath $exeIcon) { $form.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon($exeIcon) } }
    Start-UpdateCheck
    [System.Windows.Forms.Application]::Run($form)
} catch {
    [System.Windows.Forms.MessageBox]::Show("Launcher เกิดข้อผิดพลาด:`n$($_.Exception.Message)", "Astral Party Thai", "OK", "Error") | Out-Null
} finally {
    $opTimer.Stop()
    $refreshTimer.Stop()
    if ($script:updateJob) { Remove-Job -Job $script:updateJob -Force -ErrorAction SilentlyContinue }
}
