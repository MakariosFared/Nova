# Installs a shortcut in Windows Startup folder so Nova Robot PC Agent launches automatically
$StartupDir = [Environment]::GetFolderPath("Startup")
$ShortcutPath = Join-Path $StartupDir "Nova Robot PC Agent.lnk"
$TargetVbs = Join-Path $PSScriptRoot "start-hidden.vbs"

$WshShell = New-Object -ComObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut($ShortcutPath)
$Shortcut.TargetPath = "wscript.exe"
$Shortcut.Arguments = "`"$TargetVbs`""
$Shortcut.WorkingDirectory = (Split-Path -Parent $PSScriptRoot)
$Shortcut.Description = "Nova Robot PC Companion Agent"
$Shortcut.Save()

Write-Host "Installed startup shortcut: $ShortcutPath"
