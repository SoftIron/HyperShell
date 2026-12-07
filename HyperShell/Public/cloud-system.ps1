# Define aliases
Set-Alias -Name Get-CloudConfig -value Get-CloudSystemConfig
Set-Alias -Name Get-CloudVersion -value Get-CloudSystemVersion

function Get-CloudSystemConfig {
    <#
    .SYNOPSIS
        Retrieves the config from the Cloud Server.
    
    .DESCRIPTION
        Retrieves a the full cloud config. Automatically handles token refresh.
        
    .EXAMPLE
		# Retrieve the full configuration
        Get-CloudSystemConfig
        
    #>
        
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/system/config"
    
    $response = Invoke-CloudApiRequest -Uri $uri -Method Get
    
    $config = $response.config
   
    return $config
}

function Get-CloudSystemVersion {
    <#
    .SYNOPSIS
        Retrieves the version from the Cloud Server.
    
    .DESCRIPTION
        Retrieves the current cloud version. Automatically handles token refresh.
        
    .EXAMPLE
		# Return the current version 
        Get-CloudSystemversion
        
    #>
        
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/system/version"
    $response = (Invoke-CloudApiRequest -Uri $uri -Method Get).version
    $coreversion = ($response)#.version 
    return $response
	
	#$uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/system/version/"
    #$response = Invoke-CloudApiRequest -Uri $uri -Method Get
	#$product = ($response).product_name
	#$version = ($response).product_release
    #
	#write-host $coreversion  
    #write-host " " 
    #write-host "Product:		| Release:"
	#write-host "$product		| $version"
	
}

function Get-SoftIronVersion {
    <#
    .SYNOPSIS
        Retrieves the version from the Cloud Server.
    
    .DESCRIPTION
        Retrieves the current cloud version. Automatically handles token refresh.
        
    .EXAMPLE
		# Get the product and release version
        Get-SoftIronVersion
	
    .EXAMPLE
		# ???
        Get-SoftIronVersion -Adventure
        
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [switch]$Logo,
        
        [Parameter(Mandatory = $false)]
        [switch]$Adventure
    )
	
    #$uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/system/version"
    #$response = (Invoke-CloudApiRequest -Uri $uri -Method Get).version
    #$coreversion = ($response)#.version 
    #return $response
	
	$uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/system/version/"
    $response = Invoke-CloudApiRequest -Uri $uri -Method Get
	$product = ($response).product_name
	$version = ($response).product_release
    if ($logo) {
		#write-host $coreversion  
		#cls
		write-host " " 
		get-softironlogo
		write-host "Product:		| Release:"
		write-host "$product		| $version"
	}
	elseif ($Adventure){
		cls
		get-softironlogo
		Start-SoftIronAdventure
	}
	else {
		write-host "Product:		| Release:"
		write-host "$product		| $version"
	}
	
}

function Get-CloudLicense {
    <#
    .SYNOPSIS
        Retrieves the license from the Cloud Server.
    
    .DESCRIPTION
        Retrieves the current cloud license. Automatically handles token refresh.
        
    .EXAMPLE
		# Get the license key
        Get-CloudLicense
    #>
	
	$uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/license"
	$producturi = "$($script:CloudConnection.BaseUri)/manifold-api/v2/metal"
    $response = Invoke-CloudApiRequest -Uri $uri -Method Get
    $productresponse = Invoke-CloudApiRequest -Uri $producturi -Method Get
	$product = ($productresponse).product_name
	
    $license = $response.value
    if ($product -eq "HyperCloud") {
		write-host " "
		write-host "This is HyperCloud. License not required." -ForegroundColor Cyan
		write-host " "
	}
	else {
		return $license
	}
	
	if ($licensereq -eq $true) {
		return $license
	}
}

