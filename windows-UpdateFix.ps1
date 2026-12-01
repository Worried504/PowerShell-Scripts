#<#
.SYNOPSIS
    Enables or disables the Windows Update and Windows Modules Installer services.

.DESCRIPTION
    Changes the startup type and running state of the TrustedInstaller and
    wuauserv services. The On state sets both services to Automatic and starts
    them. The Off state stops both services and sets their startup type to
    Disabled.

.PARAMETER State
    Specify "on" to enable and start both services, or "off" to stop and
    disable them. The script currently does not validate the supplied value;
    any non-empty value other than "on" follows the Off path.

.NOTES
    Requires administrative privileges.
    Disabling TrustedInstaller and Windows Update can interfere with servicing
    and patch installation. Restore the services when maintenance is complete.
#>

# Required parameter
Param([string]$state = "")

# List of services
$service = @('TrustedInstaller', 'wuauserv')

function updateServices {
	
	
	if($state -match "on") {
		foreach ($i in $service) {
			Set-Service $i -StartupType Automatic #Enable services
			Start-Service -Name $i								
		}		
	}
	else{
		foreach ($i in $service) {
			Stop-Service -Name $i
			Set-Service $i -StartupType Disabled #Enable services			
		}				
	}
}

# Function call and check
if ($state -ne "") { updateServices }
else { Write-Output "`nPlease use the -State switch and set it to either `"on`" or `"off`"`n" }
