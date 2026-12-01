<#
.SYNOPSIS
    Verifies whether a specified Windows ESU product key is installed.

.DESCRIPTION
    Uses slmgr.vbs to retrieve Windows licensing information and
    checks whether the installed product key matches the supplied
    key's final five characters.

    Reports whether the key is installed and, when available,
    displays its activation status.

.PARAMETER TargetKey
    The ESU product key to verify. Only the final five characters
    are used for comparison.

.EXAMPLE
    .\Check-ESUKey.ps1 -TargetKey "XXXXX-XXXXX-XXXXX-XXXXX-XXXXX"

.NOTES
    Read-only licensing check. Does not install or activate a key.
    Requires appropriate permissions to query Windows licensing.
    Returns exit code 0 if the key is found, or 1 if not found.
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$TargetKey
)

# Extract the last 5 characters of the target key for comparison
$TargetPartialKey = $TargetKey.Substring($TargetKey.Length - 5)

Write-Host "Checking for ESU Key ending in: $TargetPartialKey..."

# Run slmgr /dlv to get license info
# We redirect output to a temp file again to handle the asynchronous nature of vbs
$tempFile = "$env:TEMP\slmgr_dlv_$($PID).txt"
Start-Process -FilePath "cscript.exe" `
    -ArgumentList "//nologo", "C:\Windows\System32\slmgr.vbs", "/dlv" `
    -Wait `
    -RedirectStandardOutput $tempFile `
    -RedirectStandardError "$env:TEMP\slmgr_err_$($PID).txt"

$output = Get-Content $tempFile -Raw
Remove-Item $tempFile -ErrorAction SilentlyContinue

# Check if the partial key exists in the output
if ($output -match [regex]::Escape($TargetPartialKey)) {
    Write-Host "SUCCESS: The ESU key ending in '$TargetPartialKey' is currently installed." -ForegroundColor Green
    
    # Optional: Check activation status
    if ($output -match "License Status: Licensed") {
        Write-Host "Status: Active/Licensed" -ForegroundColor Green
    } elseif ($output -match "License Status: Unlicensed") {
        Write-Host "Status: Installed but NOT Activated" -ForegroundColor Yellow
    }
    
    exit 0
} else {
    Write-Host "NOT FOUND: The ESU key ending in '$TargetPartialKey' is NOT installed." -ForegroundColor Red
    exit 1
}