function Test-CloudLicense {
    <#
    .SYNOPSIS
        Validates a SoftIron Cloud license file.

    .DESCRIPTION
        Validates the structure and contents of a SoftIron Cloud license.

        Performs the following checks:
        - License file exists and is not empty
        - Valid BEGIN/END LICENSE markers
        - Valid Base64-encoded payload
        - Valid gzip-compressed content
        - Cluster ID exists in license content
        - Embedded X.509 certificate exists and can be parsed
        - Certificate is within its validity period

        Returns a PowerShell object containing validation results.

        Compatible with Windows PowerShell 5.1 and PowerShell 7+.

        Note: This does not cryptographically verify the SoftIron
        license signature or confirm cluster entitlement.

    .PARAMETER Path
        Path to the license file.

        Defaults to $env:CLUSTER_LICENSE_FILE or
        ./cluster_license_file if not specified.

    .EXAMPLE
        Test-CloudLicense

    .EXAMPLE
        Test-CloudLicense -Path "C:\licenses\cloud.lic"

    .EXAMPLE
        (Test-CloudLicense -Path "C:\licenses\cloud.lic").IsValid

    .EXAMPLE
        Test-CloudLicense -Path ".\cloud.lic" | Format-List *
    #>

    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false, Position = 0)]
        [string]$Path
    )

    # Resolve default path
    if ([string]::IsNullOrWhiteSpace($Path)) {
        $Path = $env:CLUSTER_LICENSE_FILE
    }

    if ([string]::IsNullOrWhiteSpace($Path)) {
        $Path = './cluster_license_file'
    }

    # Initialize validation result
    $result = [PSCustomObject]@{
        IsValid    = $false
        Path       = $Path
        ClusterID  = $null
        Email      = $null
        Expiration = $null
        Error      = $null
    }

    try {

        # 1. Verify file exists

        if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
            throw "License file does not exist."
        }

        $resolvedPath = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).ProviderPath
        $result.Path = $resolvedPath

        $raw = [System.IO.File]::ReadAllText($resolvedPath)

        if ([string]::IsNullOrWhiteSpace($raw)) {
            throw "License file is empty."
        }

        # 2. Validate BEGIN / END LICENSE markers

        $pattern = '(?s)^\s*-{3,}\s*BEGIN LICENSE\s*-{3,}\s*(.*?)\s*-{3,}\s*END LICENSE\s*-{3,}\s*$'

        $match = [regex]::Match($raw, $pattern)

        if (-not $match.Success) {
            throw "Invalid license format. BEGIN/END LICENSE markers are missing or malformed."
        }

        # 3. Extract and decode Base64 payload

        $payload = $match.Groups[1].Value
        $payload = $payload -replace '\s', ''

        if ([string]::IsNullOrWhiteSpace($payload)) {
            throw "License contains an empty Base64 payload."
        }

        try {
            [byte[]]$decodedBytes = [Convert]::FromBase64String($payload)
        }
        catch {
            throw "License contains invalid Base64 data."
        }

        # 4. Decompress gzip payload

        $stream = $null
        $gzip = $null
        $reader = $null

        try {
            $stream = New-Object System.IO.MemoryStream(,$decodedBytes)

            $gzip = New-Object System.IO.Compression.GZipStream(
                $stream,
                [System.IO.Compression.CompressionMode]::Decompress
            )

            $reader = New-Object System.IO.StreamReader($gzip)

            $licenseContent = $reader.ReadToEnd()
        }
        catch {
            throw "License payload could not be decompressed: $($_.Exception.Message)"
        }
        finally {
            if ($null -ne $reader) {
                $reader.Dispose()
            }
            elseif ($null -ne $gzip) {
                $gzip.Dispose()
            }

            if ($null -ne $stream) {
                $stream.Dispose()
            }
        }

        if ([string]::IsNullOrWhiteSpace($licenseContent)) {
            throw "Decompressed license content is empty."
        }

        # 5. Extract Cluster ID

        $clusterMatch = [regex]::Match(
            $licenseContent,
            'set\s+::customerInfo\(cluster_id\)\s+(\S+)'
        )

        if (-not $clusterMatch.Success) {
            throw "Cluster ID not found in license."
        }

        $result.ClusterID = $clusterMatch.Groups[1].Value

        # 6. Extract X.509 certificate

        $certMatch = [regex]::Match(
            $licenseContent,
            '-----BEGIN CERTIFICATE-----\s*([A-Za-z0-9+/=\s]+)\s*-----END CERTIFICATE-----',
            [System.Text.RegularExpressions.RegexOptions]::Singleline
        )

        if (-not $certMatch.Success) {
            throw "No X.509 certificate found in license."
        }

        # Clean certificate Base64 separately.
        # This avoids PowerShell 5.1 argument parsing issues.

        $certBase64 = $certMatch.Groups[1].Value
        $certBase64 = $certBase64 -replace '\s', ''

        $cert = $null

        try {
            # Decode certificate
            [byte[]]$certBytes = [Convert]::FromBase64String($certBase64)

            # Create X509Certificate2 object
            $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2 -ArgumentList @(,$certBytes)

            # 7. Extract certificate information

            $result.Email = $cert.GetNameInfo(
                [System.Security.Cryptography.X509Certificates.X509NameType]::EmailName,
                $false
            )

            $result.Expiration = $cert.NotAfter

            # 8. Validate certificate dates

            $now = Get-Date

            if ($cert.NotAfter -lt $now) {
                throw "License certificate expired on $($cert.NotAfter)."
            }

            if ($cert.NotBefore -gt $now) {
                throw "License certificate is not yet valid. Valid from $($cert.NotBefore)."
            }
        }
        catch {
            throw "Certificate validation failed: $($_.Exception.Message)"
        }
        finally {
            if ($null -ne $cert) {
                $cert.Dispose()
            }
        }

        # 9. Validation successful

        $result.IsValid = $true
    }
    catch {
        $result.IsValid = $false
        $result.Error = $_.Exception.Message
    }

    return $result
}

