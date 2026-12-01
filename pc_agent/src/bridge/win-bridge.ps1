# Persistent Windows Bridge for Nova Robot PC Agent
# Reads single-line commands from STDIN and outputs JSON responses on STDOUT.

$ErrorActionPreference = 'SilentlyContinue'
[Console]::InputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;

public class NovaWinBridge {
    [StructLayout(LayoutKind.Sequential)]
    public struct POINT {
        public int X;
        public int Y;
    }

    [DllImport("user32.dll")]
    public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);

    [DllImport("user32.dll")]
    public static extern void mouse_event(uint dwFlags, int dx, int dy, int dwData, UIntPtr dwExtraInfo);

    [DllImport("user32.dll")]
    public static extern bool GetCursorPos(out POINT lpPoint);

    [DllImport("user32.dll")]
    public static extern bool SetCursorPos(int X, int Y);

    [DllImport("user32.dll")]
    public static extern bool LockWorkStation();

    [DllImport("user32.dll")]
    public static extern IntPtr GetForegroundWindow();

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern int GetWindowText(IntPtr hWnd, StringBuilder text, int count);

    [DllImport("user32.dll")]
    public static extern IntPtr SendMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);

    public const uint KEYEVENTF_KEYUP = 0x0002;
    public const uint MOUSEEVENTF_LEFTDOWN = 0x0002;
    public const uint MOUSEEVENTF_LEFTUP = 0x0004;
    public const uint MOUSEEVENTF_RIGHTDOWN = 0x0008;
    public const uint MOUSEEVENTF_RIGHTUP = 0x0010;
    public const uint MOUSEEVENTF_WHEEL = 0x0800;

    public const byte VK_TAB = 0x09;
    public const byte VK_SHIFT = 0x10;
    public const byte VK_CONTROL = 0x11;
    public const byte VK_MENU = 0x12;
    public const byte VK_C = 0x43;
    public const byte VK_D = 0x44;
    public const byte VK_T = 0x54;
    public const byte VK_V = 0x56;
    public const byte VK_W = 0x57;
    public const byte VK_Z = 0x5A;
    public const byte VK_LWIN = 0x5B;
    public const byte VK_MEDIA_NEXT_TRACK = 0xB0;
    public const byte VK_MEDIA_PREV_TRACK = 0xB1;
    public const byte VK_MEDIA_PLAY_PAUSE = 0xB3;
    public const byte VK_VOLUME_MUTE = 0xAD;
    public const byte VK_VOLUME_DOWN = 0xAE;
    public const byte VK_VOLUME_UP = 0xAF;

    public static void TapKey(byte vk) {
        keybd_event(vk, 0, 0, UIntPtr.Zero);
        keybd_event(vk, 0, KEYEVENTF_KEYUP, UIntPtr.Zero);
    }

    public static void SendCombo(byte mod1, byte mod2, byte key) {
        if (mod1 != 0) keybd_event(mod1, 0, 0, UIntPtr.Zero);
        if (mod2 != 0) keybd_event(mod2, 0, 0, UIntPtr.Zero);
        if (key != 0) keybd_event(key, 0, 0, UIntPtr.Zero);
        if (key != 0) keybd_event(key, 0, KEYEVENTF_KEYUP, UIntPtr.Zero);
        if (mod2 != 0) keybd_event(mod2, 0, KEYEVENTF_KEYUP, UIntPtr.Zero);
        if (mod1 != 0) keybd_event(mod1, 0, KEYEVENTF_KEYUP, UIntPtr.Zero);
    }

    public static void MoveMouseRelative(int dx, int dy) {
        POINT pt;
        if (GetCursorPos(out pt)) {
            SetCursorPos(pt.X + dx, pt.Y + dy);
        }
    }

    public static void LeftClick() {
        mouse_event(MOUSEEVENTF_LEFTDOWN, 0, 0, 0, UIntPtr.Zero);
        mouse_event(MOUSEEVENTF_LEFTUP, 0, 0, 0, UIntPtr.Zero);
    }

    public static void RightClick() {
        mouse_event(MOUSEEVENTF_RIGHTDOWN, 0, 0, 0, UIntPtr.Zero);
        mouse_event(MOUSEEVENTF_RIGHTUP, 0, 0, 0, UIntPtr.Zero);
    }

    public static void DoubleClick() {
        LeftClick();
        System.Threading.Thread.Sleep(50);
        LeftClick();
    }

    public static void ScrollWheel(int delta) {
        mouse_event(MOUSEEVENTF_WHEEL, 0, 0, delta, UIntPtr.Zero);
    }

    public static void WinD() {
        SendCombo(VK_LWIN, 0, VK_D);
    }

    public static void SleepMonitor() {
        SendMessage((IntPtr)0xFFFF, 0x0112, (IntPtr)0xF170, (IntPtr)2);
    }

    public static string GetActiveWindowTitle() {
        IntPtr h = GetForegroundWindow();
        if (h == IntPtr.Zero) return "";
        StringBuilder sb = new StringBuilder(256);
        GetWindowText(h, sb, 256);
        return sb.ToString();
    }
}

