<#
.SYNOPSIS
    Clear up folders for SCCM with checks.

.DESCRIPTION
    Create a task that checks weekly for folder bloat and remove it..

.PARAMETER RegistrySettings
    -None.

.EXAMPLE
    .\cleanSCCMFolders.ps1
    Copy the script to c:\scripts\.

.NOTES
    Author: Sean Richards
    Date: 02/09/2026
    Requires: Administrative privileges
    Last Updated: 03/10/2026
#>
#Variables
$sourceDir = "C:\scripts"
$log = $null
$logfile = "$sourceDir\sccmCleanUp.log"
$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

<##################### Function ###################>
function Write-Log {
    param (
        [string]$Message
    )
    $timestamp = Get-Date -Format "dd-MM-yyyy:HH:mm"
    Add-Content -Path $logfile -Value "$timestamp - $Message"
}
<##################### End Function ###################>

<##################### Function ###################>
function create-task {
    # Configuration
    $taskName = "Weekly SCCM Cleanup"
    $scriptPath = "$sourceDir\cleanSCCMFolders.ps1"
    $maxSizeGB = 5

    # --- PART 1: Task Presence Check ---
    $existingTask = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue

    if ($null -ne $existingTask) {
        Write-Log "Scheduled task '$taskName' already exists. Skipping all actions."
        return # Exits the script entirely
    }

    Write-Log "Task not found. Registering scheduled task..."

    $action = New-ScheduledTaskAction -Execute "PowerShell.exe" -Argument "-WindowStyle Hidden -ExecutionPolicy Bypass -File `"$scriptPath`""
    $trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Friday -At 11:00pm
    $principal = New-ScheduledTaskPrincipal -UserId "NT AUTHORITY\SYSTEM" -LogonType ServiceAccount -RunLevel Highest

    Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Description "Cleans folder if over 5GB"
}
<##################### End Function ###################>

# Create the task
create-task

# Configuration
$folderPath = "C:\Program Files (x86)\ConfigMgr10\AdminConsoleSetup"
$maxSizeGB = 5

# Calculate size in bytes
$folderSize = (Get-ChildItem $folderPath -Recurse -Force | Measure-Object -Property Length -Sum).Sum

# Convert bytes to GB
$folderSizeGB = $folderSize / 1GB

if ($folderSizeGB -gt $maxSizeGB) {
    Write-Log "Folder size ($folderSizeGB GB) exceeds limit. Purging files..."
    # Deletes all items inside, keeps the folder
    Get-ChildItem -Path $folderPath -Recurse | Remove-Item -Force -Recurse
} else {
    Write-Log "Folder size is within limits ($folderSizeGB GB)."
}