function Set-CloudLicense {
    <#
    .SYNOPSIS
        Uploads a SoftIron Cloud license.

    .DESCRIPTION
        Validates and uploads a SoftIron Cloud license using
        the Manifold API.

        Validation is performed by Test-CloudLicense.
        Cluster name mismatches generate warnings only.

        Supports bypassing local validation for API testing.
        Automatically handles token refresh.

    .PARAMETER Path
        Path to the license file.

    .PARAMETER SkipValidation
        Bypasses local license validation.
        Intended for nonproduction API testing.

    .PARAMETER SkipClusterCheck
        Skips the cluster name comparison.

    .PARAMETER Force
        Bypasses the custom confirmation prompt.

    .EXAMPLE
        Set-CloudLicense -Path "C:\licenses\cloud.lic"

    .EXAMPLE
        Set-CloudLicense -Path ".\cloud.lic" -WhatIf

    .EXAMPLE
        Set-CloudLicense -Path ".\cloud.lic" -Force

    .EXAMPLE
        Set-CloudLicense -Path ".\bad.lic" -SkipValidation
    #>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$Path,

        [switch]$SkipClusterCheck,

        [switch]$SkipValidation,

        [switch]$Force
    )

    try {
        # Verify file exists
        if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
            throw "License file does not exist: $Path"
        }

        $resolvedPath = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).ProviderPath

        # Validate license unless explicitly bypassed
        if ($SkipValidation) {
            Write-Warning "License validation bypassed. Intended for testing only."

            $validation = [PSCustomObject]@{
                IsValid    = $false
                ClusterID  = "Unvalidated"
                Email      = "Unvalidated"
                Expiration = "Unvalidated"
                Error      = $null
            }
        }
        else {
            $validation = Test-CloudLicense -Path $resolvedPath

            if ($null -eq $validation -or -not $validation.IsValid) {
                $reason = if ($null -ne $validation) {
                    $validation.Error
                }
                else {
                    "Validation returned no result."
                }

                throw "License validation failed: $reason"
            }

            Write-Host "License validation successful." -ForegroundColor Green
        }

        # Non-blocking cluster name check
        if (-not $SkipClusterCheck -and -not $SkipValidation) {
            try {
                $clusterName = Get-CloudClusterName

                if ([string]::IsNullOrWhiteSpace($clusterName)) {
                    Write-Warning "Unable to determine connected cluster name."
                }
                elseif ($validation.ClusterID -ne $clusterName) {
                    Write-Warning "License cluster ID '$($validation.ClusterID)' differs from connected cluster name '$clusterName'."
                }
            }
            catch {
                Write-Warning "Cluster name check failed: $($_.Exception.Message)"
            }
        }

        # Display license information
        Write-Host ""
        Write-Host "License Information:" -ForegroundColor Cyan
        Write-Host "Cluster ID  : $($validation.ClusterID)"
        Write-Host "Email       : $($validation.Email)"
        Write-Host "Expiration  : $($validation.Expiration)"
        Write-Host ""

        # Prepare API request
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/license"

        $rawLicense = [System.IO.File]::ReadAllText($resolvedPath)

        if ([string]::IsNullOrWhiteSpace($rawLicense)) {
            if (-not $SkipValidation) {
                throw "License file is empty."
            }

            Write-Warning "Submitting empty license content for API testing."
        }

        $body = @{
            value = $rawLicense
        }

        # Use centralized update helper
        Invoke-CloudResourceUpdate `
            -CallerPSCmdlet $PSCmdlet `
            -ResourceType "Cloud License on $($script:CloudConnection.BaseUri)" `
            -Uri $uri `
            -Method Put `
            -Body $body `
            -Action "Update Cloud license" `
            -SuccessMessage "Cloud license update request completed." `
            -Force:$Force
    }
    catch {
        Write-Error "Failed to update Cloud license: $($_.Exception.Message)"
    }
}

function Get-CloudSSHBanner {
    <#
    .SYNOPSIS
        Retrieves the SSH banner from the Cloud Server.
    
    .DESCRIPTION
        Retrieves the current cloud SSH banner. Automatically handles token refresh.
        
    .EXAMPLE
		# Get the currently configured SSH banner
        Get-CloudSSHBanner
    #>
	
	$uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/ssh-banner"
    $response = Invoke-CloudApiRequest -Uri $uri -Method Get
	$sshbanner = ($response).value

	write-host $sshbanner
}

