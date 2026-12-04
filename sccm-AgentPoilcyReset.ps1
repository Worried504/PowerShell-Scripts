<#
    .SYNOPSIS
    Resets SCCM Agent policy.

    .DESCRIPTION
    Resets policy for the SCCM Agent
#>

# Reset SCCM policy
Invoke-CimMethod -Namespace "root\ccm" -ClassName "SMS_Client" -MethodName "ResetPolicy" -Arguments @{ uFlags = [UInt32]1 }

# Restart services and have it check in
Restart-Service -Name "CcmExec" -Force
Invoke-CimMethod -Namespace "root\ccm" -ClassName "SMS_Client" -MethodName "TriggerSchedule" -Arguments @{ sScheduleID = "{00000000-0000-0000-0000-000000000021}" }
Invoke-CimMethod -Namespace "root\ccm" -ClassName "SMS_Client" -MethodName "TriggerSchedule" -Arguments @{ sScheduleID = "{00000000-0000-0000-0000-000000000121}" }