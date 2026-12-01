#<#
.SYNOPSIS
    Runs SFC and DISM repairs and adjusts the Application event log size for a Windows Server 2016 patch-reversion issue.

.DESCRIPTION
    Checks for the Application event log MaxSize registry value and, when that
    value exists, replaces it with a DWORD value of 1,400,000. Then runs
    System File Checker (SFC /scannow) and DISM RestoreHealth against the
    online Windows image.

.PARAMETER reboot
    Set to a nonzero value to immediately restart the computer after the repair
    commands finish. Defaults to 0 (no restart).

.NOTES
    Requires administrative privileges.
    DISM may require access to a valid repair source.
    The script does not inspect the SFC or DISM exit codes.
    The registry value is only changed when MaxSize already exists.
    A requested restart is immediate.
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