[Guid("5CDF2C82-841E-4546-9722-0CF74078229A"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface INovaAudioEndpointVolume {
    int RegisterControlChangeNotify(IntPtr pNotify);
    int UnregisterControlChangeNotify(IntPtr pNotify);
    int GetChannelCount(out int pnChannelCount);
    int SetMasterVolumeLevel(float fLevelDB, Guid pguidEventContext);
    int SetMasterVolumeLevelScalar(float fLevel, Guid pguidEventContext);
    int GetMasterVolumeLevel(out float pfLevelDB);
    int GetMasterVolumeLevelScalar(out float pfLevel);
    int SetChannelVolumeLevel(uint nChannel, float fLevelDB, Guid pguidEventContext);
    int SetChannelVolumeLevelScalar(uint nChannel, float fLevel, Guid pguidEventContext);
    int GetChannelVolumeLevel(uint nChannel, out float pfLevelDB);
    int GetChannelVolumeLevelScalar(uint nChannel, out float pfLevel);
    int SetMute([MarshalAs(UnmanagedType.Bool)] bool bMute, Guid pguidEventContext);
    int GetMute(out bool pbMute);
}

[Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface INovaMMDevice {
    int Activate(ref Guid id, int clsCtx, IntPtr activationParams, [MarshalAs(UnmanagedType.IUnknown)] out object interfacePointer);
}

[Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface INovaMMDeviceEnumerator {
    int EnumAudioEndpoints(int dataFlow, int dwStateMask, out IntPtr ppDevices);
    int GetDefaultAudioEndpoint(int dataFlow, int role, out INovaMMDevice ppEndpoint);
}

[ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")]
public class NovaMMDeviceEnumeratorComObject {}

public class NovaAudioHelper {
    private static INovaAudioEndpointVolume GetVol() {
        var enumerator = (INovaMMDeviceEnumerator)(new NovaMMDeviceEnumeratorComObject());
        INovaMMDevice device;
        enumerator.GetDefaultAudioEndpoint(0, 1, out device);
        Guid iid = typeof(INovaAudioEndpointVolume).GUID;
        object o;
        device.Activate(ref iid, 23, IntPtr.Zero, out o);
        return (INovaAudioEndpointVolume)o;
    }

    public static int GetVolumePercent() {
        try {
            float level;
            GetVol().GetMasterVolumeLevelScalar(out level);
            return (int)Math.Round(level * 100);
        } catch { return -1; }
    }

    public static bool GetMuted() {
        try {
            bool m;
            GetVol().GetMute(out m);
            return m;
        } catch { return false; }
    }

    public static void SetVolumePercent(int pct) {
        try {
            if (pct < 0) pct = 0;
            if (pct > 100) pct = 100;
            GetVol().SetMasterVolumeLevelScalar(pct / 100.0f, Guid.Empty);
        } catch {}
    }

    public static void SetMuted(bool mute) {
        try {
            GetVol().SetMute(mute, Guid.Empty);
        } catch {}
    }

    private static INovaAudioEndpointVolume GetMicVol() {
        var enumerator = (INovaMMDeviceEnumerator)(new NovaMMDeviceEnumeratorComObject());
        INovaMMDevice device;
        enumerator.GetDefaultAudioEndpoint(1, 1, out device);
        Guid iid = typeof(INovaAudioEndpointVolume).GUID;
        object o;
        device.Activate(ref iid, 23, IntPtr.Zero, out o);
        return (INovaAudioEndpointVolume)o;
    }

    public static bool ToggleMicMute() {
        try {
            var mic = GetMicVol();
            bool m;
            mic.GetMute(out m);
            mic.SetMute(!m, Guid.Empty);
            return !m;
        } catch { return false; }
    }
}
"@

# Windows Global System Media Transport Controls (SMTC) for Spotify, Chrome, Edge, VLC, etc.
$script:SmtcManager = $null
$script:AsTaskGeneric = $null
try {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $script:AsTaskGeneric = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
    })[0]
    [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager, Windows.Media.Control, ContentType=WindowsRuntime] | Out-Null
    $asTask = $script:AsTaskGeneric.MakeGenericMethod([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager])
    $netTask = $asTask.Invoke($null, @([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager]::RequestAsync()))
    $netTask.Wait(2000) | Out-Null
    $script:SmtcManager = $netTask.Result
} catch {
    $script:SmtcManager = $null
}

function Invoke-WinRtAwait($WinRtTask, $ResultType) {
    $asTask = $script:AsTaskGeneric.MakeGenericMethod($ResultType)
    $netTask = $asTask.Invoke($null, @($WinRtTask))
    $netTask.Wait(1500) | Out-Null
    return $netTask.Result
}

function Invoke-SmtcCommand($action) {
    if (-not $script:SmtcManager) { return $false }
    try {
        $session = $script:SmtcManager.GetCurrentSession()
        if (-not $session) { return $false }
        $task = switch ($action) {
            "playpause" { $session.TryTogglePlayPauseAsync() }
            "next"      { $session.TrySkipNextAsync() }
            "prev"      { $session.TrySkipPreviousAsync() }
            default     { $null }
        }
        if ($task) {
            return [bool](Invoke-WinRtAwait $task ([bool]))
        }
    } catch {}
    return $false
}

function Get-MediaInfo {
    $title = [NovaWinBridge]::GetActiveWindowTitle()
    $nowPlaying = ""
    $mediaTitle = ""
    $mediaArtist = ""
    $mediaPlaying = $false

    if ($script:SmtcManager) {
        try {
            $session = $script:SmtcManager.GetCurrentSession()
            if ($session) {
                $props = Invoke-WinRtAwait ($session.TryGetMediaPropertiesAsync()) ([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties])
                $pb = $session.GetPlaybackInfo()
                $mediaTitle = if ($props.Title) { $props.Title.Trim() } else { "" }
                $mediaArtist = if ($props.Artist) { $props.Artist.Trim() } else { "" }
                $mediaPlaying = ($pb.PlaybackStatus.ToString() -eq "Playing")
                if ($mediaTitle -and $mediaArtist) {
                    $nowPlaying = "$mediaArtist - $mediaTitle"
                } elseif ($mediaTitle) {
                    $nowPlaying = $mediaTitle
                }
            }
        } catch {}
    }

    if (-not $nowPlaying) {
        $mediaProcs = Get-Process | Where-Object {
            $_.MainWindowTitle -ne "" -and ($_.ProcessName -match 'chrome|msedge|firefox|Spotify|vlc|Music\.UI|wmplayer|PotPlayer')
        } | Select-Object -First 4

        foreach ($p in $mediaProcs) {
            if ($p.ProcessName -eq 'Spotify' -and $p.MainWindowTitle -notmatch '^Spotify( Free| Premium)?$') {
                $nowPlaying = $p.MainWindowTitle
                break
            }
            if ($p.MainWindowTitle -match 'YouTube|SoundCloud|Anghami|Spotify|Netflix|VLC') {
                $nowPlaying = $p.MainWindowTitle -replace ' - Google Chrome$','' -replace ' - Microsoft Edge$','' -replace ' - YouTube$',''
                break
            }
        }
    }

    return @{
        activeWindow = $title
        nowPlaying = $nowPlaying
        mediaTitle = $mediaTitle
        mediaArtist = $mediaArtist
        mediaPlaying = $mediaPlaying
    }
}

$cpuCounter = New-Object System.Diagnostics.PerformanceCounter("Processor", "% Processor Time", "_Total")
$null = $cpuCounter.NextValue()

Write-Output '{"ready":true}'
[Console]::Out.Flush()

while ($true) {
    $line = [Console]::ReadLine()
    if ($null -eq $line) { break }
    $parts = $line.Trim().Split(' ', 2)
    $cmd = $parts[0]
    $arg = if ($parts.Length -gt 1) { $parts[1] } else { "" }

    $resp = @{ ok = $true; cmd = $cmd }

    try {
        switch ($cmd) {
            "stats" {
                $cpu = [math]::Round($cpuCounter.NextValue(), 0)
                $os = Get-CimInstance Win32_OperatingSystem
                $totalMemGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
                $freeMemGB = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
                $usedMemGB = [math]::Round($totalMemGB - $freeMemGB, 1)
                $ramPct = if ($totalMemGB -gt 0) { [math]::Round(($usedMemGB / $totalMemGB) * 100, 0) } else { 0 }

                $batt = Get-CimInstance Win32_Battery | Select-Object -First 1
                $battPct = if ($batt) { [int]$batt.EstimatedChargeRemaining } else { 100 }
                $charging = if ($batt) { ($batt.BatteryStatus -eq 2 -or $batt.BatteryStatus -eq 6) } else { $true }

                $media = Get-MediaInfo

                $resp.data = @{
                    cpu = $cpu
                    ramPct = $ramPct
                    ramUsedGB = $usedMemGB
                    ramTotalGB = $totalMemGB
                    battery = $battPct
                    charging = $charging
                    volume = [NovaAudioHelper]::GetVolumePercent()
                    muted = [NovaAudioHelper]::GetMuted()
                    activeWindow = $media.activeWindow
                    nowPlaying = $media.nowPlaying
                    mediaTitle = $media.mediaTitle
                    mediaArtist = $media.mediaArtist
                    mediaPlaying = $media.mediaPlaying
                }
            }
            "media_playpause" {
                if (-not (Invoke-SmtcCommand "playpause")) {
                    [NovaWinBridge]::TapKey([NovaWinBridge]::VK_MEDIA_PLAY_PAUSE)
                }
            }
            "media_next" {
                if (-not (Invoke-SmtcCommand "next")) {
                    [NovaWinBridge]::TapKey([NovaWinBridge]::VK_MEDIA_NEXT_TRACK)
                }
            }
            "media_prev" {
                if (-not (Invoke-SmtcCommand "prev")) {
                    [NovaWinBridge]::TapKey([NovaWinBridge]::VK_MEDIA_PREV_TRACK)
                }
            }
            "vol_up"          { [NovaWinBridge]::TapKey([NovaWinBridge]::VK_VOLUME_UP); $resp.volume = [NovaAudioHelper]::GetVolumePercent() }
            "vol_down"        { [NovaWinBridge]::TapKey([NovaWinBridge]::VK_VOLUME_DOWN); $resp.volume = [NovaAudioHelper]::GetVolumePercent() }
            "vol_mute"        {
                $m = -not [NovaAudioHelper]::GetMuted()
                [NovaAudioHelper]::SetMuted($m)
                $resp.muted = $m
            }
            "vol_set" {
                $v = [int]$arg
                [NovaAudioHelper]::SetVolumePercent($v)
                if ($v -gt 0) { [NovaAudioHelper]::SetMuted($false) }
                $resp.volume = [NovaAudioHelper]::GetVolumePercent()
                $resp.muted = [NovaAudioHelper]::GetMuted()
            }
            "action" {
                switch ($arg) {
                    "open_chrome"    { Start-Process "chrome.exe" }
                    "open_youtube"   { Start-Process "https://www.youtube.com" }
                    "open_spotify"   { Start-Process "https://open.spotify.com" }
                    "open_vscode"    { Start-Process "code" }
                    "open_terminal"  { Start-Process "wt.exe" -ErrorAction SilentlyContinue; if (-not $?) { Start-Process "powershell.exe" } }
                    "open_explorer"  { Start-Process "explorer.exe" }
                    "open_calc"      { Start-Process "calc.exe" }
                    "open_taskmgr"   { Start-Process "taskmgr.exe" }
                    "screenshot"     { Start-Process "ms-screenclip:" }
                    "minimize_all"   { [NovaWinBridge]::WinD() }
                    "lock_pc"        { [NovaWinBridge]::LockWorkStation() }
                    "sleep_display"  { [NovaWinBridge]::SleepMonitor() }
                    "open_spacedesk" {
                        $sd = "C:\Program Files\datronicsoft\spacedesk\spacedeskConsole.exe"
                        if (Test-Path $sd) { Start-Process $sd } else { $resp.ok = $false; $resp.error = "spacedeskConsole not found" }
                    }
                    default { $resp.ok = $false; $resp.error = "Unknown action: $arg" }
                }
            }
            "mouse_move" {
                $m = $arg.Trim().Split(' ', [System.StringSplitOptions]::RemoveEmptyEntries)
                if ($m.Length -ge 2) {
                    [NovaWinBridge]::MoveMouseRelative([int]$m[0], [int]$m[1])
                } else {
                    $resp.ok = $false
                    $resp.error = "Usage: mouse_move <dx> <dy>"
                }
            }
            "mouse_click" {
                switch ($arg.Trim()) {
                    "left"   { [NovaWinBridge]::LeftClick() }
                    "right"  { [NovaWinBridge]::RightClick() }
                    "double" { [NovaWinBridge]::DoubleClick() }
                    default  { $resp.ok = $false; $resp.error = "Unknown click: $arg" }
                }
            }
            "mouse_scroll" {
                [NovaWinBridge]::ScrollWheel([int]$arg.Trim())
            }
            "hotkey" {
                switch ($arg.Trim()) {
                    "alt_tab"      { [NovaWinBridge]::SendCombo([NovaWinBridge]::VK_MENU, 0, [NovaWinBridge]::VK_TAB) }
                    "ctrl_shift_t" { [NovaWinBridge]::SendCombo([NovaWinBridge]::VK_CONTROL, [NovaWinBridge]::VK_SHIFT, [NovaWinBridge]::VK_T) }
                    "switch_lang"  { [NovaWinBridge]::SendCombo([NovaWinBridge]::VK_MENU, [NovaWinBridge]::VK_SHIFT, 0) }
                    "copy"         { [NovaWinBridge]::SendCombo([NovaWinBridge]::VK_CONTROL, 0, [NovaWinBridge]::VK_C) }
                    "paste"        { [NovaWinBridge]::SendCombo([NovaWinBridge]::VK_CONTROL, 0, [NovaWinBridge]::VK_V) }
                    "undo"         { [NovaWinBridge]::SendCombo([NovaWinBridge]::VK_CONTROL, 0, [NovaWinBridge]::VK_Z) }
                    "close_tab"    { [NovaWinBridge]::SendCombo([NovaWinBridge]::VK_CONTROL, 0, [NovaWinBridge]::VK_W) }
                    "win_v"        { [NovaWinBridge]::SendCombo([NovaWinBridge]::VK_LWIN, 0, [NovaWinBridge]::VK_V) }
                    "mute_mic"     { $resp.micMuted = [NovaAudioHelper]::ToggleMicMute() }
                    default        { $resp.ok = $false; $resp.error = "Unknown hotkey: $arg" }
                }
            }
            "clip_get" {
                $clip = Get-Clipboard -Raw
                $resp.text = if ($null -ne $clip) { [string]$clip } else { "" }
            }
            "clip_set" {
                $b64 = $arg.Trim()
                if ($b64) {
                    $bytes = [System.Convert]::FromBase64String($b64)
                    $decoded = [System.Text.Encoding]::UTF8.GetString($bytes)
                    Set-Clipboard -Value $decoded
                } else {
                    Set-Clipboard -Value ""
                }
            }
            "open_custom" {
                $target = $arg.Trim()
                if (-not $target) {
                    $resp.ok = $false
                    $resp.error = "Empty target"
                } elseif ($target -match '[;&|`$<>]') {
                    $resp.ok = $false
                    $resp.error = "Invalid characters in target"
                } elseif ($target -match '^https?://\S+$' -or $target -match '^[a-zA-Z0-9._\\/: -]+$') {
                    Start-Process -FilePath $target
                } else {
                    $resp.ok = $false
                    $resp.error = "Unsupported target format"
                }
            }
            default {
                $resp.ok = $false
                $resp.error = "Unknown cmd"
            }
        }
    } catch {
        $resp.ok = $false
        $resp.error = $_.Exception.Message
    }

    Write-Output ($resp | ConvertTo-Json -Compress -Depth 4)
    [Console]::Out.Flush()
}
