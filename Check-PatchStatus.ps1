#<#
.SYNOPSIS
    Checks recent Windows hotfix installation and reboot status on local or remote computers.

.DESCRIPTION
    Retrieves installed hotfixes and system last-boot time for the local computer,
    a specified remote computer, or computers listed in .\hostnames.txt.
    Reports whether a hotfix was installed on the date calculated from PatchDate
    and whether the computer has rebooted within the configured uptime threshold.

.PARAMETER debug
    Displays details for hotfixes that match the patch-date filter.

.PARAMETER patchDate
    Number of days offset from today used to filter hotfix installation dates.
    Defaults to 0 (today).

.PARAMETER localHost
    Checks the local computer.

.PARAMETER remoteHost
    Specifies a remote computer to check.

.PARAMETER uptimeHours
    Uptime threshold, in hours, used to determine whether the computer has
    rebooted recently. Valid range: 1 through 72. Defaults to 4.

.NOTES
    Remote checks require appropriate permissions and remote management access.
    When neither LocalHost nor RemoteHost is supplied, the script reads
    .\hostnames.txt from the current working directory.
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
