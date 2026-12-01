<#
.SYNOPSIS
    Enables or disables Remote Desktop on a Windows computer.

.DESCRIPTION
    Configures Windows Remote Desktop through registry settings
    and Windows Defender Firewall rules.

    When enabled:
        - Enables Remote Desktop connections.
        - Enforces Network Level Authentication (NLA).
        - Enables the Remote Desktop firewall rules.

    When disabled:
        - Disables Remote Desktop connections.
        - Disables the Remote Desktop firewall rules.

.PARAMETER Enable
    Boolean value specifying whether Remote Desktop should
    be enabled ($true) or disabled ($false).

.NOTES
    Designed for SCCM deployment.
    Requires administrative privileges.
    Returns exit code 0 on success and 1 on failure.
#>


<#
.SYNOPSIS
    Enables or disables Remote Desktop on a Windows computer.

.DESCRIPTION
    Configures Windows Remote Desktop through registry settings
    and Windows Defender Firewall rules.

    When enabled:
        - Enables Remote Desktop connections.
        - Enforces Network Level Authentication (NLA).
        - Enables Remote Desktop firewall rules.

    When disabled:
        - Disables Remote Desktop connections.
        - Disables Remote Desktop firewall rules.

.PARAMETER Enable
    Boolean value specifying whether Remote Desktop should
    be enabled ($true) or disabled ($false).

.NOTES
    Designed for SCCM deployment.
    Requires administrative privileges.
    Returns exit code 0 on success and 1 on failure.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [bool]$Enable
)

$ErrorActionPreference = "Stop"

$tsPath = 'HKLM:\System\CurrentControlSet\Control\Terminal Server'
$rdpPath = 'HKLM:\System\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp'

$FirewallRules = @(
    'RemoteDesktop-UserMode-In-TCP',
    'RemoteDesktop-UserMode-In-UDP'
)

try {

    if ($Enable) {

        # Enable RDP
        Set-ItemProperty -Path $tsPath -Name "fDenyTSConnections" -Value 0

        # Enforce Network Level Authentication
        Set-ItemProperty -Path $rdpPath -Name "UserAuthentication" -Value 1

        # Enable RDP firewall rules
        Enable-NetFirewallRule -Name $FirewallRules

        Write-Output "Remote Desktop has been enabled."
    }
    else {

        # Disable RDP
        Set-ItemProperty -Path $tsPath -Name "fDenyTSConnections" -Value 1

        # Disable RDP firewall rules
        Disable-NetFirewallRule -Name $FirewallRules

        Write-Output "Remote Desktop has been disabled."
    }

    exit 0
}
catch {

    Write-Output "ERROR: Failed to configure Remote Desktop."
    Write-Output $_.Exception.Message

    exit 1
}
