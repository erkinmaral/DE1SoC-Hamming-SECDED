Set-Location $PSScriptRoot

Write-Host "Looking for USB-Serial port..."

$port = Get-WmiObject Win32_SerialPort |
        Where-Object { $_.Description -match "CH340|CH341|CP210|USB Serial" } |
        Select-Object -First 1 -ExpandProperty DeviceID

if ($port) {
    Write-Host "Found: $port"
} else {
    Write-Host "No USB-Serial device found automatically."
    $port = Read-Host "Enter COM port (e.g. COM5)"
}

Write-Host ""
Write-Host "Starting monitor on $port ..."
Write-Host "Press Ctrl+C to stop."
Write-Host ""

& "C:\Users\erkin\AppData\Local\Programs\Python\Python313\python.exe" uart_monitor.py $port
