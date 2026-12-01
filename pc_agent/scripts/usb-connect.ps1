# Sets up USB reverse tunnel so the tablet can reach pc_agent at 127.0.0.1:3838
adb reverse tcp:3838 tcp:3838
if ($LASTEXITCODE -eq 0) {
    Write-Host "USB tunnel ready: Tablet 127.0.0.1:3838 -> PC 127.0.0.1:3838"
} else {
    Write-Warning "Failed to configure adb reverse. Check USB connection."
}
