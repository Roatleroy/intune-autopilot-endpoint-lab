$Path = "HKLM:\SYSTEM\CurrentControlSet\Services\USBSTOR"
Set-ItemProperty -Path $Path -Name "Start" -Value 4 -Type DWord
Write-Output "Remediated: USB Storage set to Disabled (4)."
Exit 0
