$Path = "HKLM:\SYSTEM\CurrentControlSet\Services\USBSTOR"
$Value = (Get-ItemProperty -Path $Path -Name "Start" -ErrorAction SilentlyContinue).Start
if ($Value -eq 4) {
    Write-Output "Compliant: USB Storage is disabled."
    Exit 0
} else {
    Write-Output "Non-Compliant: USB Storage is enabled."
    Exit 1
}
