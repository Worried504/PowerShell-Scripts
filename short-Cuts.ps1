#<#
.SYNOPSIS
    Creates or removes a shortcut on the Public Desktop.

.DESCRIPTION
    Uses configurable target, arguments, shortcut name, and icon settings to
    create a Windows shortcut in the Public Desktop folder. Copies the
    configured icon to the Public Pictures folder. When Uninstall is true,
    removes the shortcut and copied icon instead.

.PARAMETER uninstall
    When true, removes the configured shortcut and icon. Defaults to false,
    which creates the shortcut.

.NOTES
    Requires the Windows Script Host WScript.Shell COM object.
    Configure the icon source path, target executable, arguments, shortcut
    name, and destination paths in the script before use.
#>

# Ability to remove the shortcut
param ($uninstall = $false)

# Required configuration
$ico = ""
$uri = ""
$name = "nameMe.lnk"

# Constant Variables
$icoPath = "C:\Users\Public\Pictures\"
$lnkPath = "C:\Users\Public\Desktop\"
$program = "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"

if ($uninstall -eq $false) {

    # Move ICO file
    Copy-Item $ico -Destination $icoPath

    # Create shortcut
    $WScriptObj = New-Object -ComObject ("WScript.Shell")
    $ShortcutPath = "$lnkPath$name"
    $shortcut = $WscriptObj.CreateShortcut($ShortcutPath)
    $shortcut.TargetPath = $program
    $shortcut.Arguments = $uri
    $ShortCut.IconLocation = "$icoPath$ico, 0"
    $shortcut.Save()
}
else {
    Remove-Item -Path $lnkPath$name -Force
    Remove-Item -Path $icoPath$ico -Force
}

# Don't forget to place your ico file in the folder
