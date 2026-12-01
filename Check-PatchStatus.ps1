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
param($debug = $false, $patchDate = 0, $localHost = $false, $remoteHost = $null)

# Variables
$machines = $null
$status = $null

function Test-UptimeThreshold {
    [CmdletBinding()]
    [OutputType([bool])]

	Param (
	        [ValidateRange(1, 72)]
        	[int] $Hours = 4
		)

	# Get the last boot time via CIM (fast and works on modern Windows)
	$bootTime = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime

	# Calculate the elapsed time since boot
	$uptime   = (Get-Date) - $bootTime

	# Compare against 4 hours (4 * 60 minutes)
	return $uptime.TotalHours -lt $hours
}


if ($localHost -eq $true) {
    $machines = $env:COMPUTERNAME.ToString()
    $status = "$machines "
}
elseif ($null -ne $remoteHost) { $machines = $remoteHost }
else {
    # Set the path to your list of machines
    $machineListPath = ".\hostnames.txt"
    $machines = Get-Content -Path $machineListPath
}

# Look for any patches installed today
$pDate = (Get-Date).date.AddDays($patchDate)

foreach ($machine in $machines) {
    try {
        # Get all hotfixes from the remote machine
        $hotfixes = Get-HotFix -ComputerName $machine -ErrorAction Stop

        # Check if any hotfix was installed in the last 4 hours
        $recentHotfixes = $hotfixes | Where-Object { $_.InstalledOn -ge $pDate }
        
        if ($recentHotfixes) {
            $status += "$machine has been patched, "
            if($debug) { $recentHotfixes | Format-Table HotFixID, Description, InstalledOn -AutoSize }
        } else {
            $status += "$machine, no patches installed, "
        }

        # Check for boot time
        switch (Test-UptimeThreshold) {
            $true  { $status += "and rebooted!" }
            $false { $status += "and not rebooted!" }
        }
    }
    catch {
        Write-Host "Failed to check $machine : $_"
    }

    Write-output $status
    $status = $null
}
