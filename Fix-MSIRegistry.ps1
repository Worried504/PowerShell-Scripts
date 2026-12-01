<#
.SYNOPSIS
    Repairs corrupted Windows Installer registry permissions associated
    with SCCM deployment error 1603.

.DESCRIPTION
    Uses the .NET Registry classes to take ownership of specified
    Windows Installer component registry keys, grant Administrators
    Full Control, and delete the affected keys.

    Intended to resolve specific MSI installation failures caused
    by corrupted registry permissions.

.WARNING
    DANGER: This script modifies ownership and permissions and
    permanently deletes Windows Installer registry keys.

    Incorrect use can damage Windows Installer registration and
    cause application installation, repair, or removal operations
    to fail.

    Only run against the specifically identified corrupt component
    keys. Do not modify the supplied key list without understanding
    the consequences.

    Back up the affected registry keys before execution.
    Test on a non-production system before deploying through SCCM.

.NOTES
    Author:         Sean Richards
    Date created:   04-02-2025
    Requires:       Administrative privileges
    Last Updated:  04/02/2026
#>

$corruptKeys = @(   'B876302A4C89D534D851C603B04B8483', 'DD4801A5AB38A694F93FEF43B3DDFA28',					
					'ACBA8C382FF672B45A2028196280460E', '9580FEC1881A97F4D8DCA937EE1CFA63',					
					'EC2F8E8EA2876EB40B87AA85661BB26F', '3DD2D7EB8EE0BED439A4F0E11C6C1502',					
					'C4859625DDD1D1045852E84CA65C8FB4', '53F6EB9797E152A409819258B388404F',					
					'98C8D195D41510149B69C3E26AD06F1F', '7AF388D3061FB2A46ABD37138B8E660C',					
					'2FCDDF9182C7B264086EC432C69DEB38'
					)

foreach ($keys in $corruptKeys) {
    $path = "SOFTWARE\Microsoft\Windows\CurrentVersion\Installer\UserData\S-1-5-18\Components\$keys"
    $key = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($path, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree, [System.Security.AccessControl.RegistryRights]::TakeOwnership)
    $acl = $key.GetAccessControl()
    $acl.SetOwner([System.Security.Principal.NTAccount]"Administrators")
    $key.SetAccessControl($acl)
    $key = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($path, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree, [System.Security.AccessControl.RegistryRights]::FullControl)
    $acl = $key.GetAccessControl()
    $rule = New-Object System.Security.AccessControl.RegistryAccessRule("Administrators","FullControl","Allow")
    $acl.SetAccessRule($rule)
    $key.SetAccessControl($acl)
    [Microsoft.Win32.Registry]::LocalMachine.DeleteSubKeyTree($path)
}
