
<#
.SYNOPSIS
    Installs and activates a Windows ESU product key.

.DESCRIPTION
    Installs the supplied Extended Security Updates (ESU)
    product key using slmgr.vbs, initiates activation, and
    verifies the activation result.

.NOTES
    Designed for SCCM deployment.
    Requires administrative privileges.
    ESU product key must be supplied at execution time.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$ESUKey
)

# Helper function to run slmgr and capture output
function Invoke-Slmgr {
    param(
        [string]$ArgumentList
    )

    $OutFile = "$env:TEMP\slmgr_out_$($PID).txt"
    $ErrFile = "$env:TEMP\slmgr_err_$($PID).txt"

    $process = Start-Process -FilePath "cscript.exe" `
        -ArgumentList "//nologo", "C:\Windows\System32\slmgr.vbs", $ArgumentList `
        -Wait `
        -PassThru `
        -RedirectStandardOutput $OutFile `
        -RedirectStandardError $ErrFile

    $output = Get-Content $OutFile -Raw -ErrorAction SilentlyContinue
    $errorOutput = Get-Content $ErrFile -Raw -ErrorAction SilentlyContinue

    Remove-Item $OutFile, $ErrFile -Force -ErrorAction SilentlyContinue

    return @{
        ExitCode = $process.ExitCode
        Output   = $output
        Error    = $errorOutput
    }
}

try {
    # 1. Install the product key
    $installResult = Invoke-Slmgr "/ipk $ESUKey"

    if ($installResult.ExitCode -ne 0) {
        Write-Host "Failed to install key."
        Write-Host "Exit Code: $($installResult.ExitCode)"
        Write-Host "Output: $($installResult.Output)"
        Write-Host "Error: $($installResult.Error)"
        exit 1
    }

    # 2. Allow key registration
    Start-Sleep -Seconds 5

    # 3. Trigger activation
    Write-Host "Triggering activation..."
    $activateResult = Invoke-Slmgr "/ato"

    # 4. Verify activation
    if ($activateResult.Output -match "successfully" -and
        $activateResult.ExitCode -eq 0) {

        Write-Host "ESU Activated Successfully." -ForegroundColor Green
        exit 0
    }
    else {
        Write-Host "Activation failed." -ForegroundColor Red
        Write-Host "Exit Code: $($activateResult.ExitCode)"
        Write-Host "Output: $($activateResult.Output)"
        Write-Host "Error: $($activateResult.Error)"
        exit 1
    }
}
catch {
    Write-Error "A critical exception occurred: $_"
    exit 1
}
