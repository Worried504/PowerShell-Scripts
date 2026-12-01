<#
.SYNOPSIS
    Validates and corrects registry settings on post-imaging SCCM clients.

.DESCRIPTION
    Checks specific Windows Setup and SCCM registry values to
    verify that a computer has reached the expected post-imaging
    configuration.

    Updates existing registry values when they do not match
    the required state.

    Registry settings checked:
        - Windows Setup generalize pass
        - Windows Setup specialize pass
        - Windows ImageState
        - SCCM ProvisioningMode

    Registry keys are not created if their parent paths do not exist.

.NOTES
    Author:         Sean Richards
    Date:           02-03-2026
    Requires:       Administrative privileges
    Last Updated:   02/03/2026

    Designed for SCCM deployment.
    Logs changes to C:\Temp\Image-State.log.
#>


<#
.SYNOPSIS
    Validates and corrects registry settings on post-imaging SCCM clients.

.DESCRIPTION
    Checks specific Windows Setup and SCCM registry values to
    verify that a computer has reached the expected post-imaging
    configuration.

    Updates existing registry values or creates missing values
    when their parent registry paths exist.

    Registry settings checked:
        - Windows Setup generalize pass
        - Windows Setup specialize pass
        - Windows ImageState
        - SCCM ProvisioningMode

    Registry keys are not created if their parent paths do not exist.

.NOTES
    Author:         Sean Richards
    Date:           02-03-2026
    Requires:       Administrative privileges
    Last Updated:   12/01/2026

    Designed for SCCM deployment.
    Logs changes to C:\Temp\Image-State.log.

    Exit Codes:
        0 = Success
        1 = One or more registry operations failed
#>

# Registry Configuration
$RegistrySettings = @(
    @{
        Path  = "HKLM:\SYSTEM\Setup\Status\UnattendPasses"
        Name  = "generalize"
        Value = 3
        Type  = "DWord"
    }
    @{
        Path  = "HKLM:\SYSTEM\Setup\Status\UnattendPasses"
        Name  = "specialize"
        Value = 0
        Type  = "DWord"
    }
    @{
        Path  = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Setup\State"
        Name  = "ImageState"
        Value = "IMAGE_STATE_COMPLETE"
        Type  = "String"
    }
    @{
        Path  = "HKLM:\SOFTWARE\Microsoft\CCM\CcmExec"
        Name  = "ProvisioningMode"
        Value = "false"
        Type  = "String"
    }
)

# Logging
function Write-Log {
    param (
        [string]$Message,
        [string]$FilePath = "C:\Temp\Image-State.log"
    )

    $logDirectory = Split-Path -Path $FilePath -Parent

    if (-not (Test-Path -LiteralPath $logDirectory)) {
        New-Item -Path $logDirectory -ItemType Directory -Force | Out-Null
    }

    $timestamp = Get-Date -Format "dd-MM-yyyy:HH:mm"
    Add-Content -Path $FilePath -Value "$timestamp - $Message"
}

# Registry Validation
$errors = 0

Write-Log "Starting Image-State registry validation."

foreach ($Item in $RegistrySettings) {
    try {
        # Check whether the parent registry path exists
        if (-not (Test-Path -LiteralPath $Item.Path)) {
            Write-Log "Skipped: Registry path not found: $($Item.Path)"
            continue
        }

        $registryKey = Get-Item -LiteralPath $Item.Path -ErrorAction Stop

        # Check whether the registry value exists
        $valueExists = $registryKey.GetValueNames() -contains $Item.Name

        if ($valueExists) {
            $currentValue = $registryKey.GetValue($Item.Name)
            $currentType = $registryKey.GetValueKind($Item.Name).ToString()

            # Check both value and registry data type
            if (
                $currentValue -eq $Item.Value -and
                $currentType -eq $Item.Type
            ) {
                Write-Log "No change: $($Item.Name) already matches expected state."
                continue
            }
        }

        # Create or update registry value with the correct data type
        New-ItemProperty `
            -LiteralPath $Item.Path `
            -Name $Item.Name `
            -Value $Item.Value `
            -PropertyType $Item.Type `
            -Force `
            -ErrorAction Stop | Out-Null

        Write-Log "Updated: $($Item.Path)\$($Item.Name) = $($Item.Value) [$($Item.Type)]"
    }
    catch {
        $errors++
        Write-Log "ERROR: Failed to process $($Item.Path)\$($Item.Name) - $_"
    }
}

Write-Log "Image-State registry validation complete. Errors: $errors"

if ($errors -gt 0) {
    exit 1
}

exit 0
