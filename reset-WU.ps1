<#
.SYNOPSIS
    Resets Windows Update cryptographic components.

.DESCRIPTION
    Stops the Windows Update-related services, renames the
    Catroot2 folder to force its recreation, and restarts
    the services.

    Services affected:
        - BITS
        - Windows Update
        - Application Identity
        - Cryptographic Services

.NOTES
    Designed for SCCM deployment.
    Requires administrative privileges.
#>

$serviceName = @( 'bits', 'wuauserv', 'appidsvc', 'cryptsvc' )

# Stop services
foreach ($srvc in $serviceName) {
	Stop-Service -Name $srvc -Force
}

# Remove cert
Ren %systemroot%\System32\catroot2 catroot2.old
Rename-Item -Path "%systemroot%\System32\catroot2" -NewName "catroot2.old"

# Start services
foreach ($srvc in $serviceName) {
	Start-Service -Name $srvc
}