function New-CloudSSHBanner {
    <#
    .SYNOPSIS
        Sets the SSH banner on the Cloud Server.

    .DESCRIPTION
        Configures the SSH banner displayed when connecting to
        the Cloud Server.

        Accepts either a string or a text file containing the
        desired banner. Multiline text is supported.

        Uses centralized update handling and automatically
        handles token refresh.

    .PARAMETER Banner
        SSH banner text to configure. Supports multiline text.

    .PARAMETER Path
        Path to a text file containing the SSH banner.
        The entire file is read, preserving line breaks.

    .PARAMETER Force
        Bypasses the custom confirmation prompt.

    .EXAMPLE
        New-CloudSSHBanner -Banner "Authorized access only."

    .EXAMPLE
        New-CloudSSHBanner -Path "C:\banners\ssh-banner.txt"

    .EXAMPLE
        New-CloudSSHBanner -Path ".\banner.txt" -Force

    .EXAMPLE
        $banner = @"
************************************************************
* WARNING: Authorized access only.                         *
* All activity may be monitored and recorded.              *
************************************************************
"@

        New-CloudSSHBanner -Banner $banner
    #>

    [CmdletBinding(
        SupportsShouldProcess = $true,
        ConfirmImpact = 'Medium',
        DefaultParameterSetName = 'Banner'
    )]
    param(
        [Parameter(
            Mandatory = $true,
            ParameterSetName = 'Banner'
        )]
        [ValidateNotNullOrEmpty()]
        [string]$Banner,

        [Parameter(
            Mandatory = $true,
            ParameterSetName = 'File'
        )]
        [ValidateNotNullOrEmpty()]
        [string]$Path,

        [switch]$Force
    )

    try {
        # Read banner from file if Path was specified
        if ($PSCmdlet.ParameterSetName -eq 'File') {
            if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
                throw "SSH banner file does not exist: $Path"
            }

            $resolvedPath = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).ProviderPath

            $Banner = [System.IO.File]::ReadAllText($resolvedPath)

            Write-Verbose "Loaded SSH banner from '$resolvedPath'."
        }

        # Validate banner content
        if ([string]::IsNullOrWhiteSpace($Banner)) {
            throw "SSH banner cannot be empty or contain only whitespace."
        }

        # Prepare API request
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/ssh-banner"

        $body = @{
            value = $Banner
        }

        # Use centralized update helper
        Invoke-CloudResourceUpdate `
            -CallerPSCmdlet $PSCmdlet `
            -ResourceType "Cloud SSH Banner" `
            -Uri $uri `
            -Method Put `
            -Body $body `
            -Action "Update SSH banner" `
            -SuccessMessage "SSH banner update request completed." `
            -Force:$Force
    }
    catch {
        Write-Error "Failed to update SSH banner: $($_.Exception.Message)"
    }
}

function Remove-CloudSSHBanner {
    <#
    .SYNOPSIS
        Removes the SSH banner from the Cloud Server.

    .DESCRIPTION
        Clears the currently configured SSH banner by setting
        its value to an empty string.

        Uses Invoke-CloudResourceRemoval for confirmation
        and API execution.

        Automatically handles token refresh.

    .PARAMETER Force
        Bypasses the custom confirmation prompt.

    .EXAMPLE
        Remove-CloudSSHBanner

    .EXAMPLE
        Remove-CloudSSHBanner -Force

    .EXAMPLE
        Remove-CloudSSHBanner -WhatIf
    #>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    param(
        [switch]$Force
    )

    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/ssh-banner"

    $body = @{
        value = ""
    }

    Invoke-CloudResourceRemoval `
        -CallerPSCmdlet $PSCmdlet `
        -ResourceType "Cloud SSH Banner" `
        -Uri $uri `
        -Method Put `
        -Body $body `
        -SuccessMessage "SSH banner removal request completed." `
        -Force:$Force
}

function Get-CloudFact {
    <#
    .SYNOPSIS
        Retrieves facts from the Cloud Server.

    .DESCRIPTION
        Retrieves all fact definitions or the value of a specific fact.
        Automatically handles token refresh.

    .PARAMETER ID
        Optional. The unique identifier of the fact to retrieve.
        If omitted, all facts are returned.

    .EXAMPLE
        Get-CloudFact

    .EXAMPLE
        Get-CloudFact -ID "testFact1"

    .EXAMPLE
        Get-CloudFact | Format-Table -AutoSize
    #>

    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$ID
    )

    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/fact"

    if ($ID) {
        $uri += "/$([uri]::EscapeDataString($ID))"

        $response = Invoke-CloudApiRequest -Uri $uri -Method Get

        # Specific fact endpoint returns the fact's value
        [PSCustomObject]@{
            ID    = $ID
            Value = if ($response -is [System.Collections.IDictionary]) {
                $response['value']
            }
            elseif ($null -ne $response.PSObject.Properties['value']) {
                $response.value
            }
            else {
                $response
            }
        }
    }
    else {
        $response = Invoke-CloudApiRequest -Uri $uri -Method Get

        foreach ($fact in @($response)) {
            [PSCustomObject]@{
                ID         = $fact.id
                Name       = $fact.name
                Validation = $fact.validation
                Multiline  = $fact.multiline
                ReadOnly   = $fact.readonly
                Required   = $fact.required
                Secure     = $fact.secure
                Value      = $fact.value
            }
        }
    }
}

function Set-CloudFact {
    <#
    .SYNOPSIS
        Sets the value of a fact on the Cloud Server.

    .DESCRIPTION
        Updates the value of an existing cloud fact using its ID.
        Automatically handles token refresh.

    .PARAMETER ID
        The unique identifier of the fact to update.

    .PARAMETER Value
        The new value to assign to the fact.
        Supports multiline text.

    .EXAMPLE
        # Set a fact value
        Set-CloudFact -ID "testFact1" -Value "testValue1"

    .EXAMPLE
        # Set a multiline fact value
        $value = @"
Line 1
Line 2
Line 3
"@

        Set-CloudFact -ID "testFact1" -Value $value

    .EXAMPLE
        # Clear a fact value
        Set-CloudFact -ID "testFact1" -Value ""
    #>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ID,

        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$Value
    )

    $encodedID = [uri]::EscapeDataString($ID)

    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/fact/$encodedID"

    if (-not $PSCmdlet.ShouldProcess("Cloud fact '$ID'", 'Set value')) { return }

    try {
        $body = @{
            value = $Value
        }

        $response = Invoke-CloudApiRequest `
            -Uri $uri `
            -Method Put `
            -Body $body

        Write-Host "Fact '$ID' successfully updated." -ForegroundColor Green

        return $response
    }
    catch {
        Write-Error "Failed to update fact '$ID': $($_.Exception.Message)"
    }
}

