<#
.SYNOPSIS
    Checks Windows patch installation status and system uptime.

.DESCRIPTION
    Checks one or more Windows computers for recently installed
    hotfixes and determines whether the system has rebooted within
    the configured uptime threshold.

    Supports checking:
        - The local computer.
        - A specified remote computer.
        - Multiple computers listed in hostnames.txt.

    Optionally displays detailed hotfix information for debugging.

.PARAMETER debug
    Displays detailed information about recently installed hotfixes.

.PARAMETER patchDate
    Number of days relative to the current date used to determine
    which hotfixes are considered recently installed.
    Defaults to 0 (today).

.PARAMETER localHost
    Checks the local computer instead of a remote computer or list.

.PARAMETER remoteHost
    Specifies a remote computer to check.

.NOTES
    Requires appropriate permissions to query remote computers.
    Uses Get-HotFix and CIM to retrieve system information.
#>


# Setting Parameters
param(
    [bool]$debug = $false,
    [int]$patchDate = 0,
    [bool]$localHost = $false,
    $remoteHost = $null,
    [ValidateRange(1, 72)]
    [int]$uptimeHours = 4
)

# Variables
$machines = $null
$status = $null

function Test-UptimeThreshold {
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$ComputerName,

        [ValidateRange(1, 72)]
        [int]$Hours = 4
    )

    # Get boot time from the target computer
    if ($ComputerName -eq $env:COMPUTERNAME) {
        $bootTime = (Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime
    }
    else {
        $bootTime = (Get-CimInstance -ClassName Win32_OperatingSystem -ComputerName $ComputerName -ErrorAction Stop).LastBootUpTime
    }

    # Calculate elapsed time since boot
    $uptime = (Get-Date) - $bootTime

    # Compare against configured threshold
    return ($uptime.TotalHours -lt $Hours)
}

if ($localHost -eq $true) {
    $machines = $env:COMPUTERNAME
}
elseif ($null -ne $remoteHost) {
    $machines = $remoteHost
}
else {
    # Set the path to your list of machines
    $machineListPath = ".\hostnames.txt"
    $machines = Get-Content -Path $machineListPath
}

# Look for patches installed relative to the current date
$pDate = (Get-Date).Date.AddDays($patchDate)

foreach ($machine in $machines) {
    try {
        # Initialize status for each machine
        $status = "$machine "

        # Get all hotfixes from the target machine
        $hotfixes = Get-HotFix -ComputerName $machine -ErrorAction Stop

        # Check for recently installed hotfixes
        $recentHotfixes = $hotfixes | Where-Object { $_.InstalledOn -ge $pDate }

        if ($recentHotfixes) {
            $status += "has been patched, "

            if ($debug) {
                $recentHotfixes | Format-Table HotFixID, Description, InstalledOn -AutoSize
            }
        }
        else {
            $status += "no patches installed, "
        }

        # Check uptime on the target machine
        switch (Test-UptimeThreshold -ComputerName $machine -Hours $uptimeHours) {
            $true  { $status += "and rebooted!" }
            $false { $status += "and not rebooted!" }
        }
    }
    catch {
        Write-Host "Failed to check $machine : $_"
    }

    Write-Output $status
    $status = $null
}
    Write-output $status
    $status = $null
}
