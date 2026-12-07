# Define aliases
Set-Alias -Name Add-CloudGroupAdmin -value New-CloudGroupAdmin

function Get-CloudGroup {
    <#
    .SYNOPSIS
        Gets groups from the Cloud Server.
    
    .DESCRIPTION
        Retrieves a list of groups. Automatically handles token refresh.
    
    .PARAMETER Name
        Optional. Filter by group name.
    
    .PARAMETER ID
        Optional. Filter by group ID
    
    .EXAMPLE
        # Get all groups
        Get-CloudGroup
        
    .EXAMPLE
        # Get a group by ID
        Get-CloudGroup -ID 5
		
    .EXAMPLE
        # Get groups that match a specific name string
        Get-CloudGroup -Name "admins"

    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$Name,
        
        [Parameter(Mandatory = $false)]
        [Nullable[int]]$ID
    )
    
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/group"
	
    if ($PSBoundParameters.ContainsKey('ID')) {
        $response = Invoke-CloudApiRequest -Uri $uri -Method Get
        
        $group = $response.groups | Where-Object {($_.id -eq $ID) -and ($null -ne $_.id)}
        return $group
    }
    else {
        $response = Invoke-CloudApiRequest -Uri $uri -Method Get
        $groups = $response.groups
        
        if ($Name) {
            $groups = $groups | Where-Object { $_.name -like "*$Name*" }
        }
        
        return $groups
    }
}

