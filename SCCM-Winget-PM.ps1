<#
.SYNOPSIS
    SCCM Winget Application Deployment Script.

.DESCRIPTION
    Deploys applications using Winget under SYSTEM.

    Operations:
        Install
        Uninstall
        Update
        List

    Supports:
        Latest available version
        Specific application versions
        Mixed version deployments

.EXAMPLES

    List all applications:
    .\WingetDeploy.ps1 -List 1

    List specific application:
    .\WingetDeploy.ps1 -List 1 -WingetID "TeamViewer.TeamViewer"

    Install latest:
    .\WingetDeploy.ps1 -Install 1 -WingetID "Google.Chrome"

    Install specific version:
    .\WingetDeploy.ps1 -Install 1 -WingetID "Google.Chrome" -Version "130.0.6723.59"

    Install multiple latest:
    .\WingetDeploy.ps1 -Install 1 -WingetID "Google.Chrome,7zip.7zip"

    Install mixed versions:
    .\WingetDeploy.ps1 -Install 1 -WingetID "Google.Chrome,7zip.7zip" -Version "130.0.6723.59,"

    Check / run upgrades (no WingetID):
    .\WingetDeploy.ps1 -Update 1

    Update latest:
    .\WingetDeploy.ps1 -Update 1 -WingetID "Google.Chrome"

    Update specific version:
    .\WingetDeploy.ps1 -Update 1 -WingetID "Google.Chrome" -Version "130.0.6723.59"

    Update mixed versions:
    .\WingetDeploy.ps1 -Update 1 -WingetID "Google.Chrome,7zip.7zip" -Version ",24.09"

    Uninstall:
    .\WingetDeploy.ps1 -Uninstall 1 -WingetID "Google.Chrome"

.EXIT CODES
    0    Success
    1    Deployment failure
    2    Invalid parameters
    3    Winget unavailable
#>

[CmdletBinding()]
param (

    [bool]$List,
    [bool]$Uninstall,
    [bool]$Install,
    [bool]$Update,

    [string]$WingetID,

    [string]$Version,

    [string]$LogPath = "C:\temp\Logs\WingetDeployment.log"
)

$ErrorActionPreference = "Stop"

$script:WingetExe = $null
$script:WingetAvailable = $false
$script:Results = [System.Collections.Generic.List[object]]::new()

# ------------------------------------------------------------
# LOGGING
# ------------------------------------------------------------

function Write-Log {

    param (

        [AllowEmptyString()]
        [string]$Message = "",

        [ValidateSet("INFO", "SUCCESS", "WARNING", "ERROR")]
        [string]$Level = "INFO"
    )

    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

    $LogEntry = "[$Timestamp] [$Level] $Message"

    Add-Content -LiteralPath $LogPath -Value $LogEntry -Encoding UTF8
}

# ------------------------------------------------------------
# SCCM OUTPUT
# ------------------------------------------------------------

function Write-Status {

    param (

        [AllowEmptyString()]
        [string]$Message = "",

        [ValidateSet("INFO", "SUCCESS", "WARNING", "ERROR")]
        [string]$Level = "INFO"
    )

    Write-Log -Message $Message -Level $Level

    [Console]::Out.WriteLine($Message)
}

# ------------------------------------------------------------
# FIND WINGET
# ------------------------------------------------------------

function Find-Winget {

    try {

        $Packages = @(
            Get-AppxPackage -AllUsers -Name Microsoft.DesktopAppInstaller |
                Where-Object { $_.InstallLocation } |
                Sort-Object Version -Descending
        )

        foreach ($Package in $Packages) {

            $Candidate = Join-Path $Package.InstallLocation "winget.exe"

            if (Test-Path -LiteralPath $Candidate -PathType Leaf) {

                $script:WingetExe = $Candidate
                $script:WingetAvailable = $true

                return
            }
        }

        $script:WingetAvailable = $false
    }
    catch {

        $script:WingetAvailable = $false

        Write-Log "Winget discovery failed: $_" -Level ERROR
    }
}