function Get-CloudClusterName {
    <#
    .SYNOPSIS
        Retrieves the cluster name from the Cloud Server.

    .DESCRIPTION
        Retrieves the currently configured cluster name.
        Automatically handles token refresh.

    .EXAMPLE
        Get-CloudClusterName
    #>

    [CmdletBinding()]
    param()

    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/cluster-name"

    $response = Invoke-CloudApiRequest -Uri $uri -Method Get

    return $response.value
}

function Set-CloudClusterName {
    <#
    .SYNOPSIS
        Sets the cluster name on the Cloud Server.

    .DESCRIPTION
        Updates the configured cluster name.
        Automatically handles token refresh.

    .PARAMETER Name
        The new cluster name.

    .EXAMPLE
        Set-CloudClusterName -Name "Production-Cluster"
    #>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Name
    )

    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/cluster-name"

    if (-not $PSCmdlet.ShouldProcess('Cloud cluster name', "Set to '$Name'")) { return }

    try {
        $body = @{
            value = $Name
        }

        $response = Invoke-CloudApiRequest `
            -Uri $uri `
            -Method Put `
            -Body $body

        Write-Host "Cluster name successfully updated to '$Name'." -ForegroundColor Green

        return $response
    }
    catch {
        Write-Error "Failed to update cluster name: $($_.Exception.Message)"
    }
}

function Get-CloudComputeVLAN {
    <#
    .SYNOPSIS
        Retrieves the compute VLAN from the Cloud Server.

    .DESCRIPTION
        Retrieves the configured compute VLAN.
        Returns "Undefined" when no VLAN is configured.
        Automatically handles token refresh.

    .EXAMPLE
        Get-CloudComputeVLAN

    .EXAMPLE
        Get-CloudComputeVLAN | Format-List
    #>

    [CmdletBinding()]
    param()

    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/compute-vlan"

    try {
        $response = Invoke-CloudApiRequest -Uri $uri -Method Get -ErrorAction Stop

        # Extract the VLAN value
        $vlan = $response.value

        if ([string]::IsNullOrWhiteSpace([string]$vlan)) {
            return "Undefined"
        }

        return [string]$vlan
    }
    catch {
        Write-Error "Failed to retrieve compute VLAN: $($_.Exception.Message)"
    }
}

function Set-CloudComputeVLAN {
    <#
    .SYNOPSIS
        Sets the compute VLAN on the Cloud Server.

    .DESCRIPTION
        Updates the configured compute VLAN.
        Automatically handles token refresh.

    .PARAMETER VLAN
        Compute VLAN ID (1-4094) or "untagged".

    .PARAMETER Force
        Bypasses the custom confirmation prompt.

    .EXAMPLE
        Set-CloudComputeVLAN -VLAN 15

    .EXAMPLE
        Set-CloudComputeVLAN -VLAN "untagged"

    .EXAMPLE
        Set-CloudComputeVLAN -VLAN 15 -Force

    .EXAMPLE
        Set-CloudComputeVLAN -VLAN 15 -WhatIf
    #>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({
            if ($_ -eq "untagged") { return $true }

            $parsed = 0
            if ([int]::TryParse($_, [ref]$parsed)) {
                return ($parsed -ge 1 -and $parsed -le 4094)
            }

            return $false
        })]
        [string]$VLAN,

        [switch]$Force
    )

    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/compute-vlan"

    $body = @{
        value = [string]$VLAN
    }

    Invoke-CloudResourceUpdate `
        -CallerPSCmdlet $PSCmdlet `
        -ResourceType "Compute VLAN" `
        -Uri $uri `
        -Method Put `
        -Body $body `
        -Action "Set compute VLAN to '$VLAN'" `
        -SuccessMessage "Compute VLAN update request completed." `
        -Force:$Force
}

function Get-CloudDashboardNetwork {
    <#
    .SYNOPSIS
        Retrieves the dashboard network from the Cloud Server.

    .DESCRIPTION
        Retrieves the currently configured dashboard network.
        Automatically handles token refresh.

    .EXAMPLE
        Get-CloudDashboardNetwork
    #>

    [CmdletBinding()]
    param()

    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/dashboard-network"

    $response = Invoke-CloudApiRequest -Uri $uri -Method Get

    return $response #.value
}

function Set-CloudDashboardNetwork {
    <#
    .SYNOPSIS
        Updates the dashboard network configuration.

    .DESCRIPTION
        Updates individual dashboard network settings while
        preserving values that were not explicitly provided.

        Retrieves the current configuration, applies the requested
        changes, and sends the complete configuration using PUT.

        Automatically handles token refresh.

    .PARAMETER Address
        Dashboard IPv4 address.

    .PARAMETER Netmask
        Dashboard subnet mask.

    .PARAMETER Gateway
        Dashboard default gateway.

    .PARAMETER DNS
        DNS servers. Accepts one or more addresses.

    .PARAMETER Syslog
        Syslog servers. Accepts one or more addresses.

    .PARAMETER NTP
        NTP servers. Accepts one or more addresses.

    .EXAMPLE
        Set-CloudDashboardNetwork -Address "172.23.254.30"

    .EXAMPLE
        Set-CloudDashboardNetwork -Gateway "172.23.255.254"

    .EXAMPLE
        Set-CloudDashboardNetwork -DNS "172.23.255.200","172.23.255.201"

    .EXAMPLE
        Set-CloudDashboardNetwork -NTP "172.23.255.200","172.23.255.201"

    .EXAMPLE
        Set-CloudDashboardNetwork -Address "172.23.254.30" -Netmask "255.255.254.0"

    .EXAMPLE
        Set-CloudDashboardNetwork -Syslog ""

    .EXAMPLE
        Set-CloudDashboardNetwork -Address "172.23.254.30" -WhatIf
    #>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param(
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$Address,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$Netmask,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$Gateway,

        [Parameter()]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]]$DNS,

        [Parameter()]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]]$Syslog,

        [Parameter()]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]]$NTP
    )

    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/dashboard-network"

    try {
        # Require at least one network parameter
        $fields = @(
            'Address', 'Netmask', 'Gateway',
            'DNS', 'Syslog', 'NTP'
        )

        $changedFields = @(
            $fields | Where-Object {
                $PSBoundParameters.ContainsKey($_)
            }
        )

        if ($changedFields.Count -eq 0) {
            throw "At least one network parameter must be specified."
        }

        # Retrieve current configuration directly from the API
        $current = Invoke-CloudApiRequest `
            -Uri $uri `
            -Method Get `
            -ErrorAction Stop

        if ($null -eq $current) {
            throw "Unable to retrieve current dashboard network configuration."
        }

        # Verify expected fields exist before modifying anything
        foreach ($field in @(
            'address', 'netmask', 'gateway',
            'dns', 'syslog', 'ntp'
        )) {
            if ($current -is [System.Collections.IDictionary]) {
                $exists = $current.Contains($field)
            }
            else {
                $exists = $null -ne $current.PSObject.Properties[$field]
            }

            if (-not $exists) {
                throw "API response is missing required property '$field'."
            }
        }

        # Preserve existing settings
        $body = @{
            address = $current.address
            netmask = $current.netmask
            gateway = $current.gateway
            dns     = $current.dns
            syslog  = $current.syslog
            ntp     = $current.ntp
        }

        # Apply only explicitly supplied parameters
        if ($PSBoundParameters.ContainsKey('Address')) {
            $body.address = $Address
        }

        if ($PSBoundParameters.ContainsKey('Netmask')) {
            $body.netmask = $Netmask
        }

        if ($PSBoundParameters.ContainsKey('Gateway')) {
            $body.gateway = $Gateway
        }

        if ($PSBoundParameters.ContainsKey('DNS')) {
            $body.dns = $DNS -join ' '
        }

        if ($PSBoundParameters.ContainsKey('Syslog')) {
            $body.syslog = $Syslog -join ' '
        }

        if ($PSBoundParameters.ContainsKey('NTP')) {
            $body.ntp = $NTP -join ' '
        }

        # Display proposed changes in verbose output
        foreach ($field in $changedFields) {
            $key = $field.ToLowerInvariant()

            Write-Verbose "$field : $($current.$key) -> $($body[$key])"
        }

        Write-Verbose "Request body: $($body | ConvertTo-Json -Depth 10 -Compress)"

        # Submit complete updated configuration
        $description = "Update dashboard network settings: $($changedFields -join ', ')"

		Invoke-CloudResourceUpdate `
			-CallerPSCmdlet $PSCmdlet `
			-ResourceType "Dashboard Network" `
			-Uri $uri `
			-Method Put `
			-Body $body `
			-Action "Update dashboard network settings: $($changedFields -join ', ')" `
			-SuccessMessage "Dashboard network update request completed." `
			-Force:$Force
    }
    catch {
        Write-Error "Failed to update dashboard network: $($_.Exception.Message)"
    }
}

