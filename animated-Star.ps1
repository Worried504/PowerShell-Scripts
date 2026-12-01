#<#
.SYNOPSIS
    Displays a continuously animated status indicator in the PowerShell console.

.DESCRIPTION
    Repeatedly cycles through a four-character spinner beside a configurable
    status message. The animation overwrites the same console position to
    create a simple processing indicator.

.NOTES
    Runs continuously until interrupted, typically with Ctrl+C.
    Requires an interactive console that supports RawUI cursor positioning.
    This is a standalone demonstration utility; it does not expose a function
    for direct dot-sourcing by other scripts.
#>

$message = "Installing!  "
$star = @("/", "|", "\", "-")
$messLength = $message.Length + 2
$startPos = $HOST.UI.RawUI.CursorPosition
#Write-Host $message
$i = 0

While ($true) {
	Write-Host -nonewline $message $star[$i] " "
	Start-Sleep -milliseconds 50
	$HOST.UI.RawUI.CursorPosition = $startPos
	$i++
	if ($i -eq 4) { $i = 0 }
}
