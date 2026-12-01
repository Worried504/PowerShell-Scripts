<#
.SYNOPSIS
    SCCM agent clean up cert.
.DESCRIPTION
    Removed the Agent certs from the machine.
.NOTES
    SCCM has a habit of breaking due to bad certs.  This script removes those certs and restarts the agent service.
#>

Get-ChildItem -Path HKLM:\SOFTWARE\Microsoft\SystemCertificates\SMS\Certificates -Recurse -ErrorAction SilentlyContinue | Remove-Item

# Restart SMS agent
net stop CcmExec
net start CcmExec
