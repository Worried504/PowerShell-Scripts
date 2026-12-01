<#
.SYNOPSIS
    Checks Windows Device Guard status and NTLMv1 SSO blocking configuration.

.DESCRIPTION
    Queries the Win32_DeviceGuard CIM class to determine whether
    Device Guard security services are running.

    Checks the BlockNtlmv1SSO registry value to determine whether
    NTLMv1 SSO blocking is configured.

    Reports the detected security service status and NTLM registry
    configuration using color-coded console output.

.NOTES
    Read-only security configuration check.
    Does not modify system settings.
    Requires appropriate permissions to query Device Guard status.
#>

# Variables
$cgIsSet = $false
$ntlmIsSet = $false
$ntlmValue = $null

$credGuard = (Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard).SecurityServicesRunning
$ntlm = (Get-ItemProperty -Path 'HKLM:\SYSTEM\currentcontrolset\control\lsa\msv1_0' -ErrorAction SilentlyContinue).BlockNtlmv1SSO

if ($ntlm -eq 1) {
    $ntlmIsSet = $true
    $ntlmValue = 1
}
if ($ntlm -eq 0)        { $ntlmValue = 0 }
if ($ntlm -eq $null)    { $ntlmValue = -1 }

if ($credGuard -contains 1) { $cgIsSet = $true }

# Cred guard output
if ($cgIsSet -eq $false ) {
    Write-Host "`tCredential Guard is not running" -ForegroundColor Red
    
}
else {
    Write-Host "`tCredential Guard is running" -ForegroundColor Green
}

# NTLM output
if ($ntlmIsSet -eq $false) {
    Write-Host "`tBlock NTLM is not set" -ForegroundColor Green    
}
else {
    Write-Host "`tBlock NTLM is set" -ForegroundColor Red
}

# Print key results
Write-Host "`tCred Guard = {$credGuard}"
Write-Host "`tNTLM Key = {$ntlmValue}"
