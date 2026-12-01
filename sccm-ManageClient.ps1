#<#
.SYNOPSIS
    Installs, uninstalls, repairs, or performs remote installation tasks for the Configuration Manager client.

.DESCRIPTION
    Provides local Install, Uninstall, and Repair operations, plus RemoteInstall
    and RemoteRepair workflows. Repair removes the existing client, clears
    selected BITS data, runs an external WMI repair batch file, and reinstalls
    the client. Installation settings such as site code, management point,
    site server, DNS suffix, and source folder are configured in the script.

.PARAMETER Install
    Performs a local client installation after connectivity checks.

.PARAMETER Uninstall
    Runs the configured client cleanup utility and removes selected client
    folders and SMS certificates.

.PARAMETER Repair
    Removes the existing client, performs BITS and WMI cleanup, and reinstalls
    the client.

.PARAMETER RemoteInstall
    Runs the configured remote/CMG installation command file after clearing
    SMS certificates.

.PARAMETER RemoteRepair
    Performs cleanup and BITS/WMI repair, then runs the configured remote
    installation command file.

.NOTES
    Requires administrative privileges and environment-specific configuration.
    External files are expected under the configured local source directory,
    including ccmclean.exe, sccmWMIFix.bat, ccmsetup.exe, and install_cmg.cmd
    as applicable.
    Local Install and Repair connectivity checks can prompt with Read-Host;
    these workflows are not fully unattended as currently written.
    Select one operation switch per invocation.
#>

Param (
    [Switch]$Install,
    [Switch]$Uninstall,
    [Switch]$Repair,
    [Switch]$RemoteInstall,
    [Switch]$RemoteRepair
)

# Custom settings (Variables)
$smsSite = ""		# SMS Site code
$sccmHost = ""		# Primary site server
$mp = ""			# Management point
$dnsSuffix = ""		# ".domain.com"
$xmlURL = ""		# Provide this so network checks and do their validations.
$folder = "client-New"
$localPath = "C:\Temp\$folder"

# CMG is being installed via a .cmd file

############################# Function Logging ###############################
function Write-Log {
    param (
        [string]$Message,
        [string]$FilePath = "c:\temp\Manage-SCCMClient.log"
    )
    $timestamp = Get-Date -Format "dd-MM-yyyy:HH:mm"
    Add-Content -Path $FilePath -Value "$timestamp - $Message"
}

