# HyperShell

PowerShell module for interacting with SoftIron's Manifold API.

## Requirements

PowerShell 5.1 or later.

## Install

Install from the [PowerShell Gallery](https://www.powershellgallery.com/packages/HyperShell):

```powershell
Install-Module -Name HyperShell -Scope CurrentUser
```

Or, with PSResourceGet:

```powershell
Install-PSResource -Name HyperShell
```

To update to the latest version, use the command that matches how you installed it:

```powershell
Update-Module -Name HyperShell
Update-PSResource -Name HyperShell
```

## Getting started

```powershell
Import-Module HyperShell

# Connect to your server
$cred = Get-Credential
Connect-CloudServer -Server "cloud.example.com" -Credential $cred

# Run commands
Get-CloudVM | Select-Object name, id, lcm_state

# Disconnect when you're finished
Disconnect-CloudServer
```

If your server uses a self-signed certificate, add `-IgnoreInvalidCertificate` to `Connect-CloudServer`. This turns off certificate validation, so use it only with servers you trust.

## Finding commands

```powershell
Get-Command -Module HyperShell
Get-Help Connect-CloudServer -Full
```

A full function reference with examples is in the [docs folder on GitHub](https://github.com/SoftIron/HyperShell/tree/main/docs).

## License

Released under the [MIT License](https://github.com/SoftIron/HyperShell/blob/main/LICENSE). Copyright (c) 2026 SoftIron.
