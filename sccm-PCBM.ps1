<#
.SYNOPSIS
    Repairs SCCM "Patches Can't Be Measured" issues.

.DESCRIPTION
    Performs cleanup and resets Windows Update components to help
    resolve SCCM software update scanning and compliance issues.

    Operations include:
        - Clears the SCCM client cache.
        - Clears the Windows temporary directory.
        - Removes local Group Policy data.
        - Stops the Windows Update service.
        - Removes the SoftwareDistribution folder.
        - Restarts the Windows Update service.
        - Triggers SCCM machine assignment and policy retrieval.
        - Initiates software update scanning and deployment evaluation.

.NOTES
    Designed for execution through SCCM.
    Requires administrative privileges.
#>

function waitForService ($value) {
    While ($value -ne "Stopped") { Start-Sleep -s 2 }
}

function stopService ($value) {
    $temp = Stop-Service -Name $value
}

function startService ($value) {
    $temp = Start-Service -Name $value
    return $temp
}

function returnServiceState ($value) {
    $temp = Get-Service -Name $value
    return $temp.Status
}

function removeItems($path) {
    get-childItem $path | Remove-Item -Recurse -Force  -ErrorAction SilentlyContinue | Out-Null
}

# 1.
removeItems("C:\Windows\ccmcache\")

# 2.
removeItems("C:\Windows\Temp")

# 3.
removeItems("C:\Windows\System32\GroupPolicy\")

# 4.
$service = "wuauserv"
stopService($service)
$serviceState = returnServiceState($service)
waitForService($serviceState)
remove-Item -Path C:\Windows\SoftwareDistribution -Force -Recurse

# 5.
startService($service)
Invoke-WMIMethod -Namespace root\ccm -Class SMS_CLIENT -Name TriggerSchedule "{00000000-0000-0000-0000-000000000021}" #Request Machine Assignments 
Invoke-WMIMethod -Namespace root\ccm -Class SMS_CLIENT -Name TriggerSchedule "{00000000-0000-0000-0000-000000000022}" #Evaluate Machine Policies 
Invoke-WMIMethod -Namespace root\ccm -Class SMS_CLIENT -Name TriggerSchedule "{00000000-0000-0000-0000-000000000113}" #Scan by Update Source
Invoke-WMIMethod -Namespace root\ccm -Class SMS_CLIENT -Name TriggerSchedule "{00000000-0000-0000-0000-000000000108}" #Software Updates Assignments Evaluation Cycle