function Get-CloudGroupQuota {
    <#
    .SYNOPSIS
        Gets the default group quota or quota for a specific group.

    .DESCRIPTION
        Retrieves group quota information from the Cloud Server.

        If ID is not specified, retrieves the default group quota
        using GET /v2/cloud/group/quota.

        If ID is specified, calls Get-CloudGroup and extracts
        the quota-related properties.

        Use -Detailed to display quota limits and usage in
        human-readable tables.

        Without -Detailed, returns the original quota objects
        for scripting and automation.

        Automatically handles token refresh.

    .PARAMETER ID
        Optional. ID of the group to retrieve quota information for.
        Also accepts GroupID as an alias.
        If omitted, returns the default group quota.

    .PARAMETER Detailed
        Displays quota information in formatted tables, including
        resource limits, usage, and default quotas.

    .EXAMPLE
        Get-CloudGroupQuota

    .EXAMPLE
        Get-CloudGroupQuota -ID 102

    .EXAMPLE
        Get-CloudGroupQuota -ID 102 -Detailed

    .EXAMPLE
        Get-CloudGroupQuota -GroupID 102 -Detailed

    .EXAMPLE
        Get-CloudGroupQuota -Detailed

    .EXAMPLE
        (Get-CloudGroupQuota -ID 102).instance_quota.instances
    #>

    [CmdletBinding()]
    param(
        [Parameter(
            Mandatory = $false,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true
        )]
        [Alias('GroupID')]
        [ValidateRange(0, [int]::MaxValue)]
        [int]$ID,

        [Parameter(Mandatory = $false)]
        [switch]$Detailed
    )

    process {
        # Retrieve quota information
        if ($PSBoundParameters.ContainsKey('ID')) {

            Write-Verbose "Retrieving quota information for Group ID $ID"

            $group = Get-CloudGroup -ID $ID

            if ($null -eq $group) {
                throw "Group ID $ID was not found."
            }

            $quota = [PSCustomObject]@{
                datastore_quota      = $group.datastore_quota
                network_quota        = $group.network_quota
                instance_quota       = $group.instance_quota
                image_quota          = $group.image_quota
                default_group_quotas = $group.default_group_quotas
            }

            $displayName = "Group $ID"
        }
        else {

            $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/group/quota"

            Write-Verbose "Retrieving default group quota from: $uri"

            $response = Invoke-CloudApiRequest -Uri $uri -Method Get

            $quota = $response.quota

            $displayName = "Default Group"
        }

        # Return structured data unless -Detailed is requested
        if (-not $Detailed) {
            return $quota
        }

        # Define resources displayed in instance quota tables
        $resources = @(
            'cpu'
            'memory'
            'running_cpu'
            'running_memory'
            'running_instances'
            'system_disk_size'
            'instances'
        )

        # Helper: convert instance quota into formatted rows
        function ConvertTo-InstanceQuotaRows {
            param(
                [Parameter(Mandatory = $true)]
                $InstanceQuota
            )

            foreach ($resource in $resources) {

                $limit = $null
                $used = $null

                if ($InstanceQuota -is [System.Collections.IDictionary]) {
                    $limit = $InstanceQuota[$resource]
                    $used  = $InstanceQuota["${resource}_used"]
                }
                else {
                    $limitProperty = $InstanceQuota.PSObject.Properties[$resource]
                    $usedProperty  = $InstanceQuota.PSObject.Properties["${resource}_used"]

                    if ($null -ne $limitProperty) {
                        $limit = $limitProperty.Value
                    }

                    if ($null -ne $usedProperty) {
                        $used = $usedProperty.Value
                    }
                }

                if ($null -ne $limit -or $null -ne $used) {
                    [PSCustomObject]@{
                        Resource = $resource
                        Limit    = $limit
                        Used     = $used
                    }
                }
            }
        }

        # Helper: check for empty quota data
        function Test-EmptyQuota {
            param($Data)

            if ($null -eq $Data) {
                return $true
            }

            if ($Data -is [System.Collections.IDictionary]) {
                return ($Data.Count -eq 0)
            }

            if ($Data -is [array]) {
                return ($Data.Count -eq 0)
            }

            return $false
        }

        # Header
        Write-Host ""
        Write-Host "============================================" -ForegroundColor Cyan
        Write-Host " $displayName - Quota Information" -ForegroundColor Cyan
        Write-Host "============================================" -ForegroundColor Cyan

        # Instance quota
        Write-Host "`nInstance Quota" -ForegroundColor Yellow
        Write-Host "--------------" -ForegroundColor DarkGray

        if (-not (Test-EmptyQuota $quota.instance_quota)) {

            $instanceData = @(
                ConvertTo-InstanceQuotaRows -InstanceQuota $quota.instance_quota
            )

            if ($instanceData.Count -gt 0) {
                $instanceData | Format-Table -AutoSize | Out-Host
            }
            else {
                Write-Host "  No instance quota entries." -ForegroundColor DarkGray
            }
        }
        else {
            Write-Host "  No instance quota information available." -ForegroundColor DarkGray
        }

        # Other quota categories
        $categories = @(
            @{ Name = 'Datastore Quota'; Property = 'datastore_quota' }
            @{ Name = 'Network Quota';   Property = 'network_quota' }
            @{ Name = 'Image Quota';     Property = 'image_quota' }
        )

        foreach ($category in $categories) {

            Write-Host "`n$($category.Name)" -ForegroundColor Yellow
            Write-Host "--------------" -ForegroundColor DarkGray

            $data = $quota.($category.Property)

            if (Test-EmptyQuota $data) {
                Write-Host "  No quota entries." -ForegroundColor DarkGray
            }
            else {
                $data | Format-List * | Out-Host
            }
        }

        # Default group quotas
        if (-not (Test-EmptyQuota $quota.default_group_quotas)) {

            Write-Host "`nDefault Group Quotas" -ForegroundColor Yellow
            Write-Host "--------------------" -ForegroundColor DarkGray

            $defaults = $quota.default_group_quotas

            # Default instance quota
            Write-Host "`nDefault Instance Quota" -ForegroundColor Cyan

            if (-not (Test-EmptyQuota $defaults.instance_quota)) {

                $defaultData = @(
                    ConvertTo-InstanceQuotaRows -InstanceQuota $defaults.instance_quota
                )

                if ($defaultData.Count -gt 0) {
                    $defaultData | Format-Table -AutoSize | Out-Host
                }
                else {
                    Write-Host "  No default instance quota entries." -ForegroundColor DarkGray
                }
            }
            else {
                Write-Host "  No default instance quota information." -ForegroundColor DarkGray
            }

            # Default datastore, network, and image quotas
            foreach ($category in $categories) {

                $data = $defaults.($category.Property)

                Write-Host "`nDefault $($category.Name)" -ForegroundColor Cyan

                if (Test-EmptyQuota $data) {
                    Write-Host "  No quota entries." -ForegroundColor DarkGray
                }
                else {
                    $data | Format-List * | Out-Host
                }
            }
        }

        Write-Host ""
    }
}

