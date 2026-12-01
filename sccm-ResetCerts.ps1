#<#
.SYNOPSIS
    Removes certificates from the local Configuration Manager SMS certificate store and restarts the client service.

.DESCRIPTION
    Deletes the certificate entries found under the local machine SMS
    certificate store, then stops and starts the CcmExec service.

.NOTES
    Requires administrative privileges.
    This removes all certificates in the targeted SMS certificate store,
    not an individually selected certificate. Use only when intentionally
    resetting the local Configuration Manager client certificates.
#>

Get-ChildItem -Path HKLM:\SOFTWARE\Microsoft\SystemCertificates\SMS\Certificates -Recurse -ErrorAction SilentlyContinue | Remove-Item

# Restart SMS agent
net stop CcmExec
net start CcmExec
