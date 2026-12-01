<#
.SYNOPSIS
    Repairs a Windows Server 2016 patch-reversion issue by adjusting the Application event log size and running SFC and DISM health repairs.

.DESCRIPTION
    Updates the Application event log MaxSize registry value to 1,400,000 KB, runs System File Checker, and executes DISM RestoreHealth.

.PARAMETER reboot
    Set to 1 to immediately reboot the computer after the repair operations complete. Defaults to 0 (no reboot).

.NOTES
    Run with administrative privileges.
    DISM uses the online Windows image and may require access to a valid repair source.
    A reboot is immediate when requested.
#>

param ($reboot = 0)

# Values
$keyPath = "HKLM:\System\CurrentControlSet\Services\EventLog\Application"
$key = Get-ItemProperty -Path HKLM:\System\CurrentControlSet\Services\EventLog\Application | Select MaxSize

# Replacing keys
Write-Output "Fixing registry keys!"
if ($key -ne $null) {
	Remove-ItemProperty -Path $keyPath -Name MaxSize -ErrorAction SilentlyContinue | Out-Null
	New-ItemProperty -Path $keyPath -Name MaxSize -PropertyType Dword -Value 1400000  | Out-Null
}

# Kick off SFC /scannow
Write-Output "Running SFC!"
Start-Process -FilePath "C:\Windows\system32\sfc.exe" -ArgumentList "/scannow" -Wait

# Kick off Dism
Write-Output "Running DISM!"
Start-Process -FilePath "C:\Windows\system32\dism.exe" -ArgumentList "/online /cleanup-image /restorehealth" -Wait

if ($reboot) { shutdown -r -t 0 }