function New-CloudGroup {
    <#
    .SYNOPSIS
        Creates a group on the Cloud Server.
		
    .DESCRIPTION
        Creates a new cloud group. Automatically handles token refresh.
    
    .PARAMETER Name	
        Required. Name of the group to be created
		
    .EXAMPLE
        # Create a new group
        New-CloudGroup -Name "Accounting"
		
    #>

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='Medium')]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name
        
    )
    
    process {
        # Build the group object
        $body = @{
            name = $Name
        }
        
        
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/group"
        
        if ($PSCmdlet.ShouldProcess("Group '$Name'", "Create new group")) {
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method Post -Body $body
                
                Write-Verbose "Successfully created group '$Name' with ID: $($response.id)"
                # Return the newly created group
                Get-CloudGroup -ID $response.group
            }
            catch {
                Write-Error "Failed to create group '$Name': $_"
                throw
            }
        }
    }
}

function Remove-CloudGroup {
    <#
    .SYNOPSIS
        Removes a group from the Cloud Server.
    
    .DESCRIPTION
        Removes a group. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. Group ID.
    
    .EXAMPLE
        # Remove group with confirmation prompt (default behavior):
        Remove-CloudGroup -ID 3

    .EXAMPLE
        # Remove group without confirmation prompt:
        Remove-CloudGroup -ID 3 -Confirm:$false
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [int]$ID
    )
    
    process {
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/group/${ID}"
        
        Invoke-CloudResourceRemoval `
            -CallerPSCmdlet $PSCmdlet `
            -ResourceType "Group" `
            -ID $ID `
            -Uri $uri `
            -GetResourceScript { Get-CloudGroup -ID $ID }
    }
}

function Update-CloudGroupQuota {
    <#
    .SYNOPSIS
        Updates default or individual group quotas.

    .DESCRIPTION
        Updates HyperCloud group quotas using OpenNebula-compatible
        quota template syntax.

        Without ID:
            PATCH /v2/cloud/group/quota

        With ID:
            POST /v2/cloud/group/{ID}/quota

        Automatically handles token refresh.

    .PARAMETER ID
        Optional group ID. Also accepts GroupID.

    .PARAMETER InstanceQuota
        Hashtable of VM quota limits.
        Supports instances, running_instances, cpu,
        memory, running_cpu, running_memory,
        system_disk_size.

    .PARAMETER DatastoreQuota
        Hashtable defining datastore quota attributes.
        Requires an ID and one or more quota limits.

    .PARAMETER NetworkQuota
        Hashtable defining network quota attributes.
        Requires an ID and a leases limit.

    .EXAMPLE
        Update-CloudGroupQuota -InstanceQuota @{
            instances = 30
            running_instances = 15
        }

    .EXAMPLE
        Update-CloudGroupQuota -ID 102 -InstanceQuota @{
            instances = 30
            running_instances = 15
        }

    .EXAMPLE
        Update-CloudGroupQuota -ID 102 -InstanceQuota @{
            cpu = 100
            memory = 204800
            running_cpu = 50
            running_memory = 102400
        }

    .EXAMPLE
        Update-CloudGroupQuota -ID 102 -NetworkQuota @{
            id = 2
            leases = 10
        }
    #>

    [CmdletBinding(
        SupportsShouldProcess = $true,
        ConfirmImpact = 'High'
    )]
    param(
        [Parameter(Mandatory = $false)]
        [Alias('GroupID')]
        [ValidateRange(0, [int]::MaxValue)]
        [int]$ID,

        [Parameter(Mandatory = $false)]
        [hashtable]$InstanceQuota,

        [Parameter(Mandatory = $false)]
        [hashtable]$DatastoreQuota,

        [Parameter(Mandatory = $false)]
        [hashtable]$NetworkQuota
    )

    # Map HyperShell property names to OpenNebula names
    $instanceMap = @{
        'instances'         = 'VMS'
        'running_instances' = 'RUNNING_VMS'
        'cpu'               = 'CPU'
        'memory'            = 'MEMORY'
        'running_cpu'       = 'RUNNING_CPU'
        'running_memory'    = 'RUNNING_MEMORY'
        'system_disk_size'  = 'SYSTEM_DISK_SIZE'
    }

    $datastoreMap = @{
        'id'     = 'ID'
        'size'   = 'SIZE'
        'images' = 'IMAGES'
    }

    $networkMap = @{
        'id'     = 'ID'
        'leases' = 'LEASES'
    }

    # Helper to build OpenNebula quota vectors
    function ConvertTo-QuotaVector {
        param(
            [string]$Name,
            [hashtable]$Values,
            [hashtable]$Mapping
        )

        $parts = @()

        foreach ($key in @($Values.Keys | Sort-Object)) {

            $normalizedKey = [string]$key
            $normalizedKey = $normalizedKey.ToLowerInvariant()

            if (-not $Mapping.ContainsKey($normalizedKey)) {
                throw "Unsupported $Name quota attribute: $key"
            }

            $attribute = $Mapping[$normalizedKey]
            $value = $Values[$key]

            if ($null -eq $value -or
                $value -is [bool] -or
                [string]$value -notmatch '^-?\d+(\.\d+)?$') {
                throw "Invalid numeric quota value for ${key}: $value"
            }

            $parts += "$attribute = `"$value`""
        }

        if ($parts.Count -eq 0) {
            return $null
        }

        return "$Name = [`n    $($parts -join ",`n    ")`n]"
    }

    $templateParts = @()

    # VM quota
    if ($null -ne $InstanceQuota -and $InstanceQuota.Count -gt 0) {

        $templateParts += ConvertTo-QuotaVector `
            -Name 'VM' `
            -Values $InstanceQuota `
            -Mapping $instanceMap
    }

    # Datastore quota
    if ($null -ne $DatastoreQuota -and $DatastoreQuota.Count -gt 0) {

        if (-not $DatastoreQuota.ContainsKey('id')) {
            throw "DatastoreQuota requires an 'id' attribute."
        }

        $templateParts += ConvertTo-QuotaVector `
            -Name 'DATASTORE' `
            -Values $DatastoreQuota `
            -Mapping $datastoreMap
    }

    # Network quota
    if ($null -ne $NetworkQuota -and $NetworkQuota.Count -gt 0) {

        if (-not $NetworkQuota.ContainsKey('id')) {
            throw "NetworkQuota requires an 'id' attribute."
        }

        $templateParts += ConvertTo-QuotaVector `
            -Name 'NETWORK' `
            -Values $NetworkQuota `
            -Mapping $networkMap
    }

    if ($templateParts.Count -eq 0) {
        throw "At least one quota type must be specified."
    }

    $templateString = $templateParts -join "`n`n"

    $body = @{
        template = $templateString
    }

    # Determine endpoint and HTTP method
    if ($PSBoundParameters.ContainsKey('ID')) {

        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/group/${ID}/quota"
        $method = 'Post'
        $target = "Group ID $ID"
    }
    else {

        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/group/quota"
        $method = 'Patch'
        $target = 'Default group quota'
    }

    Write-Verbose "Method: $method"
    Write-Verbose "URI: $uri"
    Write-Verbose "Quota template:`n$templateString"
    Write-Verbose "JSON body: $($body | ConvertTo-Json -Compress)"

    if ($PSCmdlet.ShouldProcess($target, 'Update quota limits')) {

        try {
            $response = Invoke-CloudApiRequest `
                -Uri $uri `
                -Method $method `
                -Body $body

            Write-Verbose "Quota update request completed."

            return $response
        }
        catch {
            throw "Failed to update quotas for ${target}: $($_.Exception.Message)"
        }
    }
}

function New-CloudGroupAdmin {
    <#
    .SYNOPSIS
        Defines an admin in a group on the Cloud Server.
		
    .DESCRIPTION
         Defines an admin in a group. Automatically handles token refresh.
    
    .PARAMETER ID	
        Required. ID of the group to be created
		
    .PARAMETER User
        Required. ID of the user to make group admin
		
    .EXAMPLE
        # Define a user a group admin
        New-CloudGroupAdmin -ID 102 -User 12
		
    #>

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='Medium')]
    param(
        [Parameter(Mandatory = $true)]
        [int]$ID,

        [Parameter(Mandatory = $true)]
        [int]$User
    )
    
    process {
        # Build the group object
        $body = @{
            user = $User
        }
        
        
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/group/${ID}/admin"
        
        if ($PSCmdlet.ShouldProcess("Group '$ID'", "Add group admin")) {
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method PATCH -Body $body
                
                Write-Verbose "Successfully promoted user '$User' to admin of group '$ID'"
                # Return the newly created group
                # Get-CloudGroup -ID $ID 
                }
            catch {
                Write-Error "Failed to create group admin: $_"
                throw
            }
        }
    }
}

function Update-CloudGroup {
    <#
    .SYNOPSIS
        Updates a group on the Cloud Server.
    
    .DESCRIPTION
        Updates a group's template. You can choose to merge with the existing template
        or replace it entirely. Automatically handles token refresh.
        
    .PARAMETER ID
        Required. ID of the group to update.
        
    .PARAMETER Template
        Required. Template content for the group in OpenNebula format.
        
    .PARAMETER Merge
        Optional. If true, merges with existing template. If false or not specified,
        replaces the template entirely.
        
    .EXAMPLE
        # Update a group with a JSON variable, overwriting the current configuration
        $template = @"
    FIREEDGE = [ 
      DEFAULT_VIEW = admin, 
      GROUP_ADMIN_DEFAULT_VIEW = admin 
    ]
    OPENNEBULA = [ 
      DEFAULT_IMAGE_PERSISTENT = YES 
    ]
    "@
        Update-CloudGroup -ID 102 -Template $template
        
    .EXAMPLE
        # Update a group, merging the new configuration with the existing values
        $template = "CUSTOM_ATTRIBUTE = value"
        Update-CloudGroup -ID 102 -Template $template -Merge
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='Medium')]
    param(
        [Parameter(Mandatory = $true)]
        [int]$ID,
        
        [Parameter(Mandatory = $true)]
        [string]$Template,
        
        [Parameter(Mandatory = $false)]
        [switch]$Merge
    )
    
    process {
        # Build the request body
        $body = @{
            template = $Template
        }
        
        if ($Merge) {
            $body['merge'] = $true
        }
        
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/group/${ID}"
        
        if ($PSCmdlet.ShouldProcess("Group ID '$ID'", "Update group")) {
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method Patch -Body $body
                
                Write-Verbose "Successfully updated group ID: $ID"
                # Return the updated group
                return $response.group
            }
            catch {
                Write-Error "Failed to update group '$ID': $_"
                throw
            }
        }
    }
}

function Remove-CloudGroupAdmin {
    <#
    .SYNOPSIS
        Removes a group admin from the Cloud Server.
    
    .DESCRIPTION
        Removes a group admin. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. Group ID.
		
    .PARAMETER User
		Required. User ID
    
	.EXAMPLE
		# Remove group admin with confirmation prompt (default behavior):
        Remove-CloudGroupAdmin -ID 3 -User 12
		Confirm
		Are you sure you want to perform this action?
		Performing the operation "Remove Group Admin" on target "Group ID 3 (MyGroup)".
		[Y] Yes  [A] Yes to All  [N] No  [L] No to All  [S] Suspend  [?] Help (default is "Y"): Y

	.EXAMPLE
		# Remove group admin without confirmation prompt:
	    Remove-CloudGroupAdmin -ID 3 -User 12 -Confirm:$false
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [int]$ID,
		
		[Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [int]$User
    )
    
    process {
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/group/${ID}/admin/${User}"
        
        Invoke-CloudResourceRemoval `
            -CallerPSCmdlet $PSCmdlet `
            -ResourceType "Group Admin" `
            -ID $ID `
            -Uri $uri `
            -GetResourceScript { Get-CloudGroup -ID $ID }
    }
}