# ------------------------------------------------------------
# EXECUTE WINGET
# ------------------------------------------------------------

function Invoke-Winget {

    param (

        [Parameter(Mandatory)]
        [string]$Command,

        [string]$PackageID,

        [AllowEmptyString()]
        [string]$PackageVersion
    )

    $Arguments = @(
        $Command,
        "--disable-interactivity",
        "--accept-source-agreements"
    )

    if ($PackageID) {

        $Arguments += @(
            "--id",
            $PackageID,
            "--exact"
        )
    }

    # INSTALL AND UPGRADE

    if ($Command -in @("install", "upgrade")) {

        $Arguments += @(
            "--silent",
            "--accept-package-agreements",
            "--scope",
            "machine"
        )

        # ONLY SPECIFY VERSION WHEN PROVIDED

        if (![string]::IsNullOrWhiteSpace($PackageVersion)) {

            $Arguments += @(
                "--version",
                $PackageVersion
            )
        }
    }

    # UNINSTALL

    if ($Command -eq "uninstall") {

        $Arguments += "--silent"
    }

    # TASK DESCRIPTION

    switch ($Command) {

        "list" {

            if ($PackageID) {
                $TaskDescription = "Listing: $PackageID"
            }
            else {
                $TaskDescription = "Listing installed applications"
            }
        }

        "install" {

            if ($PackageVersion) {
                $TaskDescription = "Installing: $PackageID (Version: $PackageVersion)"
            }
            else {
                $TaskDescription = "Installing: $PackageID (Latest available)"
            }
        }

        "upgrade" {

            if ($PackageID) {
                if ($PackageVersion) {
                    $TaskDescription = "Updating: $PackageID (Version: $PackageVersion)"
                }
                else {
                    $TaskDescription = "Updating: $PackageID (Latest available)"
                }
            }
            else {
                $TaskDescription = "Checking / running upgrades (no Package ID specified)"
            }
        }

        "uninstall" {
            $TaskDescription = "Uninstalling: $PackageID"
        }
    }

    Write-Status $TaskDescription

    Write-Log "Executing: winget $($Arguments -join ' ')"

    $ExitCode = 1
    $Status = "Failed"

    try {

        $WingetOutput = @(
            & $script:WingetExe @Arguments 2>&1
        )

        $ExitCode = $LASTEXITCODE

        foreach ($Line in $WingetOutput) {

            if ($null -ne $Line) {

                $OutputLine = $Line.ToString()

                Write-Log "WINGET: $OutputLine"

                [Console]::Out.WriteLine($OutputLine)
            }
        }

        if ($ExitCode -eq 0) {

            $Status = "Success"

            if ($Command -ne "list") {

                Write-Status "$Command completed successfully." -Level SUCCESS
            }
        }
        else {

            $Status = "Failed"

            Write-Status "$Command failed. Winget Exit Code: $ExitCode" -Level ERROR
        }
    }
    catch {

        $ExitCode = 1
        $Status = "Failed"

        Write-Status "Winget execution error: $_" -Level ERROR
    }

    # STORE RESULT

    $script:Results.Add(
        [PSCustomObject]@{

            PackageID = if ($PackageID) { $PackageID } else { "<All/None>" }

            Version = if ($PackageVersion) { $PackageVersion } else { "Latest" }

            Operation = $Command

            Status = $Status

            ExitCode = $ExitCode
        }
    )
}

# ------------------------------------------------------------
# MAIN EXECUTION
# ------------------------------------------------------------

