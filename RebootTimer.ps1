
<#
.SYNOPSIS
    Displays a countdown timer with an option to close the timer early.

.DESCRIPTION
    Displays a Windows Forms countdown window showing the remaining
    time before the countdown expires.

    The window stays on top of other applications and cannot be resized.
    The countdown updates every second without blocking the interface.

    Provides a button to close the window before the countdown expires.

    The current version only provides the countdown interface.
    It does not initiate or schedule a computer restart.

.NOTES
    Requires Windows PowerShell with Windows Forms support.
    Designed as an interactive desktop utility.
#>

# Load Windows Forms
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Variables
$secondsLeft = 30

# Form setup
$form = New-Object System.Windows.Forms.Form
$form.Text = 'Countdown Timer'
$form.Size = New-Object System.Drawing.Size(300, 150)
$form.StartPosition = 'CenterScreen'
$form.Topmost = $true
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.MinimizeBox = $false

# Countdown label
$lbl = New-Object System.Windows.Forms.Label
$lbl.AutoSize = $false
$lbl.TextAlign = 'MiddleCenter'
$lbl.Font = New-Object System.Drawing.Font(
    'Segoe UI',
    14,
    [System.Drawing.FontStyle]::Bold
)
$lbl.Dock = 'Top'
$lbl.Height = 50
$lbl.Text = "Reboot timer: $secondsLeft"
$form.Controls.Add($lbl)

# Close button
$btnOk = New-Object System.Windows.Forms.Button
$btnOk.Text = 'Close'
$btnOk.Width = 100
$btnOk.Height = 30

$form.Add_Shown({
    $centerX = [int](($form.ClientSize.Width - $btnOk.Width) / 2)
    $centerY = $lbl.Bottom + 10

    $btnOk.Location = New-Object System.Drawing.Point(
        $centerX,
        $centerY
    )
})

$form.Controls.Add($btnOk)

# Windows Forms timer
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000

# Update countdown every second
$timer.Add_Tick({
    $script:secondsLeft--

    $lbl.Text = "Reboot timer: $script:secondsLeft"

    Write-Host "Seconds remaining: $script:secondsLeft"

    if ($script:secondsLeft -le 0) {
        $timer.Stop()
        $form.Close()
    }
})

# Close button action
$btnOk.Add_Click({
    $timer.Stop()
    $form.Close()
})

# Start countdown when form appears
$form.Add_Shown({
    $timer.Start()
})

# Stop timer if window is closed
$form.Add_FormClosed({
    $timer.Stop()
    $timer.Dispose()
})

# Display window
[void]$form.ShowDialog()

# Cleanup
$form.Dispose()
