# PowerShell Scripts

A central collection of PowerShell and Windows administration scripts used for endpoint management, SCCM operations, troubleshooting, deployment, and general Windows maintenance.

**Repository:** [Worried504/PowerShell-Scripts](https://github.com/Worried504/PowerShell-Scripts)

This repository is the source of truth for the scripts. The README is the index; each linked file is the authoritative copy of that script.

> **Use with care:** These scripts are provided as administrative tools, not as a guarantee that every script is production-ready in every environment. Review the source, confirm the target system and prerequisites, and test before deploying broadly. Scripts that remove applications, profiles, registry keys, certificates, or SCCM components can have significant effects.

## Getting started

### Clone the repository

Run this once on the computer where you want a working copy:

```powershell
git clone https://github.com/Worried504/PowerShell-Scripts.git
cd PowerShell-Scripts
```

### Update your local copy

Run this whenever you want to download the latest changes from GitHub:

```powershell
git pull origin main
```

### Publish local changes

After editing or adding scripts locally:

```powershell
git status
git add .
git commit -m "Describe the changes"
git push origin main
```

Keep GitHub as the authoritative copy. Pull before starting work if you may have changed files from another computer.

## Script index

### SCCM and application deployment

| Script | Description |
|---|---|
| [SCCM Winget Package Manager](SCCM-Winget-Package-Manager.ps1) | Deploys, updates, lists, or uninstalls applications using Winget. Includes package ID and version options and logging for SCCM deployments. |
| [SCCM Client Manager](sccm-ManageClient.ps1) | Installs, uninstalls, repairs, or remotely manages the SCCM client. Supports local and remote operations. |
| [SCCM PCBM Cleanup](sccm-PCBM.ps1) | Resets selected Windows Update and SCCM components and triggers SCCM policy and software-update evaluation cycles to help address “Patches Can't Be Measured” issues. |
| [SCCM Client Cleanup](sccm-Cleanup.ps1) | Removes SCCM client services, WMI namespaces, registry entries, and client files. This is a full client-removal operation; review carefully before use. |
| [SCCM Folder Cleanup](sccm-FolderCleanup.ps1) | Creates a weekly scheduled task and checks the Configuration Manager console setup folder, removing its contents if the folder exceeds the configured size threshold. |
| [SCCM Certificate Reset](sccm-ResetCerts.ps1) | Removes certificates from the local SMS certificate store and restarts the SCCM client service. |
| [Application Installer](AppInstall/app-Install.ps1) | Configuration-driven installer prototype supporting up to three install commands and an optional user popup. **Review required:** the committed file currently contains copied web-page text before the PowerShell source, so it is not ready to run as-is. |
| [Application Installer Configuration](AppInstall/config.ini) | Example configuration consumed by the Application Installer. |
| [Application Installer Configuration Notes](AppInstall/config.md) | Describes the configuration fields used by the Application Installer. |
| [Application Removal Utility](Remove-Application.ps1) | Finds applications in the 32-bit and 64-bit Uninstall registry locations and runs their registered uninstall commands. Supports exclusions, process stopping, and optional uninstall arguments. |
| [Process Manager](ProcessManager.ps1) | Starts, stops, or restarts one or more Windows processes by name. |

### Windows maintenance and troubleshooting

| Script | Description |
|---|---|
| [2016 Patch Reversion Fix](2016PatchesReverts.ps1) | Adjusts the Application event log size, runs SFC and DISM health repair, and can optionally initiate an immediate reboot. |
| [Windows Patch and Uptime Check](Check-PatchStatus.ps1) | Checks installed hotfix dates and system uptime for local or remote computers. |
| [Windows Update Reset](reset-WU.ps1) | Stops Windows Update-related services, renames the Catroot2 folder, and restarts the services. |
| [Windows Update Service Control](windows-UpdateFix.ps1) | Starts and enables, or stops and disables, the Windows Update and Windows Modules Installer services. |
| [Windows Store / Update Repair Sequence](WindowsStoreCurruption/) | Contains a three-stage legacy Windows Update/Store repair sequence. The files in this folder contain **batch commands**, despite their `.ps1` extensions; do not run them as PowerShell scripts. Review and run using an appropriate command interpreter only after validating the commands. |
| [FSLogix Profile Cleanup](FSLogix-Cleanup.ps1) | Identifies inactive FSLogix VHDX profiles, exports a report, and removes the parent profile directories for profiles that meet the configured inactivity threshold. Destructive; verify the share and report before use. |
| [Windows Installer Registry Repair](Fix-MSIRegistry.ps1) | Takes ownership of specified Windows Installer component registry keys, changes permissions, and deletes the listed keys to address a targeted MSI/SCCM error condition. High risk; back up and test first. |
| [Post-Imaging SCCM Image State](Set-ImageState.ps1) | Checks and corrects selected Windows setup and SCCM provisioning registry values after imaging. |
| [Metro App Removal](remove-MetroApps) | Removes a configured list of built-in Windows app packages for all users. The file contains PowerShell but has no `.ps1` extension. |

### Licensing and security

| Script | Description |
|---|---|
| [ESU Activation](ESU-Activation.ps1) | Installs a supplied Windows Extended Security Updates product key, initiates activation, and checks the activation result. Protect product keys and avoid exposing them in command-line arguments or deployment logs. |
| [ESU Key Verification](Check-ESUKey.ps1) | Checks Windows licensing output to determine whether the supplied ESU key's final five characters match the installed key. |
| [Credential Guard and NTLM Check](check-CredGuard.ps1) | Checks Credential Guard runtime status and the NTLMv1 SSO blocking registry setting. |
| [Device Guard and NTLM Check](check-DeviceGuard.ps1) | Queries Windows Device Guard security-service status and the NTLMv1 SSO blocking registry setting. |
| [Remote Desktop Control](enable-RDP.ps1) | Enables or disables Remote Desktop through registry settings and Windows Defender Firewall rules. Enabling also configures Network Level Authentication. |

### Desktop and console utilities

| Script | Description |
|---|---|
| [Reboot Countdown Timer](RebootTimer.ps1) | Displays a Windows Forms countdown window with a button to close it early. The current version does not reboot the computer. Requires an interactive desktop session. |
| [Shortcut Creator](short-Cuts.ps1) | Creates or removes a public desktop shortcut using configurable target, arguments, and icon values. |
| [Animated Console Star](animated-Star.ps1) | Displays a continuously animated console message. Intended as a small console demonstration, not a deployment script. |

## Important notes

- **SCCM execution:** A script that displays Windows Forms, uses `Out-GridView`, or otherwise expects a logged-on desktop session is interactive and may not work when deployed under the SCCM client as SYSTEM.
- **Destructive operations:** Pay particular attention to profile cleanup, application removal, registry repair, SCCM client removal, certificate removal, and built-in app removal.
- **Legacy scripts:** Some older files use batch syntax, older PowerShell cmdlets, hard-coded paths, or environment-specific assumptions. Their presence in this repository does not mean they have been recently tested.
- **Credentials and secrets:** Do not commit passwords, product keys, API tokens, private keys, or other secrets. Use an approved secure mechanism for runtime secrets.
- **Documentation:** Keep each script's comment-based help and this README aligned with the actual code. When a script changes, update its README description if its behavior or requirements change.

## Repository maintenance

1. Make changes in your local clone.
2. Test the script in a suitable non-production environment.
3. Review the diff with `git diff`.
4. Check for accidental credentials or secrets before committing.
5. Commit and push the changes to GitHub.
6. Update this README when adding, removing, or materially changing a script.

