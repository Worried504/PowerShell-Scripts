# PowerShell Scripts

A collection of PowerShell and Windows administration utilities for endpoint management, Configuration Manager (SCCM), software deployment, troubleshooting, and Windows maintenance.

**Repository:** [Worried504/PowerShell-Scripts](https://github.com/Worried504/PowerShell-Scripts)

The scripts are maintained independently and are not all intended for unattended deployment. Review the source, prerequisites, target operating system, and impact before running anything—especially scripts that delete data, modify registry permissions, remove certificates, or reset Windows servicing components.

## Getting started

Clone the repository:

```powershell
git clone https://github.com/Worried504/PowerShell-Scripts.git
cd PowerShell-Scripts
```

Update an existing local copy:

```powershell
git pull origin main
```

After making local changes, review and publish them:

```powershell
git status
git diff
git add .
git commit -m "Describe the changes"
git push origin main
```

## Script index

### Configuration Manager and deployment

| Script | Purpose |
|---|---|
| [SCCM-Winget-PM.ps1](SCCM-Winget-PM.ps1) | Installs, updates, uninstalls, or lists applications through WinGet. Supports package IDs, optional version selection, and deployment-oriented exit codes. Requires WinGet to be available in the execution context. |
| [sccm-ManageClient.ps1](sccm-ManageClient.ps1) | Performs local SCCM client install, uninstall, and repair operations, plus remote install/repair workflows. Requires environment-specific values and external support files; some local workflows can prompt interactively. |
| [sccm-PCBM.ps1](sccm-PCBM.ps1) | Cleans selected client, temporary, Group Policy, and Windows Update data, then triggers Configuration Manager policy and software-update evaluation actions to address “Patches Can't Be Measured” problems. |
| [sccm-Cleanup.ps1](sccm-Cleanup.ps1) | Performs broad removal of the SCCM client, including services, WMI namespaces, registry entries, cache, and files. Destructive; intended for full client cleanup, not routine repair. |
| [sccm-FolderCleanup.ps1](sccm-FolderCleanup.ps1) | Creates a weekly SYSTEM scheduled task and removes the contents of the ConfigMgr AdminConsoleSetup folder when it exceeds 5 GB. Recursive deletion is automatic. **Check the configured task script path** (`C:\scripts\cleanSCCMFolders.ps1`) before deploying. |
| [sccm-ResetCerts.ps1](sccm-ResetCerts.ps1) | Deletes certificates from the local machine SMS certificate store and restarts the SCCM client service. |
| [AppInstall/App-Deployment.ps1](AppInstall/App-Deployment.ps1) | Intended as a configuration-driven installer for up to three applications. **Not currently runnable:** the committed file contains copied GitLab page content after its help block rather than a clean PowerShell script. |
| [AppInstall/config.ini](AppInstall/config.ini) | Example application deployment configuration. |
| [AppInstall/config.md](AppInstall/config.md) | Notes describing the application deployment configuration fields. |
| [Remove-Application.ps1](Remove-Application.ps1) | Locates installed applications through 32-bit and 64-bit Uninstall registry entries and invokes their registered uninstall commands. Supports name matching, exclusions, process stopping, and additional arguments. |
| [ProcessManager.ps1](ProcessManager.ps1) | Starts, stops, or restarts processes by name; accepts multiple process names. |

### Windows servicing and troubleshooting

| Script | Purpose |
|---|---|
| [Check-PatchStatus.ps1](Check-PatchStatus.ps1) | Checks hotfix installation dates and system uptime for the local computer, a specified remote computer, or computers listed in `hostnames.txt`. |
| [Fix-Server2016PatchRev.ps1](Fix-Server2016PatchRev.ps1) | Applies a targeted Application event-log registry adjustment, runs SFC and DISM online image repair, and optionally reboots immediately. Originally aimed at a Windows Server 2016 patch-reversion issue. |
| [reset-WU.ps1](reset-WU.ps1) | Intended to stop Windows Update-related services, rename Catroot2, and restart services. **Needs repair before use:** its Catroot2 rename commands use CMD-style `%systemroot%` syntax that PowerShell does not expand. |
| [windows-UpdateFix.ps1](windows-UpdateFix.ps1) | Starts/enables or stops/disables the Windows Update and Windows Modules Installer services. Disabling these services can interfere with Windows servicing. |
| [Windows Update component recovery sequence](WindowsStoreCurruption/) | Three-stage, advanced recovery procedure for severely damaged Windows Update components. Originally developed for Windows 10; Windows 11 use has not been fully validated. This is a last-resort procedure, not routine maintenance. |

#### Advanced Windows Update recovery sequence

The `WindowsStoreCurruption` folder name is historical; these scripts address Windows Update servicing components, not Microsoft Store/AppX applications.

Run the three files in order, from an elevated Command Prompt:

1. [runMeFirst.ps1](WindowsStoreCurruption/runMeFirst.ps1) — stops update services, clears SoftwareDistribution contents, renames Catroot2, and restarts the services and SCCM agent.
2. [runMeSecond.ps1](WindowsStoreCurruption/runMeSecond.ps1) — clears queued BITS job data, re-registers Windows Update-related DLLs, resets Winsock, and resets BITS jobs.
3. [runMeLast.ps1](WindowsStoreCurruption/runMeLast.ps1) — renames update cache folders and resets the BITS and Windows Update service security descriptors before restarting services.

**Important:** These three files contain Windows batch commands despite their `.ps1` extensions. They are not PowerShell scripts. Run them with Command Prompt (for example, `cmd.exe /c runMeFirst.ps1`) or rename copies to `.bat` after reviewing them. The final stage overwrites service security descriptors. Back up first, understand the impact, and use only when less invasive repair methods have failed.

Reference: [Microsoft — Additional resources for Windows Update](https://learn.microsoft.com/en-us/troubleshoot/windows-client/installing-updates-features-roles/additional-resources-for-windows-update).

### Profiles, registry, and application maintenance

| Script | Purpose |
|---|---|
| [FSLogix-Cleanup.ps1](FSLogix-Cleanup.ps1) | Finds FSLogix VHDX profiles older than the configured inactivity threshold, displays results in Out-GridView, exports a CSV, and deletes the parent folder for each identified profile. **Destructive:** verify the share, threshold, and report before running. |
| [Fix-MSIRegistry.ps1](Fix-MSIRegistry.ps1) | Takes ownership of specified Windows Installer component registry keys, grants Administrators access, and deletes those keys to address a targeted MSI/SCCM error condition. High risk; back up the keys and test first. |
| [Set-ImageState.ps1](Set-ImageState.ps1) | Checks and corrects selected Windows Setup and SCCM provisioning registry values after imaging; writes a log to `C:\Temp\Image-State.log`. |
| [remove-MetroApps](remove-MetroApps) | Removes configured built-in AppX packages for all users. **Do not run in its current state:** the app list contains an empty array entry, which can produce an overly broad wildcard match. Correct and review the package list before use. The file is PowerShell but has no `.ps1` extension. |

### Licensing, security, and remote access

| Script | Purpose |
|---|---|
| [ESU-Activation.ps1](ESU-Activation.ps1) | Installs a supplied Windows Extended Security Updates product key, initiates activation, and checks the result. Protect product keys and avoid exposing them in command-line arguments or deployment logs. |
| [Check-ESUKey.ps1](Check-ESUKey.ps1) | Checks whether the supplied ESU key's final five characters appear in Windows licensing output and reports the available license status. |
| [check-CredGuard.ps1](check-CredGuard.ps1) | Checks whether Credential Guard is running and reports the `BlockNtlmv1SSO` registry setting. |
| [check-DeviceGuard.ps1](check-DeviceGuard.ps1) | Queries the Device Guard CIM class for running security services and reports the `BlockNtlmv1SSO` registry setting. |
| [enable-RDP.ps1](enable-RDP.ps1) | Enables or disables Remote Desktop through registry settings and Windows Defender Firewall rules; enabling also enforces Network Level Authentication. |

### Desktop and console utilities

| Script | Purpose |
|---|---|
| [RebootTimer.ps1](RebootTimer.ps1) | Displays an interactive Windows Forms countdown with a Close button. It does not reboot the computer. |
| [short-Cuts.ps1](short-Cuts.ps1) | Creates or removes a Public Desktop shortcut using target, arguments, icon, and name values configured in the script. |
| [animated-Star.ps1](animated-Star.ps1) | Displays a continuously animated console status indicator until interrupted, typically with Ctrl+C. |

## Operational notes

- **Administrative rights:** Many scripts modify system services, registry locations, certificates, Windows components, or protected directories and require elevation.
- **SCCM execution context:** Windows Forms, Out-GridView, and Read-Host require interaction and may not work when a script runs as SYSTEM. Test deployment behavior in the actual execution context.
- **Destructive scripts:** Review the targets and impact of FSLogix cleanup, application removal, registry repair, SCCM cleanup, certificate reset, AppX removal, and the advanced Windows Update recovery sequence before use.
- **Environment-specific configuration:** Update site codes, management points, paths, server names, package IDs, and external dependencies for your environment. Do not assume the repository defaults are production-ready.
- **Secrets:** Never commit passwords, product keys, tokens, private keys, or other credentials.
- **File extensions:** The Windows Update recovery files use batch syntax despite their `.ps1` names; `remove-MetroApps` is PowerShell despite having no extension. Use the appropriate interpreter.

## Maintaining the repository

When adding or changing a script:

1. Add or update accurate comment-based help (`.SYNOPSIS`, `.DESCRIPTION`, parameters, examples, and notes where useful).
2. Test in a suitable non-production environment.
3. Review the change with `git diff`.
4. Check for accidental secrets and environment-specific values.
5. Update this index when a script is added, removed, or materially changes.