############################# Function Display Status ###############################
# Display animated status function
function displayStatus {
	param(
			[Parameter(Mandatory = $true)] $message,
			[Parameter(Mandatory = $true)] $processName
		)
	$star = @("/", "|", "\", "-")
	$i = 0
		
	# Check if process exists BEFORE starting to avoid infinite wait/errors
	if (-not (Get-Process -Name $processName -ErrorAction SilentlyContinue)) {
		Write-Host "$message (Process not found or already finished)"
		Write-Log "$message (Process not found or already finished)"
		return
	}

	$startPos = $HOST.UI.RawUI.CursorPosition
	
	while (Get-Process -Name $processName -ErrorAction SilentlyContinue) {     
		Write-Host -NoNewline "$message $($star[$i])"
		Start-Sleep -Milliseconds 100 # 50ms is very fast; 100ms looks smoother
		$HOST.UI.RawUI.CursorPosition = $startPos
		$i = ($i + 1) % 4
	}

	# Clean up: Overwrite the last spinner with a space or a 'Done!'
	Write-Host "$message Done!`n"
	Write-Log "$message Done!"
}

################################# Function ends ########################################

################################# Function SMS Certs ###################################
function Remove-Certs {
	# Remove old cert keys in registery
	try {
		Get-ChildItem -Path "HKLM:\SOFTWARE\Microsoft\SystemCertificates\SMS\Certificates" -Recurse -ErrorAction SilentlyContinue | Remove-Item -ErrorAction SilentlyContinue
		Write-Log "Cleared SMS Certs."
	}
	catch { write-Log "No SMS certs to remove.\n" }
}
################################# Function ends ########################################

################################## Function Removal ####################################
function removeSCCM {	
	# Run cleanup process (ccmclean)
    if (Test-Path $localPath) {
	    Start-Process -FilePath "$localPath\ccmclean.exe" -ArgumentList "/q"
	    displayStatus -message "UnInstalling!`n" -processName "ccmclean"

	    # Remove old folders (ccmsetup & ccm)
	    Get-ChildItem C:\Windows\CCM | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
	    Remove-Item C:\Windows\CCM-Install -Recurse -Force -ErrorAction SilentlyContinue
	    Remove-Item C:\Windows\ccmcache -Recurse -Force -ErrorAction SilentlyContinue
	    Remove-Item C:\Windows\ccmsetup -Recurse -ErrorAction SilentlyContinue

	    Remove-Certs
    }
    else { Write-Host "$localPath file path not found!`n" }
}
################################# Function ends ########################################

################################# Function Fix BITs ####################################
function FixWinBits {
    # Stop bits service
    Stop-Service -Name "BITS"

    # Clear DNS Cache
    Clear-DnsClientCache

    # Clear up old bits data
    Get-ChildItem -Path "C:\ProgramData\Microsoft\Network\Downloader" -Recurse | Where-Object { $_.Name -like "qmgr*" } | Remove-Item -Force
    
    # Reset bits
    Start-Process -FilePath "bitsadmin" -ArgumentList "/reset /allusers"

    #Restart bits
    Start-Service -Name "BITS"
}
################################# Function ends ########################################

############################# Function Test-connectivity ###############################
function Test-Connectivity {
	# Connectivity test
	$ping = Test-Connection $sccmHost -Quiet

	if (-not $ping) {
		Write-Host "Connectivity failed."
		$response = (Read-Host "Do you wish to continue? (Y/N)").ToLower()

		if ([string]::IsNullOrWhiteSpace($response) -or $response -eq "n") {
			Write-Host "Action cancelled by default."
			exit
		}
	}

	$tempXML = Invoke-Webrequest $xmlURL -DisableKeepAlive -UseBasicParsing -ErrorAction SilentlyContinue
	
		if ($tempXML.StatusCode -ne 200) {
		Write-Host "Unable to communicate XML broker."
		$result = (Read-Host "Do you wish to continue? (Y/N)").Trim().ToLower()
		
		# Check if they DIDN'T type 'y'
    	if ($result -ne "y") {
			Write-Host "Action cancelled by default."
        	exit
    	}

	}
}
################################# Function ends ########################################

############################### Function Installation #################################
function Stat-Installation {
	$installer = "ccmsetup.exe"
	Write-Log "Source directory: $localPath\$installer"

	# Clear out certs before starting
	Remove-Certs

	Start-Process -FilePath $installer -WorkingDirectory "$localPath" -ArgumentList "/MP:$mp", "/source:$localPath", "SMSSITECODE=$smsSite", "FSP=$sccmHost", "DNSSUFFIX=$dnsSuffix"
}
################################# Function ends ########################################

################################## Function Remote ####################################
function Remote-Installation {
	$installer = "install_cmg.cmd"
	Write-Log "Source directory: $localPath\$installer"

	Start-Process -FilePath $installer -WorkingDirectory "$localPath"
}
################################# Function ends #######################################

# Logic of the script (Execution)
switch ($true) {
	$Install {
		Write-Host "Starting Installation process..." -ForegroundColor Green
		Write-Host "1. Connectivity Testing." -ForegroundColor Green
		Test-connectivity

		Write-Host "2. Installation of agent." -ForegroundColor Green
		Stat-Installation
		displayStatus -message "Installing!  " -processName "ccmsetup"

		Write-Host "3. Installation complete!" -ForegroundColor Green
	}

	$Uninstall {
		Write-Host "1. Removal of SCCM Agent." -ForegroundColor Green
		removeSCCM
	}

	$Repair {
		Write-Host "1. Removal of SCCM Agent." -ForegroundColor Green
		removeSCCM

		Write-Host "2. Fixing BITS." -ForegroundColor Green
		FixWinBits

		Write-Host "3. Fixing WMI." -ForegroundColor Green
		$fix1 = Test-Path -Path "$localPath\sccmWMIFix.bat"
		if (-not($fix1)) {
			Write-Log "Missing sccmWMIFix.bat in: $localPath"
			Write-Host "Missing sccmWMIFix.bat in: $localPath" -ForegroundColor Red
			exit
		}
		Start-Process -FilePath "$localPath\sccmWMIFix.bat" -Wait

		Write-Host "4. Re-install SCCM Agent." -ForegroundColor Green
		Stat-Installation
		displayStatus -message "Installing!  " -processName "ccmsetup"
	}

	$RemoteInstall {
		Write-Host "Starting Installation process..." -ForegroundColor Green
		Write-Host "1. Removing old SMS certs..." -ForegroundColor Green
		Remove-Certs

		Write-Host "2. Installation of agent." -ForegroundColor Green
		Remote-Installation
		displayStatus -message "Installing!  " -processName "ccmsetup"
		Write-Host "3. Installation complete!" -ForegroundColor Green
	}

	$RemoteRepair {
		Write-Host "1. Removal of SCCM Agent." -ForegroundColor Green
		removeSCCM

		Write-Host "2. Fixing BITS." -ForegroundColor Green
		FixWinBits

		Write-Host "3. Fixing WMI." -ForegroundColor Green
		$fix1 = Test-Path -Path "$localPath\sccmWMIFix.bat"
		if (-not($fix1)) {
			Write-Log "Missing sccmWMIFix.bat in: $localPath"
			Write-Host "Missing sccmWMIFix.bat in: $localPath" -ForegroundColor Red
			exit
		}
		Start-Process -FilePath "$localPath\sccmWMIFix.bat" -Wait

		Write-Host "4. Re-install SCCM Agent." -ForegroundColor Green

		Remote-Installation
		displayStatus -message "Installing!  " -processName "ccmsetup"
		Write-Host "3. Installation complete!" -ForegroundColor Green
	}

	Default {
		Write-Warning "Thank you for using: Manage-SCCMClient.ps1`n"
		Write-Warning "In order to use this PowerShell script you select one of the following switches: "
		Write-Warning "-Install, Used for doing a fresh clean install (no previous agent).`n"
		Write-Warning "-Uninstall, Used for removing the SCCM Agent.`n"
		Write-Warning "-RemoteInstall -regToken `"<keyhere>`", Used for removing the SCCM Agent.`n"
		Write-Warning "-RemoteRepair -regToken `"<keyhere>`", Used for removing the SCCM Agent.`n"
		Write-Warning "-Repair, Used for removing, cleaning, and re-installing the agent.`n`n"
		Write-Warning "**Note: Based on our experience with the Agent we have found the following issues creep up."
		Write-Warning "Occassionaly BITS acts up.  WMI corruption most frequently followed by partical installs."
	}
}
