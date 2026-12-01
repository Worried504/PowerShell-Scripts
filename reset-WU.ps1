#<#
.SYNOPSIS
    Attempts to reset selected Windows Update services and the Catroot2 folder.

.DESCRIPTION
    Stops BITS, Windows Update, Application Identity, and Cryptographic Services,
    attempts to rename the Catroot2 folder, and then restarts those services.

.NOTES
    Requires administrative privileges.
    REVIEW REQUIRED: The Catroot2 rename commands use CMD-style %systemroot%
    environment-variable syntax, which is not expanded by PowerShell. The
    current rename commands therefore need correction before this script
    can reliably perform the intended folder reset.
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
