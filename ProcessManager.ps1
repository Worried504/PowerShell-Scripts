<#
.SYNOPSIS
    Starts, stops, or restarts Windows processes.

.DESCRIPTION
    Allows SCCM to manage one or more Windows processes using a
    single command. Supports starting, stopping, and restarting
    processes by name.

    Supports multiple process names supplied as an array or
    comma-separated list.

    Designed for non-interactive SCCM execution.

#>

param(
    [string[]]$Process,
    [ValidateSet("Start", "Stop", "Restart")]
    [string]$Action = "Stop"
)

# Split comma-separated process names
$Process = $Process -split ',' |
    ForEach-Object { $_.Trim() } |
    Where-Object { $_ }

foreach ($Name in $Process) {

    $Running = Get-Process -Name $Name -ErrorAction SilentlyContinue

    switch ($Action) {

        "Stop" {
            if ($Running) {
                $Running | Stop-Process -Force
            }
        }

        "Start" {
            if (!$Running) {
                Start-Process -FilePath $Name
            }
        }

        "Restart" {
            if ($Running) {
                $Running | Stop-Process -Force
                Start-Sleep -Seconds 2
            }

            Start-Process -FilePath $Name
        }
    }
}