function Get-CloudDashboardVLAN {
    <#
    .SYNOPSIS
        Retrieves the dashboard VLAN from the Cloud Server.

    .DESCRIPTION
        Retrieves the currently configured dashboard VLAN.
        Automatically handles token refresh.

    .EXAMPLE
        Get-CloudDashboardVLAN
    #>

    [CmdletBinding()]
    param()

    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/dashboard-vlan"

    $response = Invoke-CloudApiRequest -Uri $uri -Method Get

    return $response.vlan
}

function Set-CloudDashboardVLAN {
    <#
    .SYNOPSIS
        Sets the dashboard VLAN on the Cloud Server.

    .DESCRIPTION
        Updates the configured dashboard VLAN.
        Supports VLAN IDs 1-4094 and "untagged".
        Automatically handles token refresh.

    .PARAMETER VLAN
        Dashboard VLAN ID or "untagged".

    .PARAMETER Force
        Bypasses the custom confirmation prompt.

    .EXAMPLE
        Set-CloudDashboardVLAN -VLAN 10

    .EXAMPLE
        Set-CloudDashboardVLAN -VLAN "untagged"

    .EXAMPLE
        Set-CloudDashboardVLAN -VLAN 10 -Force

    .EXAMPLE
        Set-CloudDashboardVLAN -VLAN 10 -WhatIf
    #>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({
            if ($_ -eq "untagged") { return $true }

            $parsed = 0
            if ([int]::TryParse($_, [ref]$parsed)) {
                return ($parsed -ge 1 -and $parsed -le 4094)
            }

            return $false
        })]
        [string]$VLAN,

        [switch]$Force
    )

    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/dashboard-vlan"

    $body = @{
        vlan = [string]$VLAN
    }

    Invoke-CloudResourceUpdate `
        -CallerPSCmdlet $PSCmdlet `
        -ResourceType "Dashboard VLAN" `
        -Uri $uri `
        -Method Put `
        -Body $body `
        -Action "Set dashboard VLAN to '$VLAN'" `
        -SuccessMessage "Dashboard VLAN update request completed." `
        -Force:$Force
}