try {

    # CREATE LOG DIRECTORY

    $LogDirectory = Split-Path -Path $LogPath -Parent

    if (!(Test-Path -LiteralPath $LogDirectory)) {

        New-Item -Path $LogDirectory -ItemType Directory -Force |
            Out-Null
    }

    # VALIDATE OPERATION

    $SelectedOperations = @(
        $List,
        $Uninstall,
        $Install,
        $Update
    ) | Where-Object { $_ }

    if ($SelectedOperations.Count -ne 1) {

        Write-Status "Specify exactly one operation." -Level ERROR

        exit 2
    }

    switch ($true) {

        $Install {
            $Operation = "install"
            break
        }

        $Uninstall {
            $Operation = "uninstall"
            break
        }

        $Update {
            $Operation = "upgrade"
            break
        }

        $List {
            $Operation = "list"
            break
        }
    }

    # PARSE AND VALIDATE PACKAGE IDS

    $PackageIDs = @()

    if (![string]::IsNullOrWhiteSpace($WingetID)) {

        $RawIDs = @(
            $WingetID -split ',' |
                ForEach-Object { $_.Trim() }
        )

        if ($RawIDs | Where-Object { [string]::IsNullOrWhiteSpace($_) }) {

            Write-Status "WingetID list contains an empty entry." -Level ERROR

            exit 2
        }

        $PackageIDs = @(
            $RawIDs | Select-Object -Unique
        )
    }

    # REQUIRE PACKAGE ID UNLESS OPERATION IS LIST OR UPGRADE

    if ($Operation -notin @("list", "upgrade") -and $PackageIDs.Count -eq 0) {

        Write-Status "Package ID is required for $Operation." -Level ERROR

        exit 2
    }

    # PARSE AND VALIDATE PACKAGE VERSIONS
    # PRESERVE EMPTY ENTRIES FOR MIXED VERSION DEPLOYMENTS

    $PackageVersions = @()

    if ($Operation -in @("install", "upgrade") -and
        ![string]::IsNullOrWhiteSpace($Version)) {

        if ($PackageIDs.Count -eq 0) {

            Write-Status "Cannot specify -Version without -WingetID." -Level ERROR

            exit 2
        }

        $PackageVersions = @(
            $Version -split ',' |
                ForEach-Object { $_.Trim() }
        )

        if ($PackageVersions.Count -ne $PackageIDs.Count) {

            Write-Status "Version count must match application count. Use empty entries for latest versions." -Level ERROR

            exit 2
        }
    }
    elseif ($Operation -in @("install", "upgrade")) {

        # NO VERSION PROVIDED = LATEST FOR ALL APPLICATIONS

        $PackageVersions = @(
            for ($i = 0; $i -lt $PackageIDs.Count; $i++) {
                ""
            }
        )
    }

    # LOCATE WINGET

    Find-Winget

    if (!$script:WingetAvailable) {

        Write-Status "Winget unavailable. Deployment aborted." -Level ERROR

        exit 3
    }

    # EXECUTE REQUESTED OPERATION

    if ($PackageIDs.Count -gt 0) {

        for ($i = 0; $i -lt $PackageIDs.Count; $i++) {

            $ID = $PackageIDs[$i]

            $PackageVersion = $null

            if ($Operation -in @("install", "upgrade")) {

                $PackageVersion = $PackageVersions[$i]
            }

            Invoke-Winget `
                -Command $Operation `
                -PackageID $ID `
                -PackageVersion $PackageVersion
        }
    }
    else {

        Invoke-Winget -Command $Operation
    }

    # --------------------------------------------------------
    # FINAL RESULT
    # --------------------------------------------------------

    $FailureCount = @(
        $script:Results | Where-Object { $_.Status -eq "Failed" }
    ).Count

    if ($FailureCount -gt 0) {

        if ($Operation -ne "list") {

            Write-Status "One or more applications failed." -Level ERROR
        }

        exit 1
    }

    if ($Operation -ne "list") {

        Write-Status "All requested operations completed successfully." -Level SUCCESS
    }

    exit 0
}
catch {

    Write-Status "FATAL ERROR: $_" -Level ERROR

    exit 1
}