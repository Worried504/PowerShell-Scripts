<#
.SYNOPSIS
    Removes targeted applications using Windows Uninstall registry entries.

.DESCRIPTION
    Searches the 32-bit and 64-bit Windows Uninstall registry locations
    for applications matching the supplied application name.

    Retrieves the registered uninstall command and executes it to
    remove the matching application.

    Supports:
        - MSI and EXE-based uninstall commands.
        - Application name matching.
        - Excluding specified applications.
        - Stopping associated processes before removal.
        - Optional debugging output.

    Designed for targeted application removal through SCCM when
    applications are missing or incorrectly displayed in
    Windows Apps & Features.

.PARAMETER appName
    Application name or partial name used to identify the
    installed application in the registry.

.PARAMETER enableDebug
    Enables additional output showing application names,
    versions, and uninstall commands.

.PARAMETER excludeApp
    Excludes applications matching the specified name.

.PARAMETER cProcess
    Optional array of process names to stop before uninstalling.

.PARAMETER myArgs
    Additional arguments passed to the uninstall command.

.NOTES
    Requires administrative privileges.
    Designed for SCCM deployment.

    Uses registry uninstall entries to locate applications.
    Does not directly remove application files or registry entries.
#>


<#
.SYNOPSIS
    Removes targeted applications using Windows Uninstall registry entries.

.DESCRIPTION
    Searches the 32-bit and 64-bit Windows Uninstall registry locations
    for applications matching the supplied application name.

    Retrieves the registered uninstall command and executes it to
    remove matching applications.

    Supports:
        - MSI and EXE-based uninstall commands.
        - Application name matching.
        - Excluding specified applications.
        - Stopping associated processes before removal.
        - Additional uninstall arguments.
        - Optional debugging output.

    Designed for targeted application removal through SCCM when
    applications are missing or incorrectly displayed in
    Windows Apps & Features.

.PARAMETER appName
    Application name or partial name used to identify installed software.

.PARAMETER enableDebug
    Enables additional output showing application names, versions,
    registry locations, and uninstall commands.

.PARAMETER excludeApp
    Excludes applications whose display names contain this text.

.PARAMETER cProcess
    Optional array of process names to stop before uninstalling.

.PARAMETER myArgs
    Additional arguments passed to the uninstall command.
    For EXE uninstallers, supply the appropriate silent arguments
    when required by the application vendor.

.NOTES
    Author: Sean Richards
    Requires: Administrative privileges
    Designed for SCCM deployment.

    Uses registry uninstall entries to locate applications.
    Does not directly delete application files or registry entries.

    Exit Codes:
        0    = Success / application not found
        1    = Uninstallation failure
        3010 = Success, reboot required
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$appName,

    [Parameter(Mandatory = $false)]
    [bool]$enableDebug = $false,

    [string]$excludeApp = $null,

    [string[]]$cProcess = $null,

    [string]$myArgs = ""
)

# Registry locations
$64bit_uninstallKey = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"
$32bit_uninstallKey = "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall"

$uninstallMatches = @()
$failed = $false
$rebootRequired = $false

# Parse uninstall command into executable and arguments
function Split-UninstallCommand {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Command
    )

    $Command = [Environment]::ExpandEnvironmentVariables($Command.Trim())

    # Handle quoted executable paths
    if ($Command -match '^\s*"([^"]+)"\s*(.*)$') {
        return @{
            FilePath  = $Matches[1]
            Arguments = $Matches[2].Trim()
        }
    }

    # Handle unquoted executable paths
    if ($Command -match '^\s*(\S+)\s*(.*)$') {
        return @{
            FilePath  = $Matches[1]
            Arguments = $Matches[2].Trim()
        }
    }

    throw "Unable to parse uninstall command: $Command"
}

# Stop associated processes
if ($cProcess) {
    $processList = $cProcess | ForEach-Object {
        $_ -split ','
    }

    foreach ($processName in $processList) {
        $processName = $processName.Trim()

        if ([string]::IsNullOrWhiteSpace($processName)) {
            continue
        }

        try {
            $runningProcesses = Get-Process -Name $processName -ErrorAction SilentlyContinue

            if ($runningProcesses) {
                if ($enableDebug) {
                    Write-Host "Stopping process: $processName"
                }

                $runningProcesses | Stop-Process -Force -ErrorAction Stop
            }
        }
        catch {
            Write-Warning "Unable to stop process $processName : $_"
        }
    }
}

# Search 32-bit and 64-bit uninstall registry locations
$paths = @($32bit_uninstallKey, $64bit_uninstallKey)

foreach ($path in $paths) {

    try {
        $keys = Get-ChildItem -Path $path -ErrorAction Stop
    }
    catch {
        if ($enableDebug) {
            Write-Host "Unable to access registry location: $path"
        }
        continue
    }

    foreach ($key in $keys) {

        try {
            $props = Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction Stop

            if ([string]::IsNullOrWhiteSpace($props.DisplayName)) {
                continue
            }

            # Match application name
            if ($props.DisplayName -notlike "*$appName*") {
                continue
            }

            # Exclude specified applications
            if (
                -not [string]::IsNullOrWhiteSpace($excludeApp) -and
                $props.DisplayName -like "*$excludeApp*"
            ) {
                continue
            }

            $uninstallMatches += $props

            if ($enableDebug) {
                Write-Host "`nFound: $($props.DisplayName)"
                Write-Host "Version: $($props.DisplayVersion)"
                Write-Host "Registry: $path\$($key.PSChildName)"
            }

            # Prefer the quiet uninstall command when available
            $uninstallCommand = $props.QuietUninstallString

            if ([string]::IsNullOrWhiteSpace($uninstallCommand)) {
                $uninstallCommand = $props.UninstallString
            }

            if ([string]::IsNullOrWhiteSpace($uninstallCommand)) {
                Write-Warning "No uninstall command found for $($props.DisplayName)"
                $failed = $true
                continue
            }

            if ($enableDebug) {
                Write-Host "Uninstall command: $uninstallCommand"
            }

            # Parse the uninstall command
            $command = Split-UninstallCommand -Command $uninstallCommand

            $app = $command.FilePath
            $addArgs = $command.Arguments

            # MSI uninstall handling
            if ($app -match '(?i)msiexec(\.exe)?$') {

                # Convert MSI install/maintenance switch to uninstall
                $addArgs = $addArgs -replace '(?i)(^|\s)/I(?=\s*\{)', '$1/X'

                # Add additional arguments
                if (-not [string]::IsNullOrWhiteSpace($myArgs)) {
                    $addArgs = "$addArgs $myArgs"
                }

                # Ensure silent execution
                if ($addArgs -notmatch '(?i)(^|\s)/(q|quiet|passive|qb|qr|qf)') {
                    $addArgs += " /qn"
                }

                # Prevent automatic reboot
                if ($addArgs -notmatch '(?i)(^|\s)/norestart') {
                    $addArgs += " /norestart"
                }

                $app = "msiexec.exe"
            }
            else {
                # EXE uninstall handling
                if (-not [string]::IsNullOrWhiteSpace($myArgs)) {
                    $addArgs = "$addArgs $myArgs"
                }
            }

            # Execute uninstall command
            Write-Host "Removing: $($props.DisplayName)"

            $process = Start-Process `
                -FilePath $app `
                -ArgumentList $addArgs `
                -Wait `
                -PassThru `
                -ErrorAction Stop

            if ($enableDebug) {
                Write-Host "Uninstaller exit code: $($process.ExitCode)"
            }

            switch ($process.ExitCode) {
                0 {
                    Write-Host "Successfully removed: $($props.DisplayName)" -ForegroundColor Green
                }

                3010 {
                    Write-Host "Removed: $($props.DisplayName) - reboot required." -ForegroundColor Yellow
                    $rebootRequired = $true
                }

                1641 {
                    Write-Host "Removed: $($props.DisplayName) - restart initiated." -ForegroundColor Yellow
                    $rebootRequired = $true
                }

                default {
                    Write-Warning "Uninstall failed for $($props.DisplayName). Exit code: $($process.ExitCode)"
                    $failed = $true
                }
            }
        }
        catch {
            Write-Warning "Error processing $($key.PSChildName): $_"
            $failed = $true
        }
    }
}

# Final results
if ($enableDebug) {
    Write-Host "`nApplications found: $($uninstallMatches.Count)"
}

if ($uninstallMatches.Count -eq 0) {
    Write-Host "No matching applications found: $appName"
}

if ($failed) {
    exit 1
}

if ($rebootRequired) {
    exit 3010
}

exit 0