function Get-CloudStorageVLAN {
    <#
    .SYNOPSIS
        Retrieves the storage VLAN from the Cloud Server.

    .DESCRIPTION
        Retrieves the configured storage VLAN.
        Returns "Undefined" when no VLAN is configured.
        Automatically handles token refresh.

    .EXAMPLE
        Get-CloudStorageVLAN
    #>

    [CmdletBinding()]
    param()

    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/storage-vlan"

    try {
        $response = Invoke-CloudApiRequest -Uri $uri -Method Get -ErrorAction Stop

        # Support either response property
        $vlan = $response.value

        if ($null -eq $vlan) {
            $vlan = $response.vlan
        }

        if ([string]::IsNullOrWhiteSpace([string]$vlan)) {
            return "Undefined"
        }

        return [string]$vlan
    }
    catch {
        Write-Error "Failed to retrieve storage VLAN: $($_.Exception.Message)"
    }
}

function Set-CloudStorageVLAN {
    <#
    .SYNOPSIS
        Sets the storage VLAN on the Cloud Server.

    .DESCRIPTION
        Updates the configured storage VLAN.
        Automatically handles token refresh.

    .PARAMETER VLAN
        Storage VLAN ID (1-4094) or "untagged".

    .PARAMETER Force
        Bypasses the custom confirmation prompt.

    .EXAMPLE
        Set-CloudStorageVLAN -VLAN 10

    .EXAMPLE
        Set-CloudStorageVLAN -VLAN "untagged"

    .EXAMPLE
        Set-CloudStorageVLAN -VLAN 10 -Force

    .EXAMPLE
        Set-CloudStorageVLAN -VLAN 10 -WhatIf
    #>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({
            if ($_ -eq "untagged") { return $true }

            $parsed = 0
            if ([int]::TryParse($_, [ref]$parsed)) {
                return ($parsed -ge 1 -and $parsed -le 4094)
            }

            return $false
        })]
        [string]$VLAN,

        [switch]$Force
    )

    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/storage-vlan"

    $body = @{
        value = [string]$VLAN
    }

    Invoke-CloudResourceUpdate `
        -CallerPSCmdlet $PSCmdlet `
        -ResourceType "Storage VLAN" `
        -Uri $uri `
        -Method Put `
        -Body $body `
        -Action "Set storage VLAN to '$VLAN'" `
        -SuccessMessage "Storage VLAN update request completed." `
        -Force:$Force
}

