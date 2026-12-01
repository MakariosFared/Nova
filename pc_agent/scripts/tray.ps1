# Lightweight Native Windows System Tray Wrapper for Nova Robot PC Agent
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$AgentDir = Split-Path -Parent $PSScriptRoot
$NodeScript = Join-Path $AgentDir "src\index.js"
$UsbScript = Join-Path $PSScriptRoot "usb-connect.ps1"

$script:AgentProc = $null

function Start-Agent {
    if ($script:AgentProc -and -not $script:AgentProc.HasExited) { return }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "node.exe"
    $psi.Arguments = "`"$NodeScript`""
    $psi.WorkingDirectory = $AgentDir
    $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
    $psi.CreateNoWindow = $true
    $psi.UseShellExecute = $false
    $script:AgentProc = [System.Diagnostics.Process]::Start($psi)
}

function Stop-Agent {
    if ($script:AgentProc -and -not $script:AgentProc.HasExited) {
        try { $script:AgentProc.Kill() } catch {}
    }
    $script:AgentProc = $null
}

Start-Agent

# Draw a crisp cyan robot eye icon programmatically (zero external .ico dependency)
$bmp = New-Object System.Drawing.Bitmap(32, 32)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.Clear([System.Drawing.Color]::FromArgb(15, 23, 42))
$brush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(34, 211, 238))
$g.FillEllipse($brush, 5, 10, 9, 12)
$g.FillEllipse($brush, 18, 10, 9, 12)
$g.Dispose()
$icon = [System.Drawing.Icon]::FromHandle($bmp.GetHicon())

$notify = New-Object System.Windows.Forms.NotifyIcon
$notify.Icon = $icon
$notify.Text = "Nova Robot PC Agent (Running)"
$notify.Visible = $true

$menu = New-Object System.Windows.Forms.ContextMenuStrip

$itemInfo = $menu.Items.Add("Show Connection Info")
$itemInfo.Add_Click({
    try {
        $info = Invoke-RestMethod -Uri "http://127.0.0.1:3838/api/info" -TimeoutSec 3
        $ips = ($info.ips -join ", ")
        $ollamaTxt = if ($info.ollamaAvailable) { "Online ($($info.config.ollamaModel))" } else { "Offline" }
        [System.Windows.Forms.MessageBox]::Show(
            "Nova Robot PC Agent v$($info.version)`n`nWi-Fi IPs: $ips`nPort: $($info.port)`nConnected Tablets: $($info.wsClients)`nAI Provider: $($info.config.aiProvider)`nOllama: $ollamaTxt",
            "Nova Robot PC Agent",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        )
    } catch {
        [System.Windows.Forms.MessageBox]::Show("Agent is starting or offline.", "Nova Robot PC Agent")
    }
})

$itemUsb = $menu.Items.Add("Connect Tablet via USB (adb reverse)")
$itemUsb.Add_Click({
    Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$UsbScript`"" -WindowStyle Hidden
    $notify.ShowBalloonTip(2500, "Nova Robot", "ADB reverse tcp:3838 configured!", [System.Windows.Forms.ToolTipIcon]::Info)
})

$itemToggle = $menu.Items.Add("Stop PC Agent")
$itemToggle.Add_Click({
    if ($script:AgentProc -and -not $script:AgentProc.HasExited) {
        Stop-Agent
        $itemToggle.Text = "Start PC Agent"
        $notify.Text = "Nova Robot PC Agent (Stopped)"
        $notify.ShowBalloonTip(2000, "Nova Robot", "PC Agent stopped.", [System.Windows.Forms.ToolTipIcon]::Warning)
    } else {
        Start-Agent
        $itemToggle.Text = "Stop PC Agent"
        $notify.Text = "Nova Robot PC Agent (Running)"
        $notify.ShowBalloonTip(2000, "Nova Robot", "PC Agent started on port 3838.", [System.Windows.Forms.ToolTipIcon]::Info)
    }
})

$itemRestart = $menu.Items.Add("Restart PC Agent")
$itemRestart.Add_Click({
    Stop-Agent
    Start-Sleep -Milliseconds 400
    Start-Agent
    $itemToggle.Text = "Stop PC Agent"
    $notify.Text = "Nova Robot PC Agent (Running)"
    $notify.ShowBalloonTip(2000, "Nova Robot", "PC Agent restarted.", [System.Windows.Forms.ToolTipIcon]::Info)
})

$menu.Items.Add("-") | Out-Null

$itemExit = $menu.Items.Add("Exit Nova Robot Agent")
$itemExit.Add_Click({
    Stop-Agent
    $notify.Visible = $false
    $notify.Dispose()
    [System.Windows.Forms.Application]::Exit()
})

$notify.ContextMenuStrip = $menu
$notify.ShowBalloonTip(2500, "Nova Robot PC Agent", "Running in background on port 3838 (Wi-Fi + USB)", [System.Windows.Forms.ToolTipIcon]::Info)

[System.Windows.Forms.Application]::Run()
