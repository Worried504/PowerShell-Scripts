<#
.SYNOPSIS
    Identifies and removes inactive FSLogix user profiles.

.DESCRIPTION
    Scans the configured FSLogix profile share for VHDX files
    that have not been modified within the specified number
    of days.

    Reports stale profiles including username, filename,
    last modified date, age, and file size.

    Displays results using Out-GridView and exports the
    findings to a CSV file.

    Removes the entire parent profile directory for each
    identified stale profile.

.NOTES
    Requires access to the FSLogix profile share.
    Requires appropriate permissions to delete profile data.
    Inactivity is determined using the VHDX LastWriteTime.
#>

# --- Configuration ---
$ProfilePath = "\\Server\Share\FSLogixProfiles" # Path to your FSLogix storage
$DaysInactive = 90                             # Threshold for "old" profiles
$ExportPath = "$env:USERPROFILE\Desktop\OldFSLogixProfiles.csv"

# --- Script ---
Write-Host "Scanning $ProfilePath for profiles older than $DaysInactive days..." -ForegroundColor Cyan

# Get all VHDX files in the directory
$Profiles = Get-ChildItem -Path $ProfilePath -Filter "*.vhdx" -Recurse

$Results = foreach ($File in $Profiles) {
    $LastUsed = $File.LastWriteTime
    $AgeDays = (New-TimeSpan -Start $LastUsed -End (Get-Date)).Days
    
    if ($AgeDays -ge $DaysInactive) {
        [PSCustomObject]@{
            UserName     = $File.Directory.Name  # Assumes standard folder structure: %username%_%SID%
            FileName     = $File.Name
            LastWrite    = $LastUsed
            AgeInDays    = $AgeDays
            SizeGB       = [Math]::Round($File.Length / 1GB, 2)
            FullPath     = $File.FullName
        }
    }
}

# Output to console
if ($Results) {
    $Results | Sort-Object AgeInDays -Descending | Out-GridView -Title "Old FSLogix Profiles"
    
    # Optional: Save to CSV
    $Results | Export-Csv -Path $ExportPath -NoTypeInformation
    Write-Host "Scan complete. Found $($Results.Count) stale profiles." -ForegroundColor Green
    Write-Host "Results exported to: $ExportPath" -ForegroundColor Yellow

    foreach ($StaleProfile in $Results) {
    # Get the parent directory of the VHDX
    $ParentFolder = Split-Path -Path $StaleProfile.FullPath -Parent

        if (Test-Path $ParentFolder) {
            Write-Host "Removing entire profile folder for: $($StaleProfile.UserName)" -ForegroundColor Red
            
            try {
                # -Recurse ensures the folder and all hidden metadata files are deleted
                Remove-Item -Path $ParentFolder -Recurse -Force -ErrorAction Stop
                Write-Host "Successfully removed $ParentFolder" -ForegroundColor Green
            }
            catch {
                Write-Warning "Could not delete folder for $($StaleProfile.UserName). Files may be locked."
            }
        }
    }
}
else {
    Write-Host "No profiles found older than $DaysInactive days." -ForegroundColor Gray
}