function Get-CloudTopology {
    <#
    .SYNOPSIS
        Retrieves the Cloud Server topology.

    .DESCRIPTION
        Retrieves cluster topology information from the Cloud Server.
        Automatically handles token refresh.

    .EXAMPLE
        Get-CloudTopology

    .EXAMPLE
        Get-CloudTopology | Format-List *

    .EXAMPLE
        Get-CloudTopology | ConvertTo-Json -Depth 20
    #>

    [CmdletBinding()]
    param()

    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/management/topology"

    $response = Invoke-CloudApiRequest -Uri $uri -Method Get

    return $response
}

function Get-CloudManagementConfig {
    <#
    .SYNOPSIS
        Retrieves Cloud Server management configuration.

    .DESCRIPTION
        Retrieves cluster name, compute VLAN, storage VLAN,
        dashboard VLAN, dashboard network, and license information.

        Automatically handles token refresh.

    .EXAMPLE
        Get-CloudManagementConfig

    .EXAMPLE
        Get-CloudManagementConfig | Format-List *
    #>

    [CmdletBinding()]
    param()

    $clusterName = Get-CloudClusterName

    # Suppress informational messages while retrieving VLANs
    $computeVLAN = Get-CloudComputeVLAN 6>$null
    $storageVLAN = Get-CloudStorageVLAN 6>$null
    $dashboardVLAN = Get-CloudDashboardVLAN

    $dashboardNetwork = Get-CloudDashboardNetwork

    # Normalize VLAN values
    if ($computeVLAN -is [string] -and
        $computeVLAN -eq "Compute VLAN not defined") {
        $computeVLAN = $null
    }

    if ($storageVLAN -is [string] -and
        $storageVLAN -eq "Storage VLAN not defined") {
        $storageVLAN = $null
    }

    # Extract value from returned objects if necessary
    if ($null -ne $computeVLAN -and $computeVLAN -isnot [string]) {
        $computeVLAN = $computeVLAN.value
    }

    if ($null -ne $storageVLAN -and $storageVLAN -isnot [string]) {
        if ($null -ne $storageVLAN.vlan) {
            $storageVLAN = $storageVLAN.vlan
        }
        else {
            $storageVLAN = $storageVLAN.value
        }
    }

    if ($null -ne $dashboardVLAN -and $dashboardVLAN -isnot [string]) {
        $dashboardVLAN = $dashboardVLAN.vlan
    }

    # Set fallback values
    if ([string]::IsNullOrWhiteSpace([string]$computeVLAN)) {
        $computeVLAN = "Undefined"
    }

    if ([string]::IsNullOrWhiteSpace([string]$storageVLAN)) {
        $storageVLAN = "Undefined"
    }

    if ([string]::IsNullOrWhiteSpace([string]$dashboardVLAN)) {
        $dashboardVLAN = "Undefined"
    }

    # License Check
    $producturi = "$($script:CloudConnection.BaseUri)/manifold-api/v2/metal"
    $productresponse = Invoke-CloudApiRequest -Uri $producturi -Method Get
    $product = $productresponse.product_name

    if ($product -eq "HyperCloud") {
        $clusterlicense = "HyperCloud license not required."
    }
    else {
        $metallicense = Get-MetalLicense
        $clusterlicense = $metallicense.expires
    }

    [PSCustomObject]@{
        ClusterName       = $clusterName
        ComputeVLAN       = $computeVLAN
        StorageVLAN       = $storageVLAN
        DashboardVLAN     = $dashboardVLAN
        DashboardAddress  = $dashboardNetwork.Address
        DashboardNetmask  = $dashboardNetwork.Netmask
        DashboardGateway  = $dashboardNetwork.Gateway
        DashboardDNS      = $dashboardNetwork.DNS
        DashboardSyslog   = $dashboardNetwork.Syslog
        DashboardNTP      = $dashboardNetwork.NTP
        LicenseExpiration = $clusterlicense
    }
}
