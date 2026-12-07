# Define aliases
Set-Alias -Name Get-CloudInstance -value Get-CloudVM
Set-Alias -Name Get-CloudInstanceMonitoring -value Get-CloudVMMonitoring
Set-Alias -Name Get-CloudInstanceGroup -value Get-CloudVMGroup
Set-Alias -Name Lock-CloudVM -value Lock-CloudInstance
Set-Alias -Name Unlock-CloudVM -value Unlock-CloudInstance
Set-Alias -Name Get-CloudInstanceNIC -value Get-CloudVMNIC
Set-Alias -Name New-CloudInstanceNIC -value New-CloudVMNIC
Set-Alias -Name Remove-CloudInstanceNIC -value Remove-CloudVMNIC
Set-Alias -Name Remove-CloudInstanceNICSecurityGroup -value Remove-CloudVMNICSecurityGroup
Set-Alias -Name Get-CloudInstanceDisk -value Get-CloudVMDisk
Set-Alias -Name New-CloudInstanceDisk -value New-CloudVMDisk
Set-Alias -Name Update-CloudInstanceDiskSize -value Update-CloudVMDiskSize
Set-Alias -Name New-CloudInstanceDiskImage -value New-CloudVMDiskImage
Set-Alias -Name Remove-CloudInstanceDisk -value Remove-CloudVMDisk
Set-Alias -Name New-CloudInstanceSnapshot -value New-CloudVMSnapshot
Set-Alias -Name Remove-CloudInstanceSnapshot -value Remove-CloudVMSnapshot
Set-Alias -Name Get-CloudInstanceSnapshot -value Get-CloudVMSnapshot
Set-Alias -Name Update-CloudVMOwner -value Update-CloudInstanceOwner
Set-Alias -Name Update-CloudVMPermissions -value Update-CloudInstancePermissions
Set-Alias -Name Update-CloudVMGroupOwner -value Update-CloudInstanceGroupOwner
Set-Alias -Name Update-CloudVMGroupPermissions -value Update-CloudInstanceGroupPermissions
Set-Alias -Name Lock-CloudVMGroup -value Lock-CloudInstanceGroup
Set-Alias -Name Unlock-CloudVMGroup -value Unlock-CloudInstanceGroup
Set-Alias -Name Resize-CloudInstance -value Resize-CloudVM
Set-Alias -Name Update-CloudInstanceDeployment -value Update-CloudVMDeployment
Set-Alias -Name Get-CloudVMShowback -value Get-CloudInstanceShowback
Set-Alias -Name New-CloudVMShowback -value New-CloudInstanceShowback
Set-Alias -Name Get-CloudInstanceDiskSnapshot -value Get-CloudVMDiskSnapshot
Set-Alias -Name Remove-CloudInstanceDiskSnapshot -value Remove-CloudVMDiskSnapshot
Set-Alias -Name Restore-CloudInstanceDiskSnapshot -value Restore-CloudVMDiskSnapshot
Set-Alias -Name Rename-CloudInstanceDiskSnapshot -value Rename-CloudVMDiskSnapshot

Set-Alias -Name Get-CloudInstanceSchedule -value Get-CloudVMSchedule
Set-Alias -Name New-CloudInstanceSchedule -value New-CloudVMSchedule
Set-Alias -Name Update-CloudInstanceSchedule -value Update-CloudVMSchedule
Set-Alias -Name Remove-CloudInstanceSchedule -value Remove-CloudVMSchedule
Set-Alias -Name New-CloudInstanceGroup -value New-CloudVMGroup
Set-Alias -Name Remove-CloudInstanceGroup -value Remove-CloudVMGroup
Set-Alias -Name Rename-CloudInstanceGroup -value Rename-CloudVMGroup
Set-Alias -Name Update-CloudInstanceGroup -value Update-CloudVMGroup
Set-Alias -Name New-CloudInstance -value New-CloudVM
Set-Alias -Name Update-CloudVMTemplate -value Update-CloudInstanceTemplate
Set-Alias -Name Update-CloudVMConfig -value Update-CloudInstanceConfig
Set-Alias -Name Update-CloudVMName -value Update-CloudInstanceName
Set-Alias -Name Get-CloudInstanceAccounting -value Get-CloudVMAccounting
Set-Alias -Name Get-CloudInstanceMonitoring2 -value Get-CloudVMMonitoring2
Set-Alias -Name Resize-CloudInstanceDisk -value Resize-CloudVMDisk
Set-Alias -Name Get-CloudInstanceTemplateDetail -value Get-CloudVMTemplateDetail
Set-Alias -Name Restore-CloudInstanceSnapshot -value Restore-CloudVMSnapshot
Set-Alias -Name Move-CloudInstance -value Move-CloudVM
Set-Alias -Name Move-CloudInstance2 -value Move-CloudVM2
Set-Alias -Name Move-CloudInstance3 -value Move-CloudVM3
Set-Alias -Name Move-CloudInstance4 -value Move-CloudVM4
Set-Alias -Name Remove-CloudInstance -value Remove-CloudVM
Set-Alias -Name Restart-CloudInstance -value Restart-CloudVM
Set-Alias -Name Stop-CloudInstance -value Stop-CloudVM
Set-Alias -Name Start-CloudInstance -value Start-CloudVM
Set-Alias -Name Resolve-CloudInstance -value Resolve-CloudVM
Set-Alias -Name Resize-CloudInstance2 -value Resize-CloudVM2
Set-Alias -Name New-CloudInstanceDiskSnapshot -value New-CloudVMDiskSnapshot
Set-Alias -Name New-CloudInstanceNICSecurityGroup -value New-CloudVMNICSecurityGroup
Set-Alias -Name New-CloudInstanceVNCProxy -value New-CloudVMVNCProxy




function Get-CloudVM {
    <#
    .SYNOPSIS
        Gets virtual machines from the Cloud Server.
    
    .DESCRIPTION
        Retrieves a list of virtual machines. Automatically handles token refresh.
    
    .PARAMETER Name
        Optional. Filter by VM name.
		
	.PARAMETER ID
        Optional. Filter by VM ID.
    
    .EXAMPLE
		# Get all VMs
        Get-CloudVM
        
    .EXAMPLE
		# Get a VM by name
        Get-CloudVM -Name "web-server-01"

	.EXAMPLE
		# Get a VM by ID
        Get-CloudVM -ID 561
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$Name,
        
        [Parameter(Mandatory = $false)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID
    )
    
    # Build the URI - adjust this to match your actual API endpoint
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance"
    
    # Use the helper function which handles token refresh automatically
    $response = Invoke-CloudApiRequest -Uri $uri -Method Get
    
    # Extract instances from the response
    $vms = $response.instances
    
    # Filter by name if specified
    if ($Name) {
        $vms = $vms | Where-Object { $_.name -like "*$Name*" }
    }
    
	# Filter by ID if specified - use PSBoundParameters to check if parameter was provided
    elseif ($PSBoundParameters.ContainsKey('ID')) {
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}"
    
		# Use the helper function which handles token refresh automatically
		$response = Invoke-CloudApiRequest -Uri $uri -Method Get
		$vms = $response.instance
		#$vms = $vms | Where-Object { ($_.id -eq $ID) -and ($null -ne $_.id) }
    }
    
    return $vms
}

function Get-CloudVMGroup {
    <#
    .SYNOPSIS
        Gets virtual machine groups from the Cloud Server.
    
    .DESCRIPTION
        Retrieves a list of virtual machine groups. Automatically handles token refresh.
    
    .PARAMETER Name
        Optional. Filter by VM group name.
    
    .EXAMPLE
		# Get all VM groups 
        Get-CloudVMGroup
        
    .EXAMPLE
		# Get VM group by name
        Get-CloudVMGroup -Name "web-servers"

	.EXAMPLE
		# Get VM group by ID
        Get-CloudVMGroup -ID 561
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$Name,
        
        [Parameter(Mandatory = $false)]
        [Alias('VMGroupID', 'InstanceGroupID')]
        [int]$ID
    )
    
    # Build the URI - adjust this to match your actual API endpoint
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v3-preview/cloud/instance-group"
	
    # Use the helper function which handles token refresh automatically
    $response = Invoke-CloudApiRequest -Uri $uri -Method Get
    
    # Extract instances from the response
    $vmgroups = $response.instance_groups
    
    # Filter by name if specified
    if ($Name) {
        $vmgroups = $vmgroups | Where-Object { $_.name -like "*$Name*" }
    }
    
	# Filter by ID if specified - use PSBoundParameters to check if parameter was provided
    elseif ($PSBoundParameters.ContainsKey('ID')) {
			$uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance-group/${ID}"
			$response = Invoke-CloudApiRequest -Uri $uri -Method Get
            $vmgroups = $response
    }
    
    return $vmgroups
}

function New-CloudVMGroup {
    <#
    .SYNOPSIS
        Creates a new virtual machine group on the Cloud Server.

    .DESCRIPTION
        Creates a new virtual machine group using the Cloud Server API.
        Automatically handles token refresh.

        The function builds an OpenNebula-style VM group template and
        submits it to:

            POST /v2/cloud/instance-group

    .PARAMETER Name
        Required. Name of the VM group.

    .PARAMETER Description
        Optional. Description of the VM group.

    .PARAMETER Role
        Optional. One or more hashtables defining VM group roles.

        Common role properties include:

            name
            cardinality
            cooldown
            policy

        Example:

            @{
                name        = "web"
                cardinality = 2
            }

    .PARAMETER Template
        Optional. Raw VM group template.

        Use this parameter when you want to provide the entire
        OpenNebula VM group template yourself.

        Template cannot be used together with Name, Description,
        or Role.

    .EXAMPLE
        # Create a basic VM group
        New-CloudVMGroup -Name "web-servers"

    .EXAMPLE
        # Create a VM group with a description
        New-CloudVMGroup `
            -Name "web-servers" `
            -Description "Web application servers"

    .EXAMPLE
        # Create a VM group with roles
        New-CloudVMGroup `
            -Name "web-stack" `
            -Role @{
                name        = "web"
                cardinality = 2
            }

    .EXAMPLE
        # Create a VM group with multiple roles
        New-CloudVMGroup `
            -Name "application-stack" `
            -Role @(
                @{
                    name        = "web"
                    cardinality = 2
                },
                @{
                    name        = "database"
                    cardinality = 1
                }
            )

    .EXAMPLE
        # Submit a raw VM group template
        New-CloudVMGroup -Template @"
        NAME = "web-stack"

        ROLE = [
          NAME = "web",
          CARDINALITY = "2"
        ]
        "@
    #>

    [CmdletBinding(
        SupportsShouldProcess,
        DefaultParameterSetName = 'Properties'
    )]
    param(
        [Parameter(
            Mandatory = $true,
            ParameterSetName = 'Properties'
        )]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(
            Mandatory = $false,
            ParameterSetName = 'Properties'
        )]
        [string]$Description,

        [Parameter(
            Mandatory = $false,
            ParameterSetName = 'Properties'
        )]
        [hashtable[]]$Role,

        [Parameter(
            Mandatory = $true,
            ParameterSetName = 'Template'
        )]
        [ValidateNotNullOrEmpty()]
        [string]$Template
    )

    #
    # Build template
    #
    if ($PSCmdlet.ParameterSetName -eq 'Template') {
        $templateString = $Template
        $target = 'VM group from supplied template'
    }
    else {
        $templateLines = @()

        $templateLines += "NAME = `"$Name`""

        if ($Description) {
            $templateLines += "DESCRIPTION = `"$Description`""
        }

        if ($Role) {
            foreach ($roleDefinition in $Role) {

                $roleLines = @()

                foreach ($item in $roleDefinition.GetEnumerator()) {
                    $key = $item.Key.ToString().ToUpper()
                    $value = $item.Value

                    $roleLines += "  $key = `"$value`""
                }

                $templateLines += ""
                $templateLines += "ROLE = ["
                $templateLines += $roleLines -join ",`n"
                $templateLines += "]"
            }
        }

        $templateString = $templateLines -join "`n"
        $target = "VM group '$Name'"
    }

    #
    # Build API request
    #
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance-group"

    $body = @{
        template = $templateString
    }

    Write-Verbose "VM group template:"
    Write-Verbose $templateString

    #
    # Create VM group
    #
    if ($PSCmdlet.ShouldProcess($target, "Create")) {

        $response = Invoke-CloudApiRequest `
            -Uri $uri `
            -Method POST `
            -Body $body

        return $response
    }
}

function Remove-CloudVMGroup {
    <#
    .SYNOPSIS
        Removes a virtual machine group from the Cloud Server.

    .DESCRIPTION
        Deletes the specified virtual machine group from the Cloud Server.
        Automatically handles token refresh.

    .PARAMETER ID
        Required. ID of the VM group to remove.

    .EXAMPLE
        # Remove VM group 561
        Remove-CloudVMGroup -ID 561

    .EXAMPLE
        # Remove without confirmation
        Remove-CloudVMGroup -ID 561 -Confirm:$false

    .EXAMPLE
        # Remove a VM group returned by Get-CloudVMGroup
        Get-CloudVMGroup -Name "web-servers" | Remove-CloudVMGroup
    #>

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true
        )]
        [Alias('VMGroupID', 'InstanceGroupID')]
        [int]$ID
    )

    process {

        # Build the URI
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance-group/${ID}"

        if ($PSCmdlet.ShouldProcess("VM Group ID $ID", "Remove")) {

            Write-Verbose "Removing VM Group ID: $ID"
            Write-Verbose "Request URI: $uri"

            try {
                $response = Invoke-CloudApiRequest `
                    -Uri $uri `
                    -Method Delete

                Write-Host "VM Group ID $ID removed successfully." -ForegroundColor Green

                return $response
            }
            catch {
                Write-Error "Failed to remove VM Group '$ID': $_"
                throw
            }
        }
    }
}

function Rename-CloudVMGroup {
    <#
    .SYNOPSIS
        Renames a virtual machine group.

    .PARAMETER ID
        Required. ID of the VM group.

    .PARAMETER Name
        Required. New VM group name.

    .EXAMPLE
        Rename-CloudVMGroup -ID 4 -Name "web-stack"
    #>

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('VMGroupID', 'InstanceGroupID')]
        [int]$ID,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Name
    )

    process {
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance-group/${ID}/name"

        $body = @{
            name = $Name
        }

        if ($PSCmdlet.ShouldProcess("VM Group ID $ID", "Rename to '$Name'")) {
            try {
                Write-Verbose "Renaming VM Group ID $ID to '$Name'"
                Write-Verbose "Request URI: $uri"

                return Invoke-CloudApiRequest `
                    -Uri $uri `
                    -Method PATCH `
                    -Body $body
            }
            catch {
                Write-Error "Failed to rename VM Group '$ID': $_"
                throw
            }
        }
    }
}

function Update-CloudVMGroup {
    <#
    .SYNOPSIS
        Updates the template of a virtual machine group.

    .DESCRIPTION
        Updates the template associated with an existing VM group.

        Uses:
            PATCH /v2/cloud/instance-group/{group}

        The API accepts a template string and a merge flag.

        By default, the supplied template is merged with the existing
        VM group template.

        Note:
        Do not use this function to rename a VM group. Use
        Rename-CloudVMGroup instead.

        Also note that some OpenNebula VM group template attributes may
        not serialize correctly through the current Manifold API.
        In particular, top-level AFFINED / ANTI_AFFINED attributes caused
        subsequent GET requests to fail during testing.

    .PARAMETER ID
        Required. ID of the VM group to update.

    .PARAMETER Template
        Required. OpenNebula-style template fragment to apply to the
        existing VM group.

    .PARAMETER Merge
        Optional. Controls whether the supplied template is merged with
        the existing VM group template.

        Defaults to $true.

        When $true:
            The supplied template is merged with the existing template.

        When $false:
            The supplied template replaces the existing template data.

    .EXAMPLE
        # Merge a template attribute into VM group 11
        Update-CloudVMGroup -ID 11 -Template @"
        DESCRIPTION = "Web application VM group"
        "@

        Updates the VM group template while preserving existing template
        attributes.

    .EXAMPLE
        # Merge multiple template attributes
        Update-CloudVMGroup -ID 11 -Template @"
        DESCRIPTION = "Production web application VM group"
        ENVIRONMENT = "production"
        "@

    .EXAMPLE
        # Explicitly merge the supplied template
        Update-CloudVMGroup -ID 11 `
            -Merge $true `
            -Template @"
        DESCRIPTION = "Production web servers"
        "@

    .EXAMPLE
        # Replace the existing template rather than merging
        Update-CloudVMGroup -ID 11 `
            -Merge $false `
            -Template @"
        DESCRIPTION = "Replacement VM group template"
        ENVIRONMENT = "production"
        "@

        Use -Merge $false carefully because existing template attributes
        may be removed.

    .EXAMPLE
        # Display the request without performing the update
        Update-CloudVMGroup -ID 11 `
            -Template 'DESCRIPTION = "Web servers"' `
            -WhatIf

    .EXAMPLE
        # Update without confirmation
        Update-CloudVMGroup -ID 11 `
            -Template 'DESCRIPTION = "Web servers"' `
            -Confirm:$false
    #>

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('VMGroupID', 'InstanceGroupID')]
        [int]$ID,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Template,

        [Parameter()]
        [bool]$Merge = $true
    )

    process {
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance-group/${ID}"

        $body = @{
            merge    = $Merge
            template = $Template
        }

        Write-Verbose "Updating VM Group ID: $ID"
        Write-Verbose "Request URI: $uri"
        Write-Verbose "Merge: $Merge"
        Write-Verbose "VM group template:"
        Write-Verbose $Template

        if ($PSCmdlet.ShouldProcess("VM Group ID $ID", "Update template")) {
            try {
                return Invoke-CloudApiRequest `
                    -Uri $uri `
                    -Method PATCH `
                    -Body $body
            }
            catch {
                Write-Error "Failed to update VM Group '$ID': $_"
                throw
            }
        }
    }
}

function New-CloudVM {
    <#
    .SYNOPSIS
        Instantiates a virtual machine on the Cloud Server.
    
    .DESCRIPTION
        Instantiates a virtual machine. Prompts for custom inputs if required.
        Allows overriding CPU, memory, and disk size. Automatically handles token refresh.
    
    .PARAMETER ID
        Optional. ID of template to be instantiated.
    
    .PARAMETER Name
        Optional. Name of the new VM to be instantiated - optional if JSON is used.
    
    .PARAMETER VCPU
        Optional. Number of virtual CPUs (overrides template default).
    
    .PARAMETER Memory
        Optional. Memory in MB (overrides template default).
    
    .PARAMETER DiskSize
        Optional. Disk size in MB (overrides template default for DISK 0).
    
    .PARAMETER CPU
        Optional. CPU allocation (e.g., 0.2, 1.0) (overrides template default).
    
    .PARAMETER Hold
        Optional. Whether to hold the VM after instantiation. Default is false.
    
    .PARAMETER DiskCopy
        Optional. Whether to copy disk. Default is false.
    
    .PARAMETER StartScript
        Optional. Path to a script file that will be base64 encoded and injected as START_SCRIPT_BASE64 in CONTEXT.
    
    .PARAMETER JSON
        Optional. Path to a JSON file containing VM configuration parameters.
        When specified, most other parameters are ignored (except ID).
    
    .EXAMPLE
        # Creates a new VM based on a template
        New-CloudVM -ID 31 -Name "MyNewVM"
        
    .EXAMPLE
        # Creates a new VM based on a template with certain changes
        New-CloudVM -ID 31 -Name "MyNewVM" -VCPU 4 -Memory 4096 -DiskSize 20480
        
    .EXAMPLE
        # Creates a new VM with a startup script
        New-CloudVM -ID 31 -Name "MyNewVM" -StartScript "C:\scripts\cloud-init.sh"
        
    .EXAMPLE
        # Creates a new instance from template 31 with a JSON
        New-CloudVM -ID 31 -JSON "C:\configs\myvm.json"
        
    .EXAMPLE
        # Creates a new VM from JSON with a startup script
        New-CloudVM -ID 31 -JSON "C:\configs\myvm.json" -StartScript "C:\scripts\bootstrap.ps1"
        
        Example JSON contents:
        {
          "NAME": "MyNewVM",
          "CPU": "0.3",
          "VCPU": 4,
          "MEMORY": 4096,
          "DISK": {
            "SIZE": "20480"
          },
          "NIC": {
            "METHOD": "DHCP",
            "NETWORK": "Dev",
            "SECURITY_GROUPS": "0,100"
          },
          "GRAPHICS": {
            "LISTEN": "0.0.0.0",
            "TYPE": "VNC",
            "RANDOM_PASSWD": "NO"
          }
        }
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [Alias('TemplateID', 'Template_ID')]
        [int]$ID,
        
        [Parameter(Mandatory = $false)]
        [string]$Name,
        
        [Parameter(Mandatory = $false)]
        [int]$VCPU,
        
        [Parameter(Mandatory = $false)]
        [int]$Memory,
        
        [Parameter(Mandatory = $false)]
        [int]$DiskSize,
        
        [Parameter(Mandatory = $false)]
        [decimal]$CPU,
        
        [Parameter(Mandatory = $false)]
        [bool]$Hold = $false,
        
        [Parameter(Mandatory = $false)]
        [bool]$DiskCopy = $false,
        
        [Parameter(Mandatory = $false)]
        [string]$StartScript,
        
        [Parameter(Mandatory = $false)]
        [string]$JSON
    )
    
    # If JSON file is provided, use that configuration
    if ($JSON) {
        if (-not (Test-Path $JSON)) {
            throw "JSON file not found: $JSON"
        }
        
        Write-Host "Loading configuration from JSON file: $JSON" -ForegroundColor Cyan
        
        try {
            $jsonContent = Get-Content -Path $JSON -Raw | ConvertFrom-Json
            
            # If DISK object exists with SIZE but no IMAGE_ID, fetch from template
            if ($jsonContent.DISK -and $jsonContent.DISK.SIZE -and -not $jsonContent.DISK.IMAGE_ID) {
                Write-Verbose "DISK.SIZE specified without IMAGE_ID, fetching from template..."
                
                # Get template details to extract IMAGE_ID
                $templateUri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/template/${ID}"
                Write-Verbose "Getting template details from: $templateUri"
                $templateResponse = Invoke-CloudApiRequest -Uri $templateUri -Method Get
                
                # Extract IMAGE_ID from template_text (it's a string, not a parsed object)
                if ($templateResponse.template.template_text) {
                    $templateText = $templateResponse.template.template_text
                    Write-Verbose "Parsing template_text for IMAGE_ID..."
                    
                    # Use regex to find IMAGE_ID in the DISK line
                    if ($templateText -match 'IMAGE_ID\s*=\s*(\d+)') {
                        $imageId = $matches[1]
                        Write-Host "Auto-detected IMAGE_ID from template: $imageId" -ForegroundColor Cyan
                        # Add IMAGE_ID to the JSON object
                        $jsonContent.DISK | Add-Member -NotePropertyName "IMAGE_ID" -NotePropertyValue $imageId -Force
                    }
                    else {
                        Write-Warning "Could not find IMAGE_ID in template_text"
                    }
                }
                else {
                    Write-Warning "Could not find template_text in template response"
                }
            }
            
            # Extract Name from JSON if not provided as parameter
            if (-not $Name -and $jsonContent.NAME) {
                $Name = $jsonContent.NAME
            }
            elseif (-not $Name) {
                throw "Name must be specified either as a parameter or in the JSON file (NAME property)"
            }
            
            # Build DATA string from JSON properties
            $dataComponents = @()
            
            # Map common properties
            if ($jsonContent.VCPU) { $dataComponents += "VCPU = $($jsonContent.VCPU)" }
            if ($jsonContent.MEMORY) { $dataComponents += "MEMORY = $($jsonContent.MEMORY)" }
            if ($jsonContent.CPU) { $dataComponents += "CPU = $($jsonContent.CPU)" }
            
            # Handle DISK_SIZE from JSON or parameter (parameter takes precedence)
            # Don't process DISK_SIZE if there's a full DISK object
            if ($PSBoundParameters.ContainsKey('DiskSize')) {
                $dataComponents += "DISK_SIZE = $DiskSize"
                Write-Verbose "Setting DISK_SIZE to $DiskSize MB (from parameter)"
            }
            elseif ($jsonContent.DISK_SIZE -and -not ($jsonContent.DISK -and $jsonContent.DISK -is [PSCustomObject])) {
                $dataComponents += "DISK_SIZE = $($jsonContent.DISK_SIZE)"
                Write-Verbose "Setting DISK_SIZE to $($jsonContent.DISK_SIZE) MB (from JSON)"
            }
            
            # Handle full DISK configuration (only if it's a full object with multiple properties)
            if ($jsonContent.DISK -and $jsonContent.DISK -is [PSCustomObject]) {
                $diskParts = @()
                $jsonContent.DISK.PSObject.Properties | ForEach-Object {
                    Write-Verbose "Processing DISK property: $($_.Name) = $($_.Value)"
                    # Quote string values that contain spaces or are clearly strings
                    if ($_.Value -is [string] -and ($_.Value -match '\s' -or $_.Name -in @('DATASTORE', 'IMAGE', 'DISK_TYPE', 'DRIVER', 'FORMAT', 'POOL_NAME', 'SOURCE', 'TARGET', 'TM_MAD', 'TM_MAD_SYSTEM', 'TYPE', 'CLONE', 'CLONE_TARGET', 'LN_TARGET', 'READONLY', 'SAVE'))) {
                        $diskParts += "$($_.Name) = `"$($_.Value)`""
                    } else {
                        $diskParts += "$($_.Name) = $($_.Value)"
                    }
                }
                if ($diskParts.Count -gt 0) {
                    $diskString = $diskParts -join ", "
                    $dataComponents += "DISK = [ $diskString ]"
                    Write-Verbose "Added DISK to data: DISK = [ $diskString ]"
                }
            }
            
            # Handle NIC configuration
            if ($jsonContent.NIC) {
                $nicParts = @()
                $jsonContent.NIC.PSObject.Properties | ForEach-Object {
                    # Quote string values that contain spaces or are clearly strings (like IP addresses, network names, MACs)
                    # Also quote values with commas (like SECURITY_GROUPS)
                    if ($_.Value -is [string] -and ($_.Value -match '\s' -or $_.Value -match ',' -or $_.Name -in @('IP', 'MAC', 'NETWORK', 'BRIDGE', 'BRIDGE_TYPE', 'GATEWAY', 'METHOD', 'IP6_METHOD', 'MODEL', 'NAME', 'TARGET', 'VN_MAD', 'PCI_TYPE', 'SECURITY_GROUPS'))) {
                        $nicParts += "$($_.Name) = `"$($_.Value)`""
                    } else {
                        $nicParts += "$($_.Name) = $($_.Value)"
                    }
                }
                $nicString = $nicParts -join ", "
                $dataComponents += "NIC = [ $nicString ]"
            }
            
            # Handle GRAPHICS configuration
            if ($jsonContent.GRAPHICS) {
                $graphicsParts = @()
                $jsonContent.GRAPHICS.PSObject.Properties | ForEach-Object {
                    # Quote string values (LISTEN, TYPE)
                    if ($_.Name -in @('LISTEN', 'TYPE')) {
                        $graphicsParts += "$($_.Name) = `"$($_.Value)`""
                    } else {
                        $graphicsParts += "$($_.Name) = $($_.Value)"
                    }
                }
                $graphicsString = $graphicsParts -join ", "
                $dataComponents += "GRAPHICS = [ $graphicsString ]"
            }
            
            # Handle CONTEXT configuration
            if ($jsonContent.CONTEXT) {
                $contextParts = @()
                $jsonContent.CONTEXT.PSObject.Properties | ForEach-Object {
                    # Most context values should be quoted
                    if ($_.Value -is [string]) {
                        $contextParts += "$($_.Name) = `"$($_.Value)`""
                    } else {
                        $contextParts += "$($_.Name) = $($_.Value)"
                    }
                }
                $contextString = $contextParts -join ", "
                $dataComponents += "CONTEXT = [ $contextString ]"
            }
            
            ## Add any additional custom properties from JSON (excluding complex objects)
            #$standardProps = @('NAME', 'VCPU', 'MEMORY', 'CPU', 'DISK', 'DISK_SIZE', 'CONTEXT', 'GRAPHICS', 'NIC', 'OS', 'SECURITY_GROUP_RULE', 'TEMPLATE_ID', 'VMID', 'NIC_DEFAULT', 'CPU_MODEL', 'HOLD', 'DISK_COPY')
            #$jsonContent.PSObject.Properties | Where-Object { $_.Name -notin $standardProps } | ForEach-Object {
            #    if ($_.Value -is [string] -or $_.Value -is [int] -or $_.Value -is [decimal]) {
            #        # Quote string values
            #        if ($_.Value -is [string]) {
            #            $dataComponents += "$($_.Name) = `"$($_.Value)`""
            #        } else {
            #            $dataComponents += "$($_.Name) = $($_.Value)"
            #        }
            #    }
            #}
			
			$standardProps = @('NAME', 'VCPU', 'MEMORY', 'CPU', 'DISK', 'DISK_SIZE', 'CONTEXT', 'GRAPHICS', 'NIC', 'OS', 'SECURITY_GROUP_RULE', 'TEMPLATE_ID', 'VMID', 'NIC_DEFAULT', 'CPU_MODEL', 'HOLD', 'DISK_COPY')
			$jsonContent.PSObject.Properties | Where-Object { $_.Name -notin $standardProps } | ForEach-Object {
				if ($_.Value -is [string] -or $_.Value -is [int] -or $_.Value -is [decimal]) {
					# Don't quote YES/NO values
					if ($_.Value -is [string] -and $_.Value -in @('YES', 'NO', 'yes', 'no')) {
						$dataComponents += "$($_.Name) = $($_.Value.ToUpper())"
					}
					# Quote other string values
					elseif ($_.Value -is [string]) {
						$dataComponents += "$($_.Name) = `"$($_.Value)`""
					} 
					else {
						$dataComponents += "$($_.Name) = $($_.Value)"
					}
				}
			}
            
            $instantiatedata = $dataComponents -join "`n"
            
            # Override Hold and DiskCopy from JSON if present
            if ($jsonContent.PSObject.Properties.Name -contains 'HOLD') {
                $Hold = [bool]$jsonContent.HOLD
            }
            if ($jsonContent.PSObject.Properties.Name -contains 'DISK_COPY') {
                $DiskCopy = [bool]$jsonContent.DISK_COPY
            }
            
            Write-Host "Configuration loaded from JSON:" -ForegroundColor Cyan
            Write-Host "--- DATA being sent ---" -ForegroundColor Yellow
            Write-Host $instantiatedata -ForegroundColor Gray
            Write-Host "--- END DATA ---" -ForegroundColor Yellow
            
        }
        catch {
            throw "Failed to parse JSON file: $_"
        }
    }
    else {
        # Original logic for non-JSON mode
        if (-not $Name) {
            throw "Name parameter is required when not using JSON file"
        }
        
        # First, get the template details to check for required inputs
        $templateUri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/template/${ID}"
        
        Write-Verbose "Getting template details from: $templateUri"
        $templateResponse = Invoke-CloudApiRequest -Uri $templateUri -Method Get
        
        # Extract inputs_order if it exists
        $inputsraw = $null
        if ($templateResponse.template.template.values.PSObject.Properties.Name -contains 'inputs_order') {
            $inputsraw = $templateResponse.template.template.values.inputs_order
        }
        
        # Initialize array to hold all DATA components
        $dataComponents = @()
        
        # Add resource overrides if specified
        if ($PSBoundParameters.ContainsKey('VCPU')) {
            $dataComponents += "CPU = $VCPU"
            Write-Verbose "Setting CPU to $VCPU"
        }
        
        if ($PSBoundParameters.ContainsKey('Memory')) {
            $dataComponents += "MEMORY = $Memory"
            Write-Verbose "Setting MEMORY to $Memory MB"
        }
        
        if ($PSBoundParameters.ContainsKey('CPU')) {
            $dataComponents += "CPU = $CPU"
            Write-Verbose "Setting CPU to $CPU"
        }
        
        if ($PSBoundParameters.ContainsKey('DiskSize')) {
            $dataComponents += "DISK_SIZE = $DiskSize"
            Write-Verbose "Setting DISK_SIZE to $DiskSize MB"
        }
        
        # Process custom inputs if they exist
        if ($inputsraw -and $inputsraw.Trim() -ne "") {
            Write-Host "Template requires custom inputs..." -ForegroundColor Cyan
            
            $custominputs = $inputsraw.Split(",") | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }
            
            if ($custominputs.Count -gt 0) {
                # Remove dynamic variables if they already exist
                $custominputs | ForEach-Object { 
                    Remove-Variable -Name $_ -ErrorAction SilentlyContinue
                }
                
                # Request user inputs for each required input
                foreach ($input in $custominputs) {
                    $value = Read-Host "Please enter value for $input"
                    New-Variable -Name $input -Value $value -Force
                }
                
                # Add custom inputs to data components
                foreach ($input in $custominputs) {
                    $var = Get-Variable -Name $input -ErrorAction SilentlyContinue
                    if ($var) {
                        $dataComponents += "$($var.Name) = `"$($var.Value)`""
                    }
                }
            }
        }
        else {
            Write-Host "Template does not require custom inputs." -ForegroundColor Green
        }
        
        # Combine all DATA components with newlines (OpenNebula template format)
        $instantiatedata = $dataComponents -join "`n"
        
        if ($instantiatedata) {
            Write-Host "Configuration overrides:" -ForegroundColor Cyan
            Write-Host $instantiatedata -ForegroundColor Gray
        }
    }
    
    # Handle Start Script (base64 encoding) - works for both JSON and non-JSON modes
    if ($StartScript) {
        if (-not (Test-Path $StartScript)) {
            throw "Start script file not found: $StartScript"
        }
        
        Write-Host "Loading and encoding start script: $StartScript" -ForegroundColor Cyan
        
        # Read the script file
        $scriptContent = Get-Content -Path $StartScript -Raw
        
        # Base64 encode the script
        $scriptBytes = [System.Text.Encoding]::UTF8.GetBytes($scriptContent)
        $base64Script = [System.Convert]::ToBase64String($scriptBytes)
        
        Write-Verbose "Start script encoded to base64 ($($base64Script.Length) characters)"
        
        # Add to CONTEXT in the dataComponents
        # Check if CONTEXT already exists in dataComponents
        $contextIndex = -1
        for ($i = 0; $i -lt $dataComponents.Count; $i++) {
            if ($dataComponents[$i] -match '^CONTEXT\s*=\s*\[') {
                $contextIndex = $i
                break
            }
        }
        
        if ($contextIndex -ge 0) {
            # CONTEXT exists, need to inject START_SCRIPT_BASE64 into it
            $existingContext = $dataComponents[$contextIndex]
            # Remove the closing bracket
            $existingContext = $existingContext -replace '\s*\]\s*$', ''
            # Add START_SCRIPT_BASE64
            $existingContext += ", START_SCRIPT_BASE64 = `"$base64Script`" ]"
            $dataComponents[$contextIndex] = $existingContext
            Write-Verbose "Injected START_SCRIPT_BASE64 into existing CONTEXT"
        }
        else {
            # CONTEXT doesn't exist, create new one
            $dataComponents += "CONTEXT = [ START_SCRIPT_BASE64 = `"$base64Script`" ]"
            Write-Verbose "Created new CONTEXT with START_SCRIPT_BASE64"
        }
        
        # Update instantiatedata with the modified dataComponents
        $instantiatedata = $dataComponents -join "`n"
        
        Write-Host "Start script added to CONTEXT as base64-encoded START_SCRIPT_BASE64" -ForegroundColor Green
    }
    
    # Build the template string in OpenNebula format
    # The API expects a plain string, not a nested object
    $templateComponents = @()
    
    # Add NAME
    $templateComponents += "NAME = `"$Name`""
    
    # Add HOLD if true
	if ($Hold) {
		$templateComponents += "HOLD = YES"
	} else {
		$templateComponents += "HOLD = NO"
	}
    
    # Add DISK_COPY if true
    if ($DiskCopy) {
        $templateComponents += "DISK_COPY = YES"
    }
    
    # Add all the data components (VCPU, MEMORY, etc.)
    if ($instantiatedata) {
        $templateComponents += $instantiatedata
    }
    
    # Combine into a single template string
    $templateString = $templateComponents -join "`n"
    
    Write-Verbose "Template string being sent:"
    Write-Verbose $templateString
    
    # Build the body with template as a STRING, not an object
    $body = @{
        pending = $hold
        template = $templateString
    }

    Write-Verbose "Body: $($Body | ConvertTo-Json)"
    
    # Build the instantiate URI
    $instantiateUri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance"
    
    Write-Host "Instantiating VM '$Name' from template ID $ID..." -ForegroundColor Yellow
    
    # Pass the hashtable - Invoke-CloudApiRequest will convert to JSON
    $response = Invoke-CloudApiRequest -Uri $instantiateUri -Method POST -Body $Body
    $vmid = ($response).instance
    Write-Host "VM instantiation request completed successfully! VM ID: $vmid" -ForegroundColor Green
    
    return $vmid
}

function Update-CloudInstanceTemplate {
    <#
    .SYNOPSIS
        Updates the template contents of a cloud instance.
    
    .DESCRIPTION
        Sends a PATCH request to update the user template contents of an instance.
        Automatically handles token refresh.
    
    .PARAMETER ID
        The instance ID to update
    
    .PARAMETER TemplateData
        Hashtable containing the template data. Should include properties like 'merge' and 'template'
    
    .EXAMPLE
        $templateData = @{
            merge = $true
            template = "CPU=1.0`nMEMORY=8192"
        }
        Update-CloudInstanceTemplate -ID 123 -TemplateData $templateData
        
    .EXAMPLE
        $templateData = @{
            merge = $false
            template = "CPU=1.0"
        }
        Update-CloudInstanceTemplate -ID 561 -TemplateData $templateData
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory=$true)]
        [hashtable]$TemplateData
    )
    
    # Build the URI
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/$ID/template"
    
    Write-Verbose "Request URI: $uri"
    Write-Verbose "Template Data: $($TemplateData | ConvertTo-Json -Compress)"
    
    # Pass the hashtable directly - Invoke-CloudApiRequest will handle JSON conversion
    $response = Invoke-CloudApiRequest -Uri $uri -Method Patch -Body $TemplateData
    
    return $response
}

function Update-CloudInstanceConfig {
    <#
    .SYNOPSIS
        Updates the configuration of a cloud instance.
    
    .DESCRIPTION
        Sends a PATCH request to update the instance configuration (CPU, memory, etc.).
        Automatically handles token refresh.
    
    .PARAMETER ID
        The instance ID to update
    
    .PARAMETER ConfigData
        Hashtable containing the configuration data
    
    .EXAMPLE
        $configData = @{
            cpu = 1.0
            vcpu = 4
            memory = 8192
        }
        Update-CloudInstanceConfig -ID 68 -ConfigData $configData
        
    .EXAMPLE
        # Update just CPU
        Update-CloudInstanceConfig -ID 68 -ConfigData @{ cpu = 0.5 }
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory=$true)]
        [hashtable]$ConfigData
    )
    
    # Build the URI
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/$ID/config"
    
    Write-Verbose "Request URI: $uri"
    Write-Verbose "Config Data: $($ConfigData | ConvertTo-Json -Compress)"
    
    # Pass the hashtable directly - Invoke-CloudApiRequest will handle JSON conversion
    $response = Invoke-CloudApiRequest -Uri $uri -Method Patch -Body $ConfigData
    
    return $response
}

function Update-CloudInstanceName {
    <#
    .SYNOPSIS
        Updates the nameof a cloud instance.
    
    .DESCRIPTION
        Sends a PATCH request to update the instance name.
        Automatically handles token refresh.
    
    .PARAMETER ID
        The instance ID to update
    
    .PARAMETER NewName
        The new name for the instance
    
    .EXAMPLE
        Update-CloudInstanceName -ID 68 -NewName "NewName"
        
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory=$true)]
        [string]$NewName
    )

	
    # Build the URI
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/$ID/name"

    $configData = @{
     name = "${NewName}"
    }
    
    Write-Verbose "Request URI: $uri"
    Write-Verbose "Config Data: $($ConfigData | ConvertTo-Json -Compress)"
    
    # Pass the hashtable directly - Invoke-CloudApiRequest will handle JSON conversion
    $response = Invoke-CloudApiRequest -Uri $uri -Method Patch -Body $ConfigData
    
    return $response
}

function Get-CloudVMAccounting {
    <#
    .SYNOPSIS
        Gets virtual machine accounting data from the Cloud Server.

    .DESCRIPTION
        Retrieves virtual machine accounting records.
        Automatically handles token refresh.

        MinDate and MaxDate are converted to Unix timestamps before
        being passed to the accounting API.

    .PARAMETER Name
        Optional. Filter by VM name.

    .PARAMETER ID
        Optional. Filter by VM ID.

    .PARAMETER MinDate
        Optional. Beginning of the accounting date range.

    .PARAMETER MaxDate
        Optional. End of the accounting date range.

    .EXAMPLE
        # Get all accounting records
        Get-CloudVMAccounting

    .EXAMPLE
        # Get accounting records for VM ID 83
        Get-CloudVMAccounting -ID 83

    .EXAMPLE
        # Get accounting records for VM named syslog
        Get-CloudVMAccounting -Name "syslog"

    .EXAMPLE
        # Get accounting records from the last 3 days
        Get-CloudVMAccounting `
            -MinDate (Get-Date).AddDays(-3) `
            -MaxDate (Get-Date)

    .EXAMPLE
        # Get accounting records for VM ID 83 from the last 3 days
        Get-CloudVMAccounting `
            -ID 83 `
            -MinDate (Get-Date).AddDays(-3) `
            -MaxDate (Get-Date)
    #>

    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$Name,

        [Parameter(Mandatory = $false)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,

        [Parameter(Mandatory = $false)]
        [DateTime]$MinDate,

        [Parameter(Mandatory = $false)]
        [DateTime]$MaxDate
    )

    #
    # Build base URI
    #
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/accounting"

    #
    # Build query parameters
    #
    $queryParams = @()

    if ($PSBoundParameters.ContainsKey('MinDate')) {

        $startTimestamp = [DateTimeOffset]$MinDate
        $startTimestamp = $startTimestamp.ToUnixTimeSeconds()

        $queryParams += "start=$startTimestamp"
    }

    if ($PSBoundParameters.ContainsKey('MaxDate')) {

        $endTimestamp = [DateTimeOffset]$MaxDate
        $endTimestamp = $endTimestamp.ToUnixTimeSeconds()

        $queryParams += "end=$endTimestamp"
    }

    if ($queryParams.Count -gt 0) {
        $uri += "?" + ($queryParams -join "&")
    }

    Write-Verbose "Request URI: $uri"

    #
    # Query accounting API
    #
    $response = Invoke-CloudApiRequest -Uri $uri -Method Get
    $vms = $response.accounting

    #
    # Filter by VM name
    #
    if ($PSBoundParameters.ContainsKey('Name')) {
        $vms = $vms | Where-Object {
            $_.instance.name -like "*$Name*"
        }
    }

    #
    # Filter by VM ID
    #
    if ($PSBoundParameters.ContainsKey('ID')) {
        $vms = $vms | Where-Object {
            ($null -ne $_.id) -and ($_.id -eq $ID)
        }
    }

    return $vms
}

function Lock-CloudInstance {
    <#
    .SYNOPSIS
        Lock an instance in the Cloud Server.
    
    .DESCRIPTION
        Lock an instance. Automatically handles token refresh.
       
    .PARAMETER ID
        ID of the instance

    .PARAMETER Level
        Lock level (USE, MANAGE, ADMIN, ALL)

    .PARAMETER Test
        When set, performs a test lock instead of a real one.

    .EXAMPLE
        Lock-CloudInstance -ID 5 -Level ADMIN

    .EXAMPLE
        Lock-CloudInstance -ID 5 -Level USE -Test

    #>
    
    [CmdletBinding()]
    param(
        
        [Parameter(Mandatory = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
        [Parameter(Mandatory = $true)]
        [ValidateSet('USE','MANAGE','ADMIN','ALL')]
        [string]$Level,
		
		[switch]$Test
    )

    $lockdata = @{
        level = $Level
		test  = [bool]$Test
    }
    
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/lock"
    $response = Invoke-CloudApiRequest -Uri $uri -Method Patch -Body $lockdata
    return $response
}

function Unlock-CloudInstance {
    <#
    .SYNOPSIS
        Unlock an instance in the Cloud Server.
		
    .DESCRIPTION
        Unlock an instance. Automatically handles token refresh.
       
    .PARAMETER ID
        ID of the instance

    .EXAMPLE
        Unlock-CloudInstance -ID 5
    #>
    
    [CmdletBinding()]
    param(
        
        [Parameter(Mandatory = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID		

    )
   
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/unlock"
    $response = Invoke-CloudApiRequest -Uri $uri -Method Patch
    return $response
}

function Get-CloudVMDisk {
    <#
    .SYNOPSIS
        Gets virtual machine's disk info from the Cloud Server.
    
    .DESCRIPTION
        Retrieves a list of the virtual machine's disks. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. Filter by VM ID.
    
    .EXAMPLE
        Get-CloudVMDisk -ID 68
         
	.EXAMPLE
		Can also be used in a pipeline:
        Get-CloudVM -ID 68 | Get-CloudVMDisk
    #>
	
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true, ValueFromPipeline=$true, ValueFromPipelineByPropertyName=$true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory=$false)]
        [Alias('Disk_ID')]
        [int]$DiskId
    )
    
    process {
        # Get the VM information
        $vm = Get-CloudVM -Id $Id
        
        if ($null -eq $vm) {
            Write-Error "VM with ID $Id not found"
            return
        }
        
        # Get disk information from the template
        $disks = $vm.template.disk
        
        if ($null -eq $disks) {
            Write-Warning "No disks found for VM ID $Id"
            return
        }
        
        # Filter by specific DiskId if provided
        if ($PSBoundParameters.ContainsKey('DiskId')) {
            $disks = $disks | Where-Object { $_.DISK_ID -eq $DiskId }
            
            if ($null -eq $disks) {
                Write-Warning "Disk ID $DiskId not found for VM ID $Id"
                return
            }
        }
        
        # Preserve VM context for commands that bind by property name.
        foreach ($disk in $disks) {
            $disk | Add-Member -NotePropertyName 'VM_ID' -NotePropertyValue $Id -Force
        }

        # Return the disk(s)
        return $disks
    }
}

function New-CloudVMDisk {
    <#
    .SYNOPSIS
        Attaches a new disk to a Cloud VM instance.

    .DESCRIPTION
        Attaches an existing image or creates a volatile disk
        using the HyperCloud Manifold API.

        Supports hot-plugging when supported by the hypervisor.

    .PARAMETER ID
        VM instance ID.

    .PARAMETER ImageID
        Existing image ID to attach.

    .PARAMETER Size
        Disk size in MB. Creates a volatile disk when
        ImageID is not provided.

        Size overrides for existing images are backend-dependent.

    .PARAMETER DevPrefix
        Device prefix, such as vd, sd, or hd.

    .PARAMETER Target
        Target device, such as vdb or sdb.

    .PARAMETER Cache
        Disk cache mode, such as none, writethrough, or writeback.

    .PARAMETER Persistent
        Not supported when creating a volatile disk.
        Persistent disks must reference appropriately configured images.

    .PARAMETER ReadOnly
        Attach disk as read-only.

    .PARAMETER Type
        Volatile disk type: fs or swap.
        Defaults to fs when creating a blank disk.

    .EXAMPLE
        New-CloudVMDisk -ID 67 -ImageID 42

    .EXAMPLE
        New-CloudVMDisk -ID 67 -Size 10240

    .EXAMPLE
        New-CloudVMDisk -ID 67 -ImageID 42 -Size 20480

    .EXAMPLE
        New-CloudVMDisk -ID 67 -ImageID 42 -DevPrefix vd

    .EXAMPLE
        New-CloudVMDisk -ID 67 -ImageID 42 -ReadOnly:$true

    .EXAMPLE
        New-CloudVMDisk -ID 67 -ImageID 42 -Confirm:$false
    #>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true,
                   ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,

        [Parameter(Mandatory = $false)]
        [int]$ImageID,

        [Parameter(Mandatory = $false)]
        [int]$Size,

        [Parameter(Mandatory = $false)]
        [ValidateSet('vd', 'sd', 'hd')]
        [string]$DevPrefix,

        [Parameter(Mandatory = $false)]
        [string]$Target,

        [Parameter(Mandatory = $false)]
        [ValidateSet('none', 'writethrough', 'writeback',
                     'directsync', 'unsafe')]
        [string]$Cache,

        [Parameter(Mandatory = $false)]
        [bool]$Persistent = $false,

        [Parameter(Mandatory = $false)]
        [bool]$ReadOnly = $false,

        [Parameter(Mandatory = $false)]
        [string]$Type
    )

    process {
        $hasImageID = $PSBoundParameters.ContainsKey('ImageID')
        $hasSize = $PSBoundParameters.ContainsKey('Size')

        # Validate required parameters
        if (-not $hasImageID -and -not $hasSize) {
            throw "Either ImageID or Size (or both) must be specified."
        }

        if ($hasImageID -and $ImageID -lt 0) {
            throw "ImageID cannot be negative."
        }

        if ($hasSize -and $Size -le 0) {
            throw "Size must be greater than zero."
        }

        # Persistent is controlled by the image configuration
        if ($Persistent) {
            throw "Persistent cannot be enabled through disk attachment. Use an existing persistent image configured in HyperCloud."
        }

        # Escape text for OpenNebula template syntax
        function Format-DiskValue {
            param([string]$Value)

            if ($Value -match '[\r\n]') {
                throw "Disk attribute values cannot contain newlines."
            }

            $Value = $Value.Replace('\', '\\').Replace('"', '\"')
            return '"' + $Value + '"'
        }

        # Build DISK vector
        $diskParts = @()

        if ($hasImageID) {

            # Existing image
            $diskParts += "IMAGE_ID = $ImageID"

            if ($hasSize) {
                $diskParts += "SIZE = $Size"

                Write-Warning "SIZE overrides during image hot-attach are backend-dependent. Verify the resulting disk size."
            }

            if ($PSBoundParameters.ContainsKey('Type')) {
                throw "Type is only supported for volatile disks. Existing images determine their disk type."
            }

            $diskRef = "Image ID $ImageID"
        }
        else {

            # Create volatile disk
            $diskType = if ($Type) {
                $Type.ToLowerInvariant()
            }
            else {
                'fs'
            }

            if ($diskType -notin @('fs', 'swap')) {
                throw "Volatile disks require Type 'fs' or 'swap'."
            }

            $diskParts += "TYPE = $diskType"
            $diskParts += "SIZE = $Size"

            $diskRef = "Volatile disk (${Size} MB)"
        }

        # Device prefix
        if ($PSBoundParameters.ContainsKey('DevPrefix')) {
            $diskParts += "DEV_PREFIX = $(Format-DiskValue $DevPrefix)"
        }

        # Target device
        if ($PSBoundParameters.ContainsKey('Target') -and $Target) {

            if ($Target -notmatch '^[a-zA-Z][a-zA-Z0-9]*$') {
                throw "Invalid target device name: $Target"
            }

            $diskParts += "TARGET = $(Format-DiskValue $Target)"
        }

        # Cache mode
        if ($PSBoundParameters.ContainsKey('Cache')) {
            $diskParts += "CACHE = $(Format-DiskValue $Cache)"
        }

        # Read-only
        if ($ReadOnly) {
            $diskParts += "READONLY = YES"
        }

        # Build complete OpenNebula DISK vector
        $diskTemplate = "DISK = [`n    " +
                        ($diskParts -join ",`n    ") +
                        "`n]"

        # Build Manifold API request body
        $body = @{
            disk = $diskTemplate
        }

        # Build endpoint URI
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/disk"

        if ($PSCmdlet.ShouldProcess("VM ID $ID", "Attach $diskRef")) {

            Write-Verbose "Attaching disk to VM ID: $ID"
            Write-Verbose "Disk template:`n$diskTemplate"
            Write-Verbose "Request body: $($body | ConvertTo-Json -Compress)"

            try {
                $response = Invoke-CloudApiRequest `
                    -Uri $uri `
                    -Method Post `
                    -Body $body

                Write-Host "Disk attachment request accepted for VM ID $ID." -ForegroundColor Green

                Write-Verbose "The backend may still be completing the hotplug operation."

                return $response
            }
            catch {
                throw "Failed to attach disk to VM '$ID': $($_.Exception.Message)"
            }
        }
    }
}

function Remove-CloudVMDisk {
    <#
    .SYNOPSIS
        Removes a VM's disk from the Cloud Server.
    
    .DESCRIPTION
        Removes a VM's disk. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. VM ID.
    
	.PARAMETER DiskID
        Required. Disk ID.
	
	.EXAMPLE
		# Remove VM's disk  with confirmation prompt (default behavior):
        Remove-CloudVMDisk -ID 5 -DiskID 1
		Confirm
		Are you sure you want to perform this action?
		Performing the operation "Remove VM Disk" on target "VM $ID Disk $DiskID".
		[Y] Yes  [A] Yes to All  [N] No  [L] No to All  [S] Suspend  [?] Help (default is "Y"): Y

	.EXAMPLE
		# Remove a VM's disk without confirmation prompt:
	    Remove-CloudVMDisk -ID 5 -DiskID 1 -Confirm:$false
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
        [Parameter(Mandatory = $true)]
        [Alias('Disk_ID')]
        [int]$DiskID
    )
    
    process {
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/disk/${DiskID}"
        
        Invoke-CloudResourceRemoval `
            -CallerPSCmdlet $PSCmdlet `
            -ResourceType "Disk on VM" `
            -ID $ID `
            -Uri $uri `
            -GetResourceScript { Get-CloudVM -ID $ID }
    }
}

function New-CloudVMDiskImage {
    <#
    .SYNOPSIS
        Saves a VM disk as a new image.
    
    .DESCRIPTION
        Creates a new image from an existing VM disk. This is useful for creating
        backups, templates, or snapshots of VM disks. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. ID of the VM instance that owns the disk.
    
    .PARAMETER DiskID
        Required. ID of the disk to save as an image.
    
    .PARAMETER Name
        Required. Name for the new image.
    
    .PARAMETER ImageType
        Optional. Type of image to create (e.g., "OS", "DATABLOCK", "CDROM"). Default is "OS".
    
    .PARAMETER Snapshot
        Optional. Snapshot ID to use. If not specified, uses the current disk state.
    
    .EXAMPLE
        # Save disk 0 from VM 79 as a new image
        New-CloudVMDiskImage -ID 79 -DiskID 0 -Name "MyVM-Backup-2024"
        
    .EXAMPLE
        # Save a data disk as a DATABLOCK image
        New-CloudVMDiskImage -ID 79 -DiskID 2 -Name "Data-Disk-Backup" -ImageType "DATABLOCK"
        
    .EXAMPLE
        # Save from a specific snapshot
        New-CloudVMDiskImage -ID 79 -DiskID 0 -Name "MyVM-Snapshot-1" -Snapshot 1
        
    .EXAMPLE
        # Save from pipeline
        Get-CloudVMDisk -ID 79 | Where-Object { $_.disk_id -eq 0 } | 
            New-CloudVMDiskImage -Name "Boot-Disk-Backup"
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('disk_id')]
        [int]$DiskID,
        
        [Parameter(Mandatory = $true)]
        [string]$Name,
        
        [Parameter(Mandatory = $false)]
        [string]$ImageType = "OS",
        
        [Parameter(Mandatory = $false)]
        [int]$Snapshot
    )
    
    process {
        # Build the request body - only include snapshot if explicitly provided
        $body = @{
            image_type = $ImageType
            name = $Name
        }
        
        # Only add snapshot if it was explicitly specified
        if ($PSBoundParameters.ContainsKey('Snapshot')) {
            $body.snapshot = $Snapshot
        }
        
        # Convert to PSCustomObject for proper JSON serialization
        $bodyObject = [PSCustomObject]$body
        
        # Build the URI
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/disk/${DiskID}/image"
        
        Write-Verbose "Creating image from VM $ID, Disk $DiskID"
        Write-Verbose "Image name: $Name"
        Write-Verbose "Image type: $ImageType"
        Write-Verbose "Request body: $($bodyObject | ConvertTo-Json -Compress)"
        
        try {
            # Use the helper function which handles token refresh automatically
            $response = Invoke-CloudApiRequest -Uri $uri -Method Post -Body $bodyObject
            
            Write-Host "Disk image '$Name' created successfully." -ForegroundColor Green
            return $response
        }
        catch {
            Write-Error "Failed to create image from VM $ID, Disk ${DiskID}: $_"
            throw
        }
    }
}

function Update-CloudVMDiskSize {
    <#
    .SYNOPSIS
        Resizes a VM's disk
    
    .DESCRIPTION
        Resize a VM's disk. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. ID of the VM instance that owns the disk.
    
    .PARAMETER DiskID
        Required. ID of the disk.
		
    .PARAMETER Size
        Required. New size of the disk in MB.
 
    .EXAMPLE
        # Resize disk 2 on VM 79 to 40960 MB
        Update-CloudVMDiskSize -ID 79 -DiskID 2 -Size 40960
		
    .EXAMPLE
        # Resize disk 2 on VM 79 to 40960 MB without confirmation
        Update-CloudVMDiskSize -ID 79 -DiskID 2 -Size 40960 -Confirm:$false

    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('disk_id')]
        [int]$DiskID,
               
        [Parameter(Mandatory = $True)]
        [int]$Size
    )

    process {
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/disk/${DiskID}/size"
        $body = @{
            size = $Size
        }
		
        Invoke-CloudResourceUpdate `
            -CallerPSCmdlet $PSCmdlet `
            -ResourceType "VM Disk Size" `
            -ID $ID `
            -Uri $uri `
            -Body $body `
            -Action "Update" `
            -GetResourceScript { Get-CloudVMDisk -ID $ID -DiskID $DiskID }
    }
}

function Resize-CloudVMDisk {
    <#
    .SYNOPSIS
        Resizes an existing disk attached to a Cloud VM.

    .DESCRIPTION
        Resizes a VM disk using the HyperCloud Manifold API.

        By default, sends the documented Swagger request:
            PATCH /v2/cloud/instance/{instance}/disk/{disk}/size
            {"size":20480}

        Optionally supports the OpenNebula DISK template format:
            {"disk":"DISK=[IMAGE_ID=42, SIZE=20480, TARGET=vdb]"}

        Automatically handles token refresh through Invoke-CloudApiRequest.

    .PARAMETER ID
        Required. VM instance ID.

    .PARAMETER DiskID
        Required. Disk ID within the VM (e.g., 0, 1, 2).

    .PARAMETER Size
        Required. New disk size in MB.

    .PARAMETER ImageID
        Optional. Image ID used when generating a DISK template.

    .PARAMETER Target
        Optional. Target device (e.g., vdb).

    .PARAMETER UseDiskTemplate
        Sends the request body as a DISK template instead of
        the Swagger-defined numeric size property.

    .EXAMPLE
        Resize-CloudVMDisk -ID 67 -DiskID 1 -Size 20480

    .EXAMPLE
        Resize-CloudVMDisk -ID 67 -DiskID 1 -Size 20480 -Confirm:$false

    .EXAMPLE
        Resize-CloudVMDisk -ID 67 -DiskID 1 -Size 20480 `
            -ImageID 42 -Target vdb -UseDiskTemplate

    .EXAMPLE
        Resize-CloudVMDisk -ID 67 -DiskID 1 -Size 20480 -WhatIf
    #>

    [CmdletBinding(
        SupportsShouldProcess = $true,
        ConfirmImpact = 'High'
    )]
    param(
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true
        )]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [ValidateRange(0, 2147483647)]
        [int]$ID,

        [Parameter(Mandatory = $true)]
        [Alias('Disk_ID')]
        [ValidateRange(0, 2147483647)]
        [int]$DiskID,

        [Parameter(Mandatory = $true)]
        [ValidateRange(1, 2147483647)]
        [int]$Size,

        [Parameter(Mandatory = $false)]
        [ValidateRange(0, 2147483647)]
        [int]$ImageID,

        [Parameter(Mandatory = $false)]
        [ValidatePattern('^[a-zA-Z][a-zA-Z0-9]*$')]
        [string]$Target,

        [Parameter(Mandatory = $false)]
        [switch]$UseDiskTemplate
    )

    process {
        # Validate template-only parameters
        if (-not $UseDiskTemplate -and
            ($PSBoundParameters.ContainsKey('ImageID') -or
             $PSBoundParameters.ContainsKey('Target'))) {

            throw "ImageID and Target require -UseDiskTemplate."
        }

        # Build the request body
        if ($UseDiskTemplate) {

            $diskParts = @()

            if ($PSBoundParameters.ContainsKey('ImageID')) {
                $diskParts += "IMAGE_ID=$ImageID"
            }

            $diskParts += "SIZE=$Size"

            if ($PSBoundParameters.ContainsKey('Target')) {
                $diskParts += "TARGET=$Target"
            }

            $diskTemplate = "DISK=[" + ($diskParts -join ', ') + "]"

            $body = @{
                disk = $diskTemplate
            }
        }
        else {
            # Documented Swagger format
            $body = @{
                size = $Size
            }
        }

        # Build request URI
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/disk/${DiskID}/size"

        $operation = "Resize disk $DiskID to $Size MB"

        if ($PSCmdlet.ShouldProcess("VM ID $ID", $operation)) {

            Write-Verbose "VM ID: $ID"
            Write-Verbose "Disk ID: $DiskID"
            Write-Verbose "New size: $Size MB"
            Write-Verbose "Request method: PATCH"
            Write-Verbose "Request URI: $uri"
            Write-Verbose "Request body: $($body | ConvertTo-Json -Compress)"

            try {
                $response = Invoke-CloudApiRequest `
                    -Uri $uri `
                    -Method Patch `
                    -Body $body

                Write-Host "Disk resize request accepted for VM ID $ID, Disk ID $DiskID." -ForegroundColor Green

                Write-Verbose "The backend may still be processing the resize operation."

                return $response
            }
            catch {
                throw "Failed to resize disk '$DiskID' on VM '$ID': $($_.Exception.Message)"
            }
        }
    }
}

function Get-CloudVMNIC {
    <#
    .SYNOPSIS
        Gets network interfaces attached to a Cloud VM.

    .PARAMETER ID
        Required. ID of the VM instance.

    .PARAMETER NICID
        Optional. Filter by NIC ID.

    .EXAMPLE
        Get-CloudVM -ID 68 | Get-CloudVMNIC

    .EXAMPLE
        Get-CloudVMNIC -ID 68 -NICID 0
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,

        [Parameter(Mandatory = $false)]
        [Alias('NIC_ID')]
        [int]$NICID
    )

    process {
        $vm = Get-CloudVM -ID $ID
        if ($null -eq $vm) {
            Write-Error "VM with ID $ID not found"
            return
        }

        $nics = $vm.template.nic
        if ($PSBoundParameters.ContainsKey('NICID')) {
            $nics = $nics | Where-Object { $_.nic_id -eq $NICID }
        }

        foreach ($nic in $nics) {
            if ($null -ne $nic) {
                $nic | Add-Member -NotePropertyName 'VM_ID' -NotePropertyValue $ID -Force
                Write-Output $nic
            }
        }
    }
}

function New-CloudVMNIC {
    <#
    .SYNOPSIS
        Attaches a new network interface to a Cloud VM instance.

    .DESCRIPTION
        Attaches a NIC using the HyperCloud Manifold API.
        Supports network selection by ID or name, optional IP,
        MAC address, NIC model, and security groups.

    .EXAMPLE
        New-CloudVMNIC -ID 67 -NetworkName "SI-Dev" -SecurityGroupIDs "0,100"

    .EXAMPLE
        New-CloudVMNIC -ID 67 -NetworkID 2

    .EXAMPLE
        New-CloudVMNIC -ID 67 -NetworkID 2 -IP "192.168.6.50"

    .EXAMPLE
        New-CloudVMNIC -ID 67 -NetworkName "SI-Dev" -Confirm:$false
    #>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true,
                   ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,

        [Parameter(Mandatory = $false)]
        [int]$NetworkID,

        [Parameter(Mandatory = $false)]
        [string]$NetworkName,

        [Parameter(Mandatory = $false)]
        [string]$IP,

        [Parameter(Mandatory = $false)]
        [string]$Model = 'virtio',

        [Parameter(Mandatory = $false)]
        [string]$SecurityGroupIDs,

        [Parameter(Mandatory = $false)]
        [string]$MAC
    )

    process {
        $hasNetworkID = $PSBoundParameters.ContainsKey('NetworkID')
        $hasNetworkName = -not [string]::IsNullOrWhiteSpace($NetworkName)

        if ($hasNetworkID -eq $hasNetworkName) {
            throw "Specify exactly one of NetworkID or NetworkName."
        }

        if ($hasNetworkID -and $NetworkID -lt 0) {
            throw "NetworkID cannot be negative."
        }

        # Escape strings for OpenNebula template syntax
        function Format-NICValue {
            param([string]$Value)

            if ($Value -match '[\r\n]') {
                throw "NIC attribute values cannot contain newlines."
            }

            $Value = $Value.Replace('\', '\\').Replace('"', '\"')
            return '"' + $Value + '"'
        }

        # Construct NIC vector attributes
        $nicParts = @()

        if ($hasNetworkID) {
            $nicParts += "NETWORK_ID = $NetworkID"
            $networkRef = "Network ID $NetworkID"
        }
        else {
            $nicParts += "NETWORK = $(Format-NICValue $NetworkName)"
            $networkRef = "Network '$NetworkName'"
        }

        if (-not [string]::IsNullOrWhiteSpace($Model)) {
            $nicParts += "MODEL = $(Format-NICValue $Model)"
        }

        if ($PSBoundParameters.ContainsKey('IP') -and $IP) {
            $nicParts += "IP = $(Format-NICValue $IP)"
        }

        if ($PSBoundParameters.ContainsKey('MAC') -and $MAC) {
            $nicParts += "MAC = $(Format-NICValue $MAC)"
        }

        if ($PSBoundParameters.ContainsKey('SecurityGroupIDs') -and
            $SecurityGroupIDs) {

            if ($SecurityGroupIDs -notmatch '^\s*\d+(\s*,\s*\d+)*\s*$') {
                throw "SecurityGroupIDs must be comma-separated numeric IDs."
            }

            $nicParts += "SECURITY_GROUPS = $(Format-NICValue $SecurityGroupIDs)"
        }

        # OpenNebula requires a NIC vector attribute
        $nicTemplate = "NIC = [`n    " +
                       ($nicParts -join ",`n    ") +
                       "`n]"

        # Manifold REST API expects JSON with a nic string
        $body = @{
            nic = $nicTemplate
        }

        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/nic"

        if ($PSCmdlet.ShouldProcess("VM ID $ID", "Attach NIC to $networkRef")) {

            Write-Verbose "Attaching NIC to VM ID: $ID"
            Write-Verbose "NIC template:`n$nicTemplate"
            Write-Verbose "Request body: $($body | ConvertTo-Json -Compress)"

            try {
                $response = Invoke-CloudApiRequest `
                    -Uri $uri `
                    -Method Post `
                    -Body $body

                Write-Host "NIC attached successfully to VM ID $ID." -ForegroundColor Green

                return $response
            }
            catch {
                throw "Failed to attach NIC to VM '$ID': $($_.Exception.Message)"
            }
        }
    }
}

function Remove-CloudVMNIC {
    <#
    .SYNOPSIS
        Removes a VM's NIC from the Cloud Server.
    
    .DESCRIPTION
        Removes a VM's NIC. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. VM ID.
    
	.PARAMETER NICID
        Required. NIC ID.
	
	.EXAMPLE
		# Remove VM's NIC  with confirmation prompt (default behavior):
        Remove-CloudVMNIC -ID 5 -NICID 1
		Confirm
		Are you sure you want to perform this action?
		Performing the operation "Remove VM NIC" on target "VM $ID NIC $NICID".
		[Y] Yes  [A] Yes to All  [N] No  [L] No to All  [S] Suspend  [?] Help (default is "Y"): Y

	.EXAMPLE
		# Remove a VM's NIC without confirmation prompt:
	    Remove-CloudVMNIC -ID 5 -NICID 1 -Confirm:$false
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
        [Parameter(Mandatory = $true)]
        [Alias('NIC_ID')]
        [int]$NICID
    )
    
    process {
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/nic/${NICID}"
        
        Invoke-CloudResourceRemoval `
            -CallerPSCmdlet $PSCmdlet `
            -ResourceType "NIC on VM" `
            -ID $ID `
            -Uri $uri `
            -GetResourceScript { Get-CloudVM -ID $ID }
    }
}

function New-CloudVMSnapshot {
    <#
    .SYNOPSIS
        Creates a new snapshot of an instance in the Cloud Server.
    
    .DESCRIPTION
        Creates a snapshot of an instance. Automatically handles token refresh.
    
    .PARAMETER Name
        Required. New name of the snapshot
        
    .PARAMETER ID
        Required. ID of the VM
            
    .EXAMPLE
        New-CloudVMSnapshot -Name "SnapshotName" -ID 5 
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,
        
        [Parameter(Mandatory = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID
    )
        
    $snapshot = @{
        snapshot = $Name
    }
    
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/snapshot"
       
    $response = Invoke-CloudApiRequest -Uri $uri -Method POST -Body $snapshot
    
    return $response
}

function Get-CloudVMTemplateDetail {
    <#
    .SYNOPSIS
        Gets virtual machine template details from the Cloud Server.
    
    .DESCRIPTION
        Retrieves and parses the VM template details. Automatically handles token refresh.
    

	.PARAMETER ID
        Required. Filter by VM ID.
    
    .EXAMPLE
        Get-CloudVMTemplateDetail -ID 68
        
    .EXAMPLE
        Get-CloudVM -ID 68 | Get-CloudVMTemplateDetail

    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true, ValueFromPipeline=$true, ValueFromPipelineByPropertyName=$true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID
		       
        #[Parameter(Mandatory = $false)]
        #[int]$ID
    )
    
    # Build the URI - adjust this to match your actual API endpoint
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance"
    
    # Use the helper function which handles token refresh automatically
    $response = Invoke-CloudApiRequest -Uri $uri -Method Get
    
    # Extract instances from the response
    $vms = $response.instances
    
    # Filter by name if specified
    if ($Name) {
        $vms = $vms | Where-Object { $_.name -like "*$Name*" }
    }
    
	# Filter by ID if specified - use PSBoundParameters to check if parameter was provided
    elseif ($PSBoundParameters.ContainsKey('ID')) {
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}"
    
		# Use the helper function which handles token refresh automatically
		$response = Invoke-CloudApiRequest -Uri $uri -Method Get
		$vm = $response.instance
		#if ($Extended) {

				$vm | Add-Member -NotePropertyName 'parsed_template' -NotePropertyValue (Parse-CloudVMTemplateText -TemplateText $vm.template_text) -Force
				$vms = ($vm | Select-Object -ExpandProperty parsed_template)



		#$vms = $vms | Where-Object { ($_.id -eq $ID) -and ($null -ne $_.id) }
    #}

    
    return $vms
	}
}

function Get-CloudVMSnapshot {
    <#
    .SYNOPSIS
        Gets virtual machine's snapshots from the Cloud Server.
    
    .DESCRIPTION
        Retrieves and parses the VM template details. Automatically handles token refresh.
    
	.PARAMETER ID
        Required. Filter by VM ID.
		
	.PARAMETER SnapshotID
        Optional. Filter by snapshot ID.
    
    .EXAMPLE
        Get-CloudVMSnapshot -ID 68
	
	.EXAMPLE
        Get-CloudVMSnapshot -ID 68 -SnapshotID 0
        
    .EXAMPLE
        Get-CloudVM -ID 68 | Get-CloudVMSnapshot

    #>

    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true, ValueFromPipeline=$true, ValueFromPipelineByPropertyName=$true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory=$false)]
        [Alias('Snapshot_ID')]
        [int]$SnapshotID
    )
    
     process {
        $vm = Get-CloudVM -Id $Id
        
        if ($null -eq $vm) {
            Write-Error "VM with ID $Id not found"
            return
        }
        
        # Parse snapshots from template_text
        $snapshots = Parse-CloudVMTemplateText -TemplateText $vm.template_text -Section 'SNAPSHOT'
        
        if ($null -eq $snapshots) {
            Write-Warning "No snapshots found for VM ID $Id"
            return
        }
        
        # Ensure array
        if ($snapshots -isnot [array]) {
            $snapshots = @($snapshots)
        }
        
        # Add the VM ID to each snapshot object for pipeline support
        foreach ($snapshot in $snapshots) {
            $snapshot | Add-Member -NotePropertyName 'VMID' -NotePropertyValue $Id -Force
        }
        
        # Filter by SnapshotId if provided
        if ($PSBoundParameters.ContainsKey('SnapshotId')) {
            $snapshots = $snapshots | Where-Object { $_.SNAPSHOT_ID -eq $SnapshotId }
            
            if ($null -eq $snapshots -or $snapshots.Count -eq 0) {
                Write-Warning "Snapshot ID $SnapshotId not found for VM ID $Id"
                return
            }
        }
        
        return $snapshots
    }
}

function Remove-CloudVMSnapshot {
    <#
    .SYNOPSIS
        Removes a VM snapshot from the Cloud Server.
    
    .DESCRIPTION
        Removes a VM snapshot. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. VMID.
    
	 .PARAMETER SnapshotID
        Required. Snapshot ID.
	
	.EXAMPLE
		Remove snapshot with confirmation prompt (default behavior):
        Remove-CloudVMSnapshot -ID 3 -SnapshotID 1
		Confirm
		Are you sure you want to perform this action?
		Performing the operation "Remove Snapshot" on target "Image ID 3 (MyImage)".
		[Y] Yes  [A] Yes to All  [N] No  [L] No to All  [S] Suspend  [?] Help (default is "Y"): Y
		
	.EXAMPLE
		Remove snapshot with confirmation prompt (default behavior) passing through the VM ID and snapshot ID:
        Get-CloudVMSnapshot -ID 3 -SnapshotID 1 | Remove-CloudVMSnapshot

	.EXAMPLE
		Remove snapshot without confirmation prompt:
	    Remove-CloudVMSnapshot -ID 3 -SnapshotID 1 -Confirm:$false
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
		[Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Snapshot_ID')]
        [int]$SnapshotID
    )
    
    process {
        # Get the snapshot details for confirmation message
        try {
            $snapshot = Get-CloudVMSnapshot -ID $ID -SnapshotID $SnapshotID
        }
        catch {
            Write-Warning "VM with ID $ID not found."
            return
        }
        
        if (-not $snapshot) {
            Write-Warning "Snapshot with ID $SnapshotID not found."
            return
        }
        
        $snapshotName = if ($snapshot.name) { $snapshot.name } else { "Unnamed" }
        
        # Confirm before deletion
        if ($PSCmdlet.ShouldProcess("VM: $ID Snapshot: $SnapshotID Name: $SnapshotName", "Remove VM Snapshot")) {
            
            $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/snapshot/${SnapshotID}"
            
            Write-Verbose "Removing snapshot ID ${SnapshotID}: $snapshotName"
            
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method Delete
                Write-Host "Snapshot $SnapshotID removed successfully." -ForegroundColor Green
                return $response
            }
            catch {
                # Check for specific error messages
                if ($_.Exception.Message -match "not found|does not exist") {
                    Write-Warning "Snapshot $SnapshotID not found or already deleted."
                    return
                }
                else {
                    # Re-throw other errors
                    throw
                }
            }
        }
    }
}

function Restore-CloudVMSnapshot {
    <#
    .SYNOPSIS
        Reverts a VM snapshot from the Cloud Server.
    
    .DESCRIPTION
        Reverts a VM snapshot. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. VMID.
    
	 .PARAMETER SnapshotID
        Required. Snapshot ID.
	
	.EXAMPLE
		Revert snapshot with confirmation prompt (default behavior):
        Restore-CloudVMSnapshot -ID 3 -SnapshotID 1
		Confirm
		Are you sure you want to perform this action?
		Performing the operation "Revert Snapshot" on target "Image ID 3 (MyImage)".
		[Y] Yes  [A] Yes to All  [N] No  [L] No to All  [S] Suspend  [?] Help (default is "Y"): Y
		
	.EXAMPLE
		Revert snapshot with confirmation prompt (default behavior) passing through the VM ID and snapshot ID:
        Get-CloudVMSnapshot -ID 3 -SnapshotID 1 | Restore-CloudVMSnapshot

	.EXAMPLE
		Revert snapshot without confirmation prompt:
	    Restore-CloudVMSnapshot -ID 3 -SnapshotID 1 -Confirm:$false
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
		[Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Snapshot_ID')]
        [int]$SnapshotID
    )
    
    process {
        # Get the snapshot details for confirmation message
        try {
            $snapshot = Get-CloudVMSnapshot -ID $ID -SnapshotID $SnapshotID
        }
        catch {
            Write-Warning "VM with ID $ID not found."
            return
        }
        
        if (-not $snapshot) {
            Write-Warning "Snapshot with ID $SnapshotID not found."
            return
        }
        
        $snapshotName = if ($snapshot.name) { $snapshot.name } else { "Unnamed" }
        
        # Confirm before deletion
        if ($PSCmdlet.ShouldProcess("VM: $ID Snapshot: $SnapshotID Name: $SnapshotName", "Revert VM Snapshot")) {
            
            $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/snapshot/${SnapshotID}/revert"
            
            Write-Verbose "Removing snapshot ID ${SnapshotID}: $snapshotName"
            
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method Patch
                Write-Host "Snapshot $SnapshotID Reverted successfully." -ForegroundColor Green
                return $response
            }
            catch {
                # Check for specific error messages
                if ($_.Exception.Message -match "not found|does not exist") {
                    Write-Warning "Snapshot $SnapshotID not found or already deleted."
                    return
                }
                else {
                    # Re-throw other errors
                    throw
                }
            }
        }
    }
}

function Move-CloudVM {
    <#
    .SYNOPSIS
        Moves/migrates a VM to a different host in the Cloud Server.
    
    .DESCRIPTION
        Migrates a VM to a different host. Supports both live and offline migration.
        Automatically handles token refresh.
    
    .PARAMETER ID
        Required. ID of the VM to migrate.
    
    .PARAMETER DestinationHostID
        Required. The ID of the destination host.
    
    .PARAMETER Live
        Optional. Boolean value controlling live migration. Default is $true.
        Use -Live $false for offline migration. Move-CloudVM3 and Move-CloudVM4
        instead accept a Live switch and default to offline migration.
    
    .PARAMETER EnforceCapacity
        Optional. Enforce capacity checks. Default is $true.
    
    .EXAMPLE
        Live migrate a VM to host 5:
        Move-CloudVM -ID 68 -DestinationHostID 5
    
    .EXAMPLE
        Offline migrate a VM:
        Move-CloudVM -ID 68 -DestinationHostID 5 -Live $false
    
    .EXAMPLE
        Migrate without confirmation prompt:
        Move-CloudVM -ID 68 -DestinationHostID 5 -Confirm:$false
    
    .EXAMPLE
        Pipeline example:
        Get-CloudVM -ID 68 | Move-CloudVM -DestinationHostID 5
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory = $true)]
        [Alias('HostID', 'DestHost')]
        [int]$DestinationHostID,
        
        [Parameter(Mandatory = $false)]
        [bool]$Live = $true,
        
        [Parameter(Mandatory = $false)]
        [bool]$EnforceCapacity = $true
    )
    
    process {
        # Get the VM details for confirmation message
        try {
            $vm = Get-CloudVM -ID $ID
        }
        catch {
            Write-Warning "VM with ID $ID not found."
            return
        }
        
        if (-not $vm) {
            Write-Warning "VM with ID $ID not found."
            return
        }
        
        $vmName = if ($vm.name) { $vm.name } else { "Unnamed" }
        $migrationType = if ($Live) { "live migration" } else { "offline migration" }
        
        # Confirm before migration
        if ($PSCmdlet.ShouldProcess("VM ID: $ID ($vmName) to Host ID: $DestinationHostID", "Perform $migrationType")) {
            
            $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/move"
            
            # Determine the migration_type value based on Live parameter
            # Try "live" for live migrations, "poweroff" for offline
            $migrationTypeValue = if ($Live) { "live" } else { "poweroff" }
            
            # Build the request body
            $body = @{
                enforce_capacity = $EnforceCapacity
                host = $DestinationHostID
                live_migrate = $Live
                migration_type = $migrationTypeValue
            }
            write-host $body
            Write-Verbose "Migrating VM ID ${ID} ($vmName) to Host ID ${DestinationHostID} (Live: $Live)"
            Write-Verbose "Request body: $($body | ConvertTo-Json -Compress)"
            
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method Patch -Body $body
                
                if ($Live) {
                    Write-Host "VM $ID ($vmName) is being live migrated to Host $DestinationHostID." -ForegroundColor Green
                } else {
                    Write-Host "VM $ID ($vmName) is being migrated to Host $DestinationHostID." -ForegroundColor Green
                }
                
                return $response
            }
            catch {
                # Check for specific error messages
                if ($_.Exception.Message -match "not found|does not exist") {
                    Write-Warning "VM $ID or Host $DestinationHostID not found."
                    return
                }
                elseif ($_.Exception.Message -match "capacity|resource") {
                    Write-Warning "Insufficient capacity on Host $DestinationHostID or migration failed."
                    throw
                }
                elseif ($_.Exception.Message -match "MigrationType values") {
                    Write-Warning "Invalid migration type. The API may not support the specified migration method."
                    Write-Verbose "Tried migration_type: $migrationTypeValue"
                    throw
                }
                else {
                    # Re-throw other errors
                    throw
                }
            }
        }
    }
}

function Update-CloudInstanceOwner {
    <#
    .SYNOPSIS
        Updates the ownership of an instance in the Cloud Server.
    
    .DESCRIPTION
        Changes the user and/or group ownership of an instance. Prompts for confirmation.
    
    .PARAMETER ID
        Required. ID of the instance.
    
    .PARAMETER UserID
        Required. ID of the user to own the instance.
        
    .PARAMETER GroupID
        Optional. ID of the group to own the instance.
        
    .EXAMPLE
        Update-CloudInstanceOwner -ID 5 -UserID 2
        
    .EXAMPLE
        Update-CloudInstanceOwner -ID 5 -UserID 2 -GroupID 100
        
    .EXAMPLE
        Update-CloudInstanceOwner -ID 5 -UserID 2 -Confirm:$false
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory = $true)]
        [Alias('User')]
        [int]$UserID,
                
        [Parameter(Mandatory = $false)]
        [Alias('Group')]
        [int]$GroupID
    )
    
    process {
        # Build the update body
        $body = [PSCustomObject]@{
            user = $UserID
        }
        
        if ($PSBoundParameters.ContainsKey('GroupID')) {
            $body | Add-Member -NotePropertyName 'group' -NotePropertyValue $GroupID
        }
        
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/ownership"
        
        # Build action description for confirmation
        $actionParts = @("Change owner to User ID $UserID")
        if ($PSBoundParameters.ContainsKey('GroupID')) {
            $actionParts += "Group ID $GroupID"
        }
        $actionDescription = $actionParts -join " and "
        
        # Use the helper function
        Invoke-CloudResourceUpdate `
            -CallerPSCmdlet $PSCmdlet `
            -ResourceType "Instance" `
            -ID $ID `
            -Uri $uri `
            -Body $body `
            -Action $actionDescription `
            -GetResourceScript { Get-CloudInstance -ID $ID } `
            -SuccessMessage "Instance $ID ownership updated successfully."
    }
}

function Update-CloudInstancePermissions {
    <#
    .SYNOPSIS
        Updates the permissions of an instance in the Cloud Server.
    
    .DESCRIPTION
        Changes the permission of an instance. Prompts for confirmation.
    
    .PARAMETER ID
        Required. ID of the instance.
    
    .PARAMETER OwnerUse
        Optional. True or false, enable OwnerUse	

    .PARAMETER OwnerManage
        Optional. True or false, enable OwnerManage

    .PARAMETER OwnerAdmin
        Optional. True or false, enable OwnerAdmin

    .PARAMETER GroupUse
        Optional. True or false, enable GroupUse
		
    .PARAMETER GroupManage
        Optional. True or false, enable GroupManage
		
    .PARAMETER GroupAdmin
        Optional. True or false, enable GroupAdmin
		
    .PARAMETER OtherUse
        Optional. True or false, enable OtherUse
		
    .PARAMETER OtherManage
        Optional. True or false, enable OtherManage
		
    .PARAMETER OtherAdmin
        Optional. True or false, enable OtherManage
        
    .EXAMPLE
        # Give group users permission to use the instance
        Update-CloudInstancePermissions -ID 35 -GroupUse $true
		
    .EXAMPLE
        # Deny group admin permission to the instance
        Update-CloudInstancePermissions -ID 35 -GroupAdmin $false
        
    .EXAMPLE
        # Set multiple permissions at once
        Update-CloudInstancePermissions -ID 35 -GroupUse $true -GroupManage $true -OtherUse $true
    #>

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory = $false)]
        [bool]$OwnerUse,
        
        [Parameter(Mandatory = $false)]
        [bool]$OwnerManage,
        
        [Parameter(Mandatory = $false)]
        [bool]$OwnerAdmin,
        
        [Parameter(Mandatory = $false)]
        [bool]$GroupUse,
        
        [Parameter(Mandatory = $false)]
        [bool]$GroupManage,
        
        [Parameter(Mandatory = $false)]
        [bool]$GroupAdmin,
        
        [Parameter(Mandatory = $false)]
        [bool]$OtherUse,
        
        [Parameter(Mandatory = $false)]
        [bool]$OtherManage,
        
        [Parameter(Mandatory = $false)]
        [bool]$OtherAdmin
    )
    
    process {
        # Build the permissions object structure as shown in the API spec
        $permissions = @{}
        
        if ($PSBoundParameters.ContainsKey('OwnerUse')) { $permissions['owner_use'] = $OwnerUse }
        if ($PSBoundParameters.ContainsKey('OwnerManage')) { $permissions['owner_manage'] = $OwnerManage }
        if ($PSBoundParameters.ContainsKey('OwnerAdmin')) { $permissions['owner_admin'] = $OwnerAdmin }
        
        if ($PSBoundParameters.ContainsKey('GroupUse')) { $permissions['group_use'] = $GroupUse }
        if ($PSBoundParameters.ContainsKey('GroupManage')) { $permissions['group_manage'] = $GroupManage }
        if ($PSBoundParameters.ContainsKey('GroupAdmin')) { $permissions['group_admin'] = $GroupAdmin }
        
        if ($PSBoundParameters.ContainsKey('OtherUse')) { $permissions['other_use'] = $OtherUse }
        if ($PSBoundParameters.ContainsKey('OtherManage')) { $permissions['other_manage'] = $OtherManage }
        if ($PSBoundParameters.ContainsKey('OtherAdmin')) { $permissions['other_admin'] = $OtherAdmin }
        
        # Create the body with the permissions nested structure
        $body = @{
            permissions = $permissions
        }
        
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/permissions"
        
        Invoke-CloudResourceUpdate `
            -CallerPSCmdlet $PSCmdlet `
            -ResourceType "Instance" `
            -ID $ID `
            -Uri $uri `
            -Body $body `
            -Action "Update permissions" `
            -GetResourceScript { Get-CloudInstance -ID $ID }
    }
}

function Update-CloudInstanceGroupOwner {
    <#
    .SYNOPSIS
        Updates the ownership of an instance group in the Cloud Server.
    
    .DESCRIPTION
        Changes the user and/or group ownership of an instance group. Prompts for confirmation.
    
    .PARAMETER ID
        Required. ID of the instance group.
    
    .PARAMETER UserID
        Required. ID of the user to own the instance group.
        
    .PARAMETER GroupID
        Optional. ID of the group to own the instance group.
        
    .EXAMPLE
        Update-CloudInstanceOwner -ID 5 -UserID 2
        
    .EXAMPLE
        Update-CloudInstanceOwner -ID 5 -UserID 2 -GroupID 100
        
    .EXAMPLE
        Update-CloudInstanceOwner -ID 5 -UserID 2 -Confirm:$false
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('VMGroupID', 'InstanceGroupID')]
        [int]$ID,
        
        [Parameter(Mandatory = $true)]
        [Alias('User')]
        [int]$UserID,
                
        [Parameter(Mandatory = $false)]
        [Alias('Group')]
        [int]$GroupID
    )
    
    process {
        # Build the update body
        $body = [PSCustomObject]@{
            user = $UserID
        }
        
        if ($PSBoundParameters.ContainsKey('GroupID')) {
            $body | Add-Member -NotePropertyName 'group' -NotePropertyValue $GroupID
        }
        
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance-group/${ID}/ownership"
        
        # Build action description for confirmation
        $actionParts = @("Change owner to User ID $UserID")
        if ($PSBoundParameters.ContainsKey('GroupID')) {
            $actionParts += "Group ID $GroupID"
        }
        $actionDescription = $actionParts -join " and "
        
        # Use the helper function
        Invoke-CloudResourceUpdate `
            -CallerPSCmdlet $PSCmdlet `
            -ResourceType "Instance Group" `
            -ID $ID `
            -Uri $uri `
            -Body $body `
            -Action $actionDescription `
            -GetResourceScript { Get-CloudInstanceGroup -ID $ID } `
            -SuccessMessage "Instance Group $ID ownership updated successfully."
    }
}

function Update-CloudInstanceGroupPermissions {
    <#
    .SYNOPSIS
        Updates the permissions of an instance group in the Cloud Server.
    
    .DESCRIPTION
        Changes the permission of an instance group. Prompts for confirmation.
    
    .PARAMETER ID
        Required. ID of the instance group.
    
    .PARAMETER OwnerUse
        Optional. True or false, enable OwnerUse	

    .PARAMETER OwnerManage
        Optional. True or false, enable OwnerManage

    .PARAMETER OwnerAdmin
        Optional. True or false, enable OwnerAdmin

    .PARAMETER GroupUse
        Optional. True or false, enable GroupUse
		
    .PARAMETER GroupManage
        Optional. True or false, enable GroupManage
		
    .PARAMETER GroupAdmin
        Optional. True or false, enable GroupAdmin
		
    .PARAMETER OtherUse
        Optional. True or false, enable OtherUse
		
    .PARAMETER OtherManage
        Optional. True or false, enable OtherManage
		
    .PARAMETER OtherAdmin
        Optional. True or false, enable OtherManage
        
    .EXAMPLE
        # Give group users permission to use the instance
        Update-CloudInstancePermissions -ID 35 -GroupUse $true
		
    .EXAMPLE
        # Deny group admin permission to the instance
        Update-CloudInstancePermissions -ID 35 -GroupAdmin $false
        
    .EXAMPLE
        # Set multiple permissions at once
        Update-CloudInstancePermissions -ID 35 -GroupUse $true -GroupManage $true -OtherUse $true
    #>

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('VMGroupID', 'InstanceGroupID')]
        [int]$ID,
        
        [Parameter(Mandatory = $false)]
        [bool]$OwnerUse,
        
        [Parameter(Mandatory = $false)]
        [bool]$OwnerManage,
        
        [Parameter(Mandatory = $false)]
        [bool]$OwnerAdmin,
        
        [Parameter(Mandatory = $false)]
        [bool]$GroupUse,
        
        [Parameter(Mandatory = $false)]
        [bool]$GroupManage,
        
        [Parameter(Mandatory = $false)]
        [bool]$GroupAdmin,
        
        [Parameter(Mandatory = $false)]
        [bool]$OtherUse,
        
        [Parameter(Mandatory = $false)]
        [bool]$OtherManage,
        
        [Parameter(Mandatory = $false)]
        [bool]$OtherAdmin
    )
    
    process {
        # Build the permissions object structure as shown in the API spec
        $permissions = @{}
        
        if ($PSBoundParameters.ContainsKey('OwnerUse')) { $permissions['owner_use'] = $OwnerUse }
        if ($PSBoundParameters.ContainsKey('OwnerManage')) { $permissions['owner_manage'] = $OwnerManage }
        if ($PSBoundParameters.ContainsKey('OwnerAdmin')) { $permissions['owner_admin'] = $OwnerAdmin }
        
        if ($PSBoundParameters.ContainsKey('GroupUse')) { $permissions['group_use'] = $GroupUse }
        if ($PSBoundParameters.ContainsKey('GroupManage')) { $permissions['group_manage'] = $GroupManage }
        if ($PSBoundParameters.ContainsKey('GroupAdmin')) { $permissions['group_admin'] = $GroupAdmin }
        
        if ($PSBoundParameters.ContainsKey('OtherUse')) { $permissions['other_use'] = $OtherUse }
        if ($PSBoundParameters.ContainsKey('OtherManage')) { $permissions['other_manage'] = $OtherManage }
        if ($PSBoundParameters.ContainsKey('OtherAdmin')) { $permissions['other_admin'] = $OtherAdmin }
        
        # Create the body with the permissions nested structure
        $body = @{
            permissions = $permissions
        }
        
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance-group/${ID}/permissions"
        
        Invoke-CloudResourceUpdate `
            -CallerPSCmdlet $PSCmdlet `
            -ResourceType "Instance Group" `
            -ID $ID `
            -Uri $uri `
            -Body $body `
            -Action "Update permissions" `
            -GetResourceScript { Get-CloudInstance -ID $ID }
    }
}

function Lock-CloudInstanceGroup {
    <#
    .SYNOPSIS
        Lock an instance group in the Cloud Server.
    
    .DESCRIPTION
        Lock an instance group. Automatically handles token refresh.
       
    .PARAMETER ID
        ID of the instance group

    .PARAMETER Level
        Lock level (USE, MANAGE, ADMIN, ALL)

    .PARAMETER Test
        When set, performs a test lock instead of a real one.

    .EXAMPLE
        Lock-CloudInstanceGroup -ID 5 -Level ADMIN

    .EXAMPLE
        Lock-CloudInstanceGroup -ID 5 -Level USE -Test

    #>
    
    [CmdletBinding()]
    param(
        
        [Parameter(Mandatory = $true)]
        [Alias('VMGroupID', 'InstanceGroupID')]
        [int]$ID,
		
        [Parameter(Mandatory = $true)]
        [ValidateSet('USE','MANAGE','ADMIN','ALL')]
        [string]$Level,
		
		[switch]$Test
    )

    $lockdata = @{
        level = $Level
		test  = [bool]$Test
    }
    
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance-group/${ID}/lock"
    $response = Invoke-CloudApiRequest -Uri $uri -Method Patch -Body $lockdata
    return $response
}

function Unlock-CloudInstanceGroup {
    <#
    .SYNOPSIS
        Unlock an instance group in the Cloud Server.
		
    .DESCRIPTION
        Unlock an instance group. Automatically handles token refresh.
       
    .PARAMETER ID
        ID of the instance group

    .EXAMPLE
        Unlock-CloudInstanceGroup -ID 5
    #>
    
    [CmdletBinding()]
    param(
        
        [Parameter(Mandatory = $true)]
        [Alias('VMGroupID', 'InstanceGroupID')]
        [int]$ID		

    )
   
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance-group/${ID}/unlock"
    $response = Invoke-CloudApiRequest -Uri $uri -Method Patch
    return $response
}

function Remove-CloudVM {
    <#
    .SYNOPSIS
        Delete a VM from the Cloud Server.
    
    .DESCRIPTION
        Deletes the specified VM. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. The ID of the VM to be deleted.
    
    .EXAMPLE
        Remove-CloudVM -ID 561
        
    .EXAMPLE
        Remove-CloudVM -ID 561 -Confirm:$false
        
    .EXAMPLE
        # Preview deletion without actually removing
        Remove-CloudVM -ID 561 -WhatIf
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory=$true, ValueFromPipelineByPropertyName=$true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID
    )
    
    process {
        # Get the VM details for confirmation message
        try {
            $VM = Get-CloudVM -ID $ID
        }
        catch {
            Write-Warning "VM with ID $ID not found."
            return
        }
        
        if (-not $VM) {
            Write-Warning "VM with ID $ID not found."
            return
        }
        $body = @{
            action = "terminate-hard"
        }
		
        $VMName = if ($VM.name) { $VM.name } else { "Unnamed" }
        
        # Confirm before deletion
        if ($PSCmdlet.ShouldProcess("VM ID $ID ($VMName)", "Remove VM")) {
            
            $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/action"
            
            Write-Verbose "Removing VM ID ${ID}: $VMName"
            
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method PATCH -body $body
                Write-Host "VM $ID removed successfully." -ForegroundColor Green
                return $response
            }
            catch {
                # Check for specific error messages
                if ($_.Exception.Message -match "not found|does not exist") {
                    Write-Warning "VM $ID not found or already deleted."
                    return
                }
                else {
                    # Re-throw other errors
                    throw
                }
            }
        }
    }
}

function Restart-CloudVM {
    <#
    .SYNOPSIS
        Restarts a VM from the Cloud Server.
    
    .DESCRIPTION
        Restarts the specified VM. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. The ID of the VM to be restarted.
		
    .PARAMETER Force
        Optional. If this flag is present, forces the reboot. Defaults to a graceful reboot
		
    .EXAMPLE
        Restart-CloudVM -ID 561
        
    .EXAMPLE
        Restart-CloudVM -ID 561 -Confirm:$false

    .EXAMPLE
        Restart-CloudVM -ID 561 -Force
        
    .EXAMPLE
        Restart-CloudVM -ID 561 -WhatIf
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory=$true, ValueFromPipelineByPropertyName=$true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
		[Parameter(Mandatory=$false)]
        [switch]$Force
    )
    
    process {
        # Get the VM details for confirmation message
        try {
            $VM = Get-CloudVM -ID $ID
        }
        catch {
            Write-Warning "VM with ID $ID not found."
            return
        }
        
        if (-not $VM) {
            Write-Warning "VM with ID $ID not found."
            return
        }
		
	if ($force){
        $body = @{
            action = "reboot-hard"
        }
	}
	
	else{
        $body = @{
            action = "reboot"
        }
	}
	
        $VMName = if ($VM.name) { $VM.name } else { "Unnamed" }
        
        # Confirm before deletion
        if ($PSCmdlet.ShouldProcess("VM ID $ID ($VMName)", "Restart VM")) {
            
            $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/action"
            
            Write-Verbose "Rebooting VM ID ${ID}: $VMName"
            
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method PATCH -body $body
                Write-Host "VM $ID retarted successfully." -ForegroundColor Green
                return $response
            }
            catch {
                # Check for specific error messages
                if ($_.Exception.Message -match "not found|does not exist") {
                    Write-Warning "VM $ID not found"
                    return
                }
                else {
                    # Re-throw other errors
                    throw
                }
            }
        }
    }
}

function Stop-CloudVM {
    <#
    .SYNOPSIS
        Stops a VM from the Cloud Server.
    
    .DESCRIPTION
        Stops the specified VM. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. The ID of the VM to be stoped.
		
    .PARAMETER Undeploy
        Optional. If -Undeploy is specified, stops and undeploys the VM (frees resources)

    .EXAMPLE
		# Stop VM 561
        Stop-CloudVM -ID 561
        
    .EXAMPLE
		# Power off the VM without confirmation
        Stop-CloudVM -ID 561 -Confirm:$false

    .EXAMPLE
		# Simulates what would happen if you stop it
        Stop-CloudVM -ID 561 -WhatIf
		
		.EXAMPLE
		# Stop and undeploy the VM
        Stop-CloudVM -ID 561 -Undeploy
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory=$true, ValueFromPipelineByPropertyName=$true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
		[Parameter(Mandatory=$false)]
        [switch]$Undeploy
		
    )
    
    process {
        # Get the VM details for confirmation message
        try {
            $VM = Get-CloudVM -ID $ID
        }
        catch {
            Write-Warning "VM with ID $ID not found."
            return
        }
        
        if (-not $VM) {
            Write-Warning "VM with ID $ID not found."
            return
        }
		
		if ($Undeploy){
        $body = @{
            action = "stop"
			}
		}
		else {
		    $body = @{
            action = "poweroff"
			}
		}


        $VMName = if ($VM.name) { $VM.name } else { "Unnamed" }
        
        # Confirm before deletion
        if ($PSCmdlet.ShouldProcess("VM ID $ID ($VMName)", "Stop VM")) {
            
            $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/action"
            
            Write-Verbose "Stopping VM ID ${ID}: $VMName"
            
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method PATCH -body $body
                Write-Host "VM $ID stopped successfully." -ForegroundColor Green
                return $response
            }
            catch {
                # Check for specific error messages
                if ($_.Exception.Message -match "not found|does not exist") {
                    Write-Warning "VM $ID not found"
                    return
                }
                else {
                    # Re-throw other errors
                    throw
                }
            }
        }
    }
}

function Start-CloudVM {
    <#
    .SYNOPSIS
        Starts a VM from the Cloud Server.
    
    .DESCRIPTION
        Starts the specified VM. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. The ID of the VM to be started.

	.PARAMTER Recover
		Optional. Add the -Recover flag to attempt to recover the VM

    .EXAMPLE
        Start-CloudVM -ID 561
        
    .EXAMPLE
        Start-CloudVM -ID 561 -Confirm:$false

    .EXAMPLE
        Start-CloudVM -ID 561 -WhatIf
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory=$true, ValueFromPipelineByPropertyName=$true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
		[Parameter(Mandatory=$false)]
        [switch]$Recover
		
    )
    
    process {
        # Get the VM details for confirmation message
        try {
            $VM = Get-CloudVM -ID $ID
        }
        catch {
            Write-Warning "VM with ID $ID not found."
            return
        }
        
        if (-not $VM) {
            Write-Warning "VM with ID $ID not found."
            return
        }
		if($Recover) {
		$body = @{
			action = "recover"
			}
		}
		else{
		$body = @{
			action = "resume"
			}
		}
			
        $VMName = if ($VM.name) { $VM.name } else { "Unnamed" }
        
        # Confirm before deletion
        if ($PSCmdlet.ShouldProcess("VM ID $ID ($VMName)", "Start VM")) {
            
            $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/action"
            
            Write-Verbose "Starting VM ID ${ID}: $VMName"
            
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method PATCH -body $body
                Write-Host "VM $ID started successfully." -ForegroundColor Green
                return $response
            }
            catch {
                # Check for specific error messages
                if ($_.Exception.Message -match "not found|does not exist") {
                    Write-Warning "VM $ID not found"
                    return
                }
                else {
                    # Re-throw other errors
                    throw
                }
            }
        }
    }
}

function Update-CloudVMDeployment {
    <#
    .SYNOPSIS
        Updates a VM from the Cloud Server.
    
    .DESCRIPTION
        Updates the specified VM. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. The ID of the VM to be started.

    .PARAMETER HostID
        Required. The ID of the compute host.

    .EXAMPLE
        Update-CloudVMDeployment -ID 561
        
    .EXAMPLE
        Update-CloudVMDeployment -ID 561 -Confirm:$false

    .EXAMPLE
        Update-CloudVMDeployment -ID 561 -WhatIf
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory=$true, ValueFromPipelineByPropertyName=$true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
		[Parameter(Mandatory=$true, ValueFromPipelineByPropertyName=$true)]
        [int]$HostID
		
    )
    
    process {
        # Get the VM details for confirmation message
        try {
            $VM = Get-CloudVM -ID $ID
        }
        catch {
            Write-Warning "VM with ID $ID not found."
            return
        }
        
        if (-not $VM) {
            Write-Warning "VM with ID $ID not found."
            return
        }
		$body = @{
		    datastore = -1
			host = $HostID
			enforce = $true
			template = ""
		}
			
        $VMName = if ($VM.name) { $VM.name } else { "Unnamed" }
        
        # Confirm before deletion
        if ($PSCmdlet.ShouldProcess("VM ID $ID ($VMName)", "Update VM Deployment")) {
            
            $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/deploy"
            
            Write-Verbose "Updateping VM ID ${ID}: $VMName"
            
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method PATCH -body $body
				sleep 5
				$recovery = Resolve-CloudVM -ID $ID -Confirm:$false
                Write-Host "VM $ID started successfully." -ForegroundColor Green
                return $response
            }
            catch {
                # Check for specific error messages
                if ($_.Exception.Message -match "not found|does not exist") {
                    Write-Warning "VM $ID not found"
                    return
                }
                else {
                    # Re-throw other errors
                    throw
                }
            }
        }
    }
}

function Resolve-CloudVM {
    <#
    .SYNOPSIS
        Recover a VM from the Cloud Server.
    
    .DESCRIPTION
        Recover the specified VM. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. The ID of the VM to be recovered.

    .EXAMPLE
        Resolve-CloudVM -ID 561
        
    .EXAMPLE
        Resolve-CloudVM -ID 561 -Confirm:$false

    .EXAMPLE
        Resolve-CloudVM -ID 561 -WhatIf
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory=$true, ValueFromPipelineByPropertyName=$true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID
		
    )
    
    process {
        # Get the VM details for confirmation message
        try {
            $VM = Get-CloudVM -ID $ID
        }
        catch {
            Write-Warning "VM with ID $ID not found."
            return
        }
        
        if (-not $VM) {
            Write-Warning "VM with ID $ID not found."
            return
        }
		$body = @{
			operation = "success"
		}
			
        $VMName = if ($VM.name) { $VM.name } else { "Unnamed" }
        
        if ($PSCmdlet.ShouldProcess("VM ID $ID ($VMName)", "Start VM")) {
            
            $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/recover"
            
            Write-Verbose "Starting VM ID ${ID}: $VMName"
            
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method PATCH -body $body
                Write-Host "VM $ID recovered successfully." -ForegroundColor Green
                return $response
            }
            catch {
                # Check for specific error messages
                if ($_.Exception.Message -match "not found|does not exist") {
                    Write-Warning "VM $ID not found"
                    return
                }
                else {
                    # Re-throw other errors
                    throw
                }
            }
        }
    }
}

function Resize-CloudVM {
    <#
    .SYNOPSIS
        Resizes a cloud VM instance by changing its CPU, VCPU, and/or memory allocation.
    
    .DESCRIPTION
        Changes the capacity of a running or stopped VM instance. Allows modification of 
        CPU allocation, virtual CPU count, and memory size.
    
    .PARAMETER ID
        Required. The instance ID of the VM to resize.
    
    .PARAMETER CPU
        Optional. CPU allocation (e.g., 0.5, 1.0, 2.0). This is the actual CPU capacity allocation.
    
    .PARAMETER VCPU
        Optional. Number of virtual CPUs to allocate to the VM.
    
    .PARAMETER Memory
        Optional. Memory size in MB (e.g., 4096 for 4GB, 8192 for 8GB).
    
    .PARAMETER EnforceCapacity
        Optional. Whether to enforce capacity constraints. Default is $true.
    
    .EXAMPLE
        Resize-CloudVM -ID 68 -VCPU 4 -Memory 8192
        Resizes VM 68 to 4 vCPUs and 8GB memory
        
    .EXAMPLE
        Resize-CloudVM -ID 68 -CPU 0.5 -VCPU 2 -Memory 6144
        Resizes VM 68 with specific CPU allocation, 2 vCPUs, and 6GB memory
        
    .EXAMPLE
        Resize-CloudVM -ID 68 -Memory 4096 -EnforceCapacity $false
        Resizes VM 68 memory to 4GB without enforcing capacity constraints
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory = $false)]
        [decimal]$CPU,
        
        [Parameter(Mandatory = $false)]
        [int]$VCPU,
        
        [Parameter(Mandatory = $false)]
        [int]$Memory,
        
        [Parameter(Mandatory = $false)]
        [bool]$EnforceCapacity = $true
    )
    
    process {
        # Validate that at least one resize parameter is provided
        if (-not ($PSBoundParameters.ContainsKey('CPU') -or 
                  $PSBoundParameters.ContainsKey('VCPU') -or 
                  $PSBoundParameters.ContainsKey('Memory'))) {
            throw "At least one resize parameter must be specified: CPU, VCPU, or Memory"
        }
        
        # Build the template string in OpenNebula format
        $templateComponents = @()
        
        if ($PSBoundParameters.ContainsKey('CPU')) {
            $templateComponents += "CPU = $CPU"
            Write-Verbose "Setting CPU to $CPU"
        }
        
        if ($PSBoundParameters.ContainsKey('VCPU')) {
            $templateComponents += "VCPU = $VCPU"
            Write-Verbose "Setting VCPU to $VCPU"
        }
        
        if ($PSBoundParameters.ContainsKey('Memory')) {
            $templateComponents += "MEMORY = $Memory"
            Write-Verbose "Setting MEMORY to $Memory MB"
        }
        
        # Join components with newlines
        $templateString = $templateComponents -join "`n"
        
        Write-Verbose "Template string:`n$templateString"
        
        # Build the request body
        $body = @{
            enforce_capacity = $EnforceCapacity
            template = $templateString
        }
        
        Write-Verbose "Request body: $($body | ConvertTo-Json)"
        
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/size"
        
        # Build description for WhatIf/Confirm
        $changes = @()
        if ($PSBoundParameters.ContainsKey('CPU')) { $changes += "CPU=$CPU" }
        if ($PSBoundParameters.ContainsKey('VCPU')) { $changes += "VCPU=$VCPU" }
        if ($PSBoundParameters.ContainsKey('Memory')) { $changes += "Memory=$($Memory)MB" }
        $changeDescription = $changes -join ", "
        
        try {
            Invoke-CloudResourceUpdate `
                -CallerPSCmdlet $PSCmdlet `
                -ResourceType "VM" `
                -ID $ID `
                -Uri $uri `
                -Body $body `
                -Action "Resize" `
                -GetResourceScript { Get-CloudVMTemplateDetail -Id $ID | Select-Object VMID, CPU, VCPU, Memory }
            
            Write-Verbose "Successfully resized VM ID $ID"
            Write-Host "VM resized successfully." -ForegroundColor Green
        }
        catch {
            Write-Error "Failed to resize VM ID ${ID}: $_"
            throw
        }
    }
}

function Get-CloudVMMonitoring {
    <#
    .SYNOPSIS
        Gets virtual machine monitoring data from the Cloud Server.
    
    .DESCRIPTION
        Retrieves virtual machine monitoring data. Automatically handles token refresh.
    	
    .PARAMETER ID
        Required. Filter by VM ID.
    
    .PARAMETER Seconds
        Optional. Filter results to only show data from the last X seconds
    
    .PARAMETER Graph
        Optional. Display metrics with visual percentage graph for CPU
    
    .PARAMETER Min
        Optional. When using -Graph with -Seconds, show only the minimum values across the time period
    
    .PARAMETER Max
        Optional. When using -Graph with -Seconds, show only the maximum values across the time period
    
    .PARAMETER Avg
        Optional. When using -Graph with -Seconds, show only the average values across the time period
    
    .PARAMETER ExportCSV
        Optional. Path to export the monitoring data as a CSV file.
    
    .PARAMETER GB
        Display memory and disk in Gigabytes (default)
    
    .PARAMETER TB
        Display memory and disk in Terabytes
        
    .EXAMPLE
        Get-CloudVMMonitoring -ID 561
        
    .EXAMPLE
        Get-CloudVMMonitoring -ID 79 -Graph
    
    .EXAMPLE
        Get-CloudVMMonitoring -ID 79 -Seconds 300
        
    .EXAMPLE
        Get-CloudVMMonitoring -ID 79 -Seconds 180 -Graph -Avg
        
    .EXAMPLE
        Get-CloudVMMonitoring -ID 79 -Seconds 300 -Graph -Max
        
    .EXAMPLE
        Get-CloudVMMonitoring -ID 79 -Graph -TB
        
    .EXAMPLE
        Get-CloudVMMonitoring -ID 79 -ExportCSV "C:\Temp\vm79-monitoring.csv"
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory = $false)]
        [int]$Seconds,
        
        [Parameter(Mandatory = $false)]
        [switch]$Graph,
        
        [Parameter(Mandatory = $false)]
        [switch]$Min,
        
        [Parameter(Mandatory = $false)]
        [switch]$Max,
        
        [Parameter(Mandatory = $false)]
        [switch]$Avg,
        
        [Parameter(Mandatory = $false)]
        [string]$ExportCSV,
        
        [Parameter(Mandatory = $false)]
        [switch]$GB,
        
        [Parameter(Mandatory = $false)]
        [switch]$TB
    )
    
    # Validate that only one aggregation method is selected
    $aggregationCount = @($Min, $Max, $Avg) | Where-Object { $_ } | Measure-Object | Select-Object -ExpandProperty Count
    if ($aggregationCount -gt 1) {
        Write-Error "Please specify only one aggregation method: -Min, -Max, or -Avg"
        return
    }
    
    # Build the URI
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/monitoring"
    $response = Invoke-CloudApiRequest -Uri $uri -Method Get
    $vms = $response.monitoring
    
    # Get VM details to retrieve memory allocation (memory is in MB in the template)
    $vmDetails = Get-CloudVM -ID $ID
    $allocatedMemoryMB = [int]$vmDetails.template.memory
    # Convert MB to KB for comparison with monitoring data
    $allocatedMemoryKB = $allocatedMemoryMB * 1024
    
    Write-Verbose "Allocated Memory: $allocatedMemoryMB MB ($allocatedMemoryKB KB)"
    
    # Filter by seconds if specified
    if ($PSBoundParameters.ContainsKey('Seconds')) {
        $cutoffTime = (Get-Date).AddSeconds(-$Seconds)
        
        $vms = $vms | Where-Object {
            if ($_.timestamp) {
                try {
                    $sampleTime = [DateTime]$_.timestamp
                    $sampleTime -ge $cutoffTime
                }
                catch {
                    # If timestamp parsing fails, include the sample
                    $true
                }
            }
            else {
                # If no timestamp, include the sample
                $true
            }
        }
        
        if (-not $vms) {
            Write-Warning "No monitoring data found within the last $Seconds seconds"
            return
        }
    }
    
    # Handle CSV export if requested
    if ($PSBoundParameters.ContainsKey('ExportCSV')) {
        # Flatten the data for CSV export
        $flattenedData = $vms | ForEach-Object {
            # Parse the timestamp
            $readableTime = if ($_.timestamp) {
                try {
                    ([DateTime]$_.timestamp).ToString("yyyy-MM-dd HH:mm:ss")
                }
                catch {
                    $_.timestamp
                }
            } else {
                "Unknown"
            }
            
            # Handle disk_size array - convert to comma-separated string if it exists
            $diskSizeString = if ($_.disk_size -and $_.disk_size.Count -gt 0) {
                ($_.disk_size | ForEach-Object { $_ }) -join '; '
            } else {
                ""
            }
            
            # Calculate memory percentage
            $memPercent = if ($allocatedMemoryKB -gt 0) {
                [math]::Round(($_.memory / $allocatedMemoryKB) * 100, 2)
            } else { 0 }
            
            [PSCustomObject]@{
                Timestamp = $_.timestamp
                DateTime = $readableTime
                VMID = $_.id
                CPU = $_.cpu
                MemoryKB = $_.memory
                AllocatedMemoryKB = $allocatedMemoryKB
                MemoryUsagePercent = $memPercent
                DiskReadBytes = $_.disk_read_bytes
                DiskReadIOPS = $_.disk_read_iops
                DiskWriteBytes = $_.disk_write_bytes
                DiskWriteIOPS = $_.disk_write_iops
                DiskSize = $diskSizeString
                NetworkRX = $_.netrx
                NetworkTX = $_.nettx
                vCenterESXHost = $_.vcenter_esxhost
                vCenterGuestState = $_.vcenter_guest_state
                vCenterRPName = $_.vcenter_rpname
                vCenterToolsRunningStatus = $_.vcenter_vmware_tools_running_status
                vCenterToolsVersion = $_.vcenter_vmware_tools_version
                vCenterToolsVersionStatus = $_.vcenter_vmware_tools_version_status
                vCenterVMName = $_.vcenter_vmname
            }
        }
        
        # Export to CSV
        try {
            $flattenedData | Export-Csv -Path $ExportCSV -NoTypeInformation
            Write-Host "Successfully exported $($flattenedData.Count) record(s) to: $ExportCSV" -ForegroundColor Green
        }
        catch {
            Write-Error "Failed to export CSV: $_"
        }
        
        # Return nothing to avoid screen output
        return
    }
    
    # Handle graphing if requested
    if ($Graph) {
        # Determine target unit and conversion factor
        $targetUnit = "GB"  # Default to GB
        $conversionFactors = @{
            'GB' = @{ fromKB = 1/1048576; fromBytes = 1/1073741824; label = 'GB'; decimals = 2; format = 'N2' }
            'TB' = @{ fromKB = 1/1073741824; fromBytes = 1/1099511627776; label = 'TB'; decimals = 4; format = 'N4' }
        }
        
        if ($TB) { $targetUnit = 'TB' }
        
        $unitConfig = $conversionFactors[$targetUnit]
        
        # Apply aggregation if specified
        if ($Min -or $Max -or $Avg) {
            if ($vms.Count -eq 0) {
                Write-Warning "No data to aggregate"
                return
            }
            
            # Determine aggregation type
            $aggregationType = if ($Min) { "Minimum" } elseif ($Max) { "Maximum" } else { "Average" }
            
            # Calculate aggregated values
            if ($Min) {
                $aggCpu = ($vms.cpu | Measure-Object -Minimum).Minimum
                $aggMemory = ($vms.memory | Measure-Object -Minimum).Minimum
                $aggDiskReadBytes = ($vms.disk_read_bytes | Measure-Object -Minimum).Minimum
                $aggDiskReadIOPS = ($vms.disk_read_iops | Measure-Object -Minimum).Minimum
                $aggDiskWriteBytes = ($vms.disk_write_bytes | Measure-Object -Minimum).Minimum
                $aggDiskWriteIOPS = ($vms.disk_write_iops | Measure-Object -Minimum).Minimum
                $aggNetRX = ($vms.netrx | Measure-Object -Minimum).Minimum
                $aggNetTX = ($vms.nettx | Measure-Object -Minimum).Minimum
            }
            elseif ($Max) {
                $aggCpu = ($vms.cpu | Measure-Object -Maximum).Maximum
                $aggMemory = ($vms.memory | Measure-Object -Maximum).Maximum
                $aggDiskReadBytes = ($vms.disk_read_bytes | Measure-Object -Maximum).Maximum
                $aggDiskReadIOPS = ($vms.disk_read_iops | Measure-Object -Maximum).Maximum
                $aggDiskWriteBytes = ($vms.disk_write_bytes | Measure-Object -Maximum).Maximum
                $aggDiskWriteIOPS = ($vms.disk_write_iops | Measure-Object -Maximum).Maximum
                $aggNetRX = ($vms.netrx | Measure-Object -Maximum).Maximum
                $aggNetTX = ($vms.nettx | Measure-Object -Maximum).Maximum
            }
            else { # Avg
                $aggCpu = ($vms.cpu | Measure-Object -Average).Average
                $aggMemory = ($vms.memory | Measure-Object -Average).Average
                $aggDiskReadBytes = ($vms.disk_read_bytes | Measure-Object -Average).Average
                $aggDiskReadIOPS = ($vms.disk_read_iops | Measure-Object -Average).Average
                $aggDiskWriteBytes = ($vms.disk_write_bytes | Measure-Object -Average).Average
                $aggDiskWriteIOPS = ($vms.disk_write_iops | Measure-Object -Average).Average
                $aggNetRX = ($vms.netrx | Measure-Object -Average).Average
                $aggNetTX = ($vms.nettx | Measure-Object -Average).Average
            }
            
            # Get time range
            $timestamps = $vms | Where-Object { $_.timestamp } | ForEach-Object { [DateTime]$_.timestamp }
            $startTime = ($timestamps | Measure-Object -Minimum).Minimum.ToString("yyyy-MM-dd HH:mm:ss")
            $endTime = ($timestamps | Measure-Object -Maximum).Maximum.ToString("yyyy-MM-dd HH:mm:ss")
            
            Write-Host ("=" * 70)
            Write-Host "`nVM ID: $ID | $aggregationType over $($vms.Count) sample$(if($vms.Count -ne 1){'s'})" -ForegroundColor Cyan
            Write-Host "Time Range: $startTime to $endTime" -ForegroundColor Gray
            
            # CPU - show as percentage
            $cpuPercent = [math]::Round($aggCpu)
            Write-Host "`n  cpu      " -NoNewline
            Show-PercentageGraph -percent $cpuPercent
            Write-Host (" - {0:N2}%" -f $aggCpu)
            
            # Memory - convert from KB and show percentage
            $memoryConverted = [math]::Round($aggMemory * $unitConfig.fromKB, $unitConfig.decimals)
            $allocatedMemoryConverted = [math]::Round($allocatedMemoryKB * $unitConfig.fromKB, $unitConfig.decimals)
            $memPercent = if ($allocatedMemoryKB -gt 0) {
                [math]::Round(($aggMemory / $allocatedMemoryKB) * 100)
            } else { 0 }
            
            Write-Host "  memory   " -NoNewline
            Show-PercentageGraph -percent $memPercent
            Write-Host (" - {0:$($unitConfig.format)} / {1:$($unitConfig.format)} {2}" -f $memoryConverted, $allocatedMemoryConverted, $unitConfig.label)
            
            # Disk Read - convert from bytes
            $diskReadConverted = [math]::Round($aggDiskReadBytes * $unitConfig.fromBytes, $unitConfig.decimals)
            Write-Host ("  disk rd  - {0:$($unitConfig.format)} {1} ({2:N0} IOPS)" -f $diskReadConverted, $unitConfig.label, $aggDiskReadIOPS)
            
            # Disk Write - convert from bytes
            $diskWriteConverted = [math]::Round($aggDiskWriteBytes * $unitConfig.fromBytes, $unitConfig.decimals)
            Write-Host ("  disk wr  - {0:$($unitConfig.format)} {1} ({2:N0} IOPS)" -f $diskWriteConverted, $unitConfig.label, $aggDiskWriteIOPS)
            
            # Network RX - convert from bytes
            $netRXConverted = [math]::Round($aggNetRX * $unitConfig.fromBytes, $unitConfig.decimals)
            Write-Host ("  net rx   - {0:$($unitConfig.format)} {1}" -f $netRXConverted, $unitConfig.label)
            
            # Network TX - convert from bytes
            $netTXConverted = [math]::Round($aggNetTX * $unitConfig.fromBytes, $unitConfig.decimals)
            Write-Host ("  net tx   - {0:$($unitConfig.format)} {1}" -f $netTXConverted, $unitConfig.label)
            
            Write-Host ""
        }
        else {
            # Show individual snapshots
            Write-Host ("=" * 70)
            
            foreach ($sample in $vms) {
                # Parse the timestamp
                $timestamp = if ($sample.timestamp) {
                    try {
                        ([DateTime]$sample.timestamp).ToString("yyyy-MM-dd HH:mm:ss")
                    }
                    catch {
                        $sample.timestamp
                    }
                } else {
                    "Unknown"
                }
                
                Write-Host "`nVM ID: $($sample.id) | Time: $timestamp" -ForegroundColor Cyan
                
                # CPU - show as percentage
                $cpuPercent = [math]::Round($sample.cpu)
                Write-Host "  cpu      " -NoNewline
                Show-PercentageGraph -percent $cpuPercent
                Write-Host " - $($sample.cpu)%"
                
                # Memory - convert from KB and show percentage
                $memoryConverted = [math]::Round($sample.memory * $unitConfig.fromKB, $unitConfig.decimals)
                $allocatedMemoryConverted = [math]::Round($allocatedMemoryKB * $unitConfig.fromKB, $unitConfig.decimals)
                $memPercent = if ($allocatedMemoryKB -gt 0) {
                    [math]::Round(($sample.memory / $allocatedMemoryKB) * 100)
                } else { 0 }
                
                Write-Host "  memory   " -NoNewline
                Show-PercentageGraph -percent $memPercent
                Write-Host (" - {0:$($unitConfig.format)} / {1:$($unitConfig.format)} {2}" -f $memoryConverted, $allocatedMemoryConverted, $unitConfig.label)
                
                # Disk Read - convert from bytes
                $diskReadConverted = [math]::Round($sample.disk_read_bytes * $unitConfig.fromBytes, $unitConfig.decimals)
                Write-Host ("  disk rd  - {0:$($unitConfig.format)} {1} ({2:N0} IOPS)" -f $diskReadConverted, $unitConfig.label, $sample.disk_read_iops)
                
                # Disk Write - convert from bytes
                $diskWriteConverted = [math]::Round($sample.disk_write_bytes * $unitConfig.fromBytes, $unitConfig.decimals)
                Write-Host ("  disk wr  - {0:$($unitConfig.format)} {1} ({2:N0} IOPS)" -f $diskWriteConverted, $unitConfig.label, $sample.disk_write_iops)
                
                # Network RX - convert from bytes
                $netRXConverted = [math]::Round($sample.netrx * $unitConfig.fromBytes, $unitConfig.decimals)
                Write-Host ("  net rx   - {0:$($unitConfig.format)} {1}" -f $netRXConverted, $unitConfig.label)
                
                # Network TX - convert from bytes
                $netTXConverted = [math]::Round($sample.nettx * $unitConfig.fromBytes, $unitConfig.decimals)
                Write-Host ("  net tx   - {0:$($unitConfig.format)} {1}" -f $netTXConverted, $unitConfig.label)
            }
            
            Write-Host ""
        }
    }
    else {
        # Return normal object output
        return $vms
    }
}

function Get-CloudInstanceShowback {
    <#
    .SYNOPSIS
        Retrieves instance showback data for a specified time period.
    
    .DESCRIPTION
        Returns a list of instances showback information. All parameters are optional.
        If no date range is specified, returns data for all available periods.
        Automatically handles token refresh.
        
    .PARAMETER StartMonth
        Optional. Starting month (1-12).
        
    .PARAMETER EndMonth
        Optional. Ending month (1-12).
        
    .PARAMETER StartYear
        Optional. Starting year (e.g., 2025).
        
    .PARAMETER EndYear
        Optional. Ending year (e.g., 2025).
        
    .PARAMETER Filter
        Optional. Filter string to limit results.
        
    .PARAMETER ExportCsv
        Optional. Path to export results as CSV file. If not specified, results are returned to the console.
        
    .EXAMPLE
        # Get all showback data
        Get-CloudInstanceShowback
        
    .EXAMPLE
        # Get showback data for October 2025
        Get-CloudInstanceShowback -StartMonth 10 -EndMonth 10 -StartYear 2025 -EndYear 2025
        
    .EXAMPLE
        # Export showback data to CSV
        Get-CloudInstanceShowback -StartMonth 10 -EndMonth 12 -StartYear 2025 -EndYear 2025 -ExportCsv "C:\Reports\showback-Q4-2025.csv"
        
    .EXAMPLE
        # Get showback data for Q4 2025 with filter and export to CSV
        Get-CloudInstanceShowback -StartMonth 10 -EndMonth 12 -StartYear 2025 -EndYear 2025 -Filter "user=admin" -ExportCsv ".\admin-showback.csv"
        
    .EXAMPLE
        # Get showback data for specific year only
        Get-CloudInstanceShowback -StartYear 2025 -EndYear 2025
    #>
    
    [CmdletBinding()]
    param(
        [Parameter()]
        [ValidateRange(1, 12)]
        [int]$StartMonth,
        
        [Parameter()]
        [ValidateRange(1, 12)]
        [int]$EndMonth,
        
        [Parameter()]
        [ValidateRange(2000, 2100)]
        [int]$StartYear,
        
        [Parameter()]
        [ValidateRange(2000, 2100)]
        [int]$EndYear,
        
        [Parameter()]
        [string]$Filter,
        
        [Parameter()]
        [string]$ExportCsv
    )
    
    process {
        # Build query parameters
        $queryParams = @()
        
        if ($PSBoundParameters.ContainsKey('StartMonth')) {
            $queryParams += "month-start=$StartMonth"
        }
        
        if ($PSBoundParameters.ContainsKey('EndMonth')) {
            $queryParams += "month-end=$EndMonth"
        }
        
        if ($PSBoundParameters.ContainsKey('StartYear')) {
            $queryParams += "year-start=$StartYear"
        }
        
        if ($PSBoundParameters.ContainsKey('EndYear')) {
            $queryParams += "year-end=$EndYear"
        }
        
        if ($PSBoundParameters.ContainsKey('Filter')) {
            $queryParams += "filter=$([System.Uri]::EscapeDataString($Filter))"
        }
        
# Build URI with query string
$uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/showback"

if ($queryParams.Count -gt 0) {
    $uri += "?" + ($queryParams -join "&")
}

Write-Verbose "Retrieving showback data from: $uri"

try {
    $response = Invoke-CloudApiRequest -Uri $uri -Method Get

    $showback = $response.showback

    #
    # Locally enforce requested date range because the
    # Manifold showback endpoint does not reliably filter it.
    #

    if ($PSBoundParameters.ContainsKey('StartMonth') -or
        $PSBoundParameters.ContainsKey('StartYear')) {

        $startYearValue = if ($PSBoundParameters.ContainsKey('StartYear')) {
            $StartYear
        }
        else {
            ($showback | Measure-Object -Property year -Minimum).Minimum
        }

        $startMonthValue = if ($PSBoundParameters.ContainsKey('StartMonth')) {
            $StartMonth
        }
        else {
            1
        }

        $startValue = ($startYearValue * 100) + $startMonthValue

        $showback = $showback | Where-Object {
            (($_.year * 100) + $_.month) -ge $startValue
        }
    }

    if ($PSBoundParameters.ContainsKey('EndMonth') -or
        $PSBoundParameters.ContainsKey('EndYear')) {

        $endYearValue = if ($PSBoundParameters.ContainsKey('EndYear')) {
            $EndYear
        }
        else {
            ($showback | Measure-Object -Property year -Maximum).Maximum
        }

        $endMonthValue = if ($PSBoundParameters.ContainsKey('EndMonth')) {
            $EndMonth
        }
        else {
            12
        }

        $endValue = ($endYearValue * 100) + $endMonthValue

        $showback = $showback | Where-Object {
            (($_.year * 100) + $_.month) -le $endValue
        }
    }

    Write-Verbose "Successfully retrieved showback data"

    if ($PSBoundParameters.ContainsKey('ExportCsv')) {
        $showback | Export-Csv -Path $ExportCsv -NoTypeInformation
        Write-Host "Showback data exported to: $ExportCsv" -ForegroundColor Green
    }
    else {
        return $showback
    }
}
catch {
    Write-Error "Failed to retrieve showback data: $_"
    throw
}
    }
}

function New-CloudInstanceShowback {
    <#
    .SYNOPSIS
        Retrieves instance showback data for a specified time period.
    
    .DESCRIPTION
        Generates showback (cost/usage) data for instances within a specified date range.
        Automatically handles token refresh.
        
    .PARAMETER StartMonth
        Required. Starting month (1-12).
        
    .PARAMETER EndMonth
        Required. Ending month (1-12).
        
    .PARAMETER StartYear
        Required. Starting year (e.g., 2025).
        
    .PARAMETER EndYear
        Required. Ending year (e.g., 2025).
        
    .EXAMPLE
        # Get showback data for October 2025
        New-CloudInstanceShowback -StartMonth 10 -EndMonth 10 -StartYear 2025 -EndYear 2025
        
    .EXAMPLE
        # Get showback data for Q4 2025 (October through December)
        New-CloudInstanceShowback -StartMonth 10 -EndMonth 12 -StartYear 2025 -EndYear 2025
        
    .EXAMPLE
        # Get showback data across year boundary
        New-CloudInstanceShowback -StartMonth 11 -EndMonth 2 -StartYear 2024 -EndYear 2025
        
    .EXAMPLE
        # Get full year showback data
        New-CloudInstanceShowback -StartMonth 1 -EndMonth 12 -StartYear 2025 -EndYear 2025
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateRange(1, 12)]
        [int]$StartMonth,
        
        [Parameter(Mandatory = $true)]
        [ValidateRange(1, 12)]
        [int]$EndMonth,
        
        [Parameter(Mandatory = $true)]
        [ValidateRange(2000, 2100)]
        [int]$StartYear,
        
        [Parameter(Mandatory = $true)]
        [ValidateRange(2000, 2100)]
        [int]$EndYear
    )
    
    process {
        # Build the request body
        $body = @{
            month = @{
                start = $StartMonth
                end = $EndMonth
            }
            year = @{
                start = $StartYear
                end = $EndYear
            }
        }
        
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/showback"
        
        Write-Verbose "Retrieving showback data from $StartMonth/$StartYear to $EndMonth/$EndYear"
        
        try {
            $response = Invoke-CloudApiRequest -Uri $uri -Method Post -Body $body
            
            Write-Verbose "Successfully retrieved showback data"
        }
        catch {
            Write-Error "Failed to retrieve showback data: $_"
            throw
        }
    }
}

function Get-CloudVMDiskSnapshot {
    <#
    .SYNOPSIS
        Gets a flattened list of disk snapshots for a VM.
    
    .DESCRIPTION
        Retrieves all disk snapshots for a specified VM and flattens the output
        to make it easier to see which disks have which snapshots. Automatically
        converts Unix timestamps to readable dates.
    
    .PARAMETER ID
        Required. VM ID to get snapshots for.
    
    .EXAMPLE
        # Get all snapshots for VM 77
        Get-CloudVMDiskSnapshot -ID 77
        
    .EXAMPLE
        # Get snapshots and display as table
        Get-CloudVMDiskSnapshot -ID 77 | Format-Table VMName, DiskID, SnapshotName, DateFormatted, Size
        
    .EXAMPLE
        # Get snapshots for specific disk
        Get-CloudVMDiskSnapshot -ID 77 | Where-Object { $_.DiskID -eq 3 }
        
    .EXAMPLE
        # Export to CSV
        Get-CloudVMDiskSnapshot -ID 77 | Export-Csv -Path "vm-77-snapshots.csv" -NoTypeInformation
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID
    )
    
    process {
        # Get the VM
        Write-Verbose "Retrieving VM ID: $ID"
        $vm = Get-CloudVM -ID $ID
        
        if (-not $vm) {
            Write-Error "VM with ID $ID not found"
            return
        }
        
        if (-not $vm.snapshots) {
            Write-Warning "VM '$($vm.name)' (ID: $ID) has no disk snapshots"
            return
        }
        
        # Create flattened output
        $results = @()
        
        foreach ($diskSnapshot in $vm.snapshots) {
            if ($diskSnapshot.snapshot) {
                foreach ($snapshot in $diskSnapshot.snapshot) {
                    $results += [PSCustomObject]@{
                        VMID = $vm.id
                        VMName = $vm.name
                        DiskID = $diskSnapshot.disk_id
                        SnapshotID = $snapshot.id
                        SnapshotName = $snapshot.name
                        DateUnix = $snapshot.date
                        DateFormatted = [DateTimeOffset]::FromUnixTimeSeconds($snapshot.date).LocalDateTime
                        ParentSnapshot = $snapshot.parent
                        SizeMB = $snapshot.size
                        Active = $snapshot.active
                        Children = $snapshot.children
                        AllowOrphans = $diskSnapshot.allow_orphans
                        CurrentBase = $diskSnapshot.current_base
                        NextSnapshot = $diskSnapshot.next_snapshot
                    }
                }
            }
        }
        
        Write-Verbose "Found $($results.Count) snapshots across $($vm.snapshots.Count) disk(s)"
        return $results
    }
}

function New-CloudVMDiskSnapshot {
    <#
    .SYNOPSIS
        Creates a snapshot of a VM's disk on the Cloud Server.
    
    .DESCRIPTION
        Creates a snapshot of a VM's disk . Automatically handles token refresh.
    
    .PARAMETER ID
        Required. VMID of the VM
        
    .PARAMETER DiskID
        Required. ID of the disk
		
    .PARAMETER Description
        Required. Description of the snapshot
            
    .EXAMPLE
		# Creates a snapshot of disk 2 on VM 77 with description "snapshot-2"
        New-CloudVMDiskSnapshot -ID 77 -DiskID 2 -Description "snapshot-2"
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [Alias('Disk_ID')]
        [int]$DiskID,
        
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
        [Parameter(Mandatory = $true)]
        [string]$Description
    )
        
    $newsnap= @{
        description = $Description
    }
    
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/disk/${DiskID}/snapshot"
       
    $response = Invoke-CloudApiRequest -Uri $uri -Method POST -Body $newsnap
    
    return $response
}

function Remove-CloudVMDiskSnapshot {
    <#
    .SYNOPSIS
        Removes a VM's disk snapshot from the Cloud Server.
    
    .DESCRIPTION
        Removes a VM's disk snapshot. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. VM ID.
    
    .PARAMETER SnapshotID
        Required. Snapshot ID.
		
	.PARAMETER DiskID
        Required. DiskID.
	
    .EXAMPLE
        # Remove specific snapshot
        Remove-CloudVMDiskSnapshot -ID 77 -SnapshotID 1 -DiskID 2
		
    .EXAMPLE
        # Remove snapshot from pipeline
        Get-CloudVMDiskSnapshot -ID 77 | Where-Object SnapshotID -eq 1 | Remove-CloudVMDiskSnapshot
        
    .EXAMPLE
        # Remove all snapshots for a VM (with confirmation for each)
        Get-CloudVMDiskSnapshot -ID 77 | Remove-CloudVMDiskSnapshot
	
    .EXAMPLE
        # Remove snapshot without confirmation prompt
        Remove-CloudVMDiskSnapshot -ID 77 -SnapshotID 1 -Confirm:$false
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Snapshot_ID')]
        [int]$SnapshotID,
		
		[Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Disk_ID')]
        [int]$DiskID
    )
    
    process {
        # Get the snapshot details for confirmation message
        $snapshot = Get-CloudVMDiskSnapshot -ID $ID | Where-Object { $_.SnapshotID -eq $SnapshotID -and $_.DiskID -eq $DiskID }
        
        if (-not $snapshot) {
            Write-Warning "Snapshot with ID $SnapshotID not found on VM $ID."
            return
        }
        
        $snapshotName = if ($snapshot.SnapshotName) { $snapshot.SnapshotName } else { "Unnamed" }
        
        # Confirm before deletion
        if ($PSCmdlet.ShouldProcess("VM: $ID Snapshot: $SnapshotID Name: $snapshotName", "Remove VM Snapshot")) {
            
            $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/disk/${DiskID}/snapshot/${SnapshotID}"
            
            Write-Verbose "Removing snapshot ID ${SnapshotID}: $snapshotName"
            
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method Delete
                Write-Host "Snapshot $SnapshotID scheduled for removal" -ForegroundColor Green
                return $response
            }
            catch {
                if ($_.Exception.Message -match "not found|does not exist") {
                    Write-Warning "Snapshot $SnapshotID not found or already deleted."
                    return
                }
                else {
                    throw
                }
            }
        }
    }
}

function Restore-CloudVMDiskSnapshot {
    <#
    .SYNOPSIS
        Restores a VM's disk snapshot from the Cloud Server.
    
    .DESCRIPTION
        Restores a VM's disk snapshot. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. VM ID.
    
    .PARAMETER SnapshotID
        Required. Snapshot ID.
		
	.PARAMETER DiskID
        Required. DiskID.
	
    .EXAMPLE
        # Restore specific snapshot
        Restore-CloudVMDiskSnapshot -ID 77 -SnapshotID 1 -DiskID 2
		
    .EXAMPLE
        # Restore snapshot from pipeline
        Get-CloudVMDiskSnapshot -ID 77 | Where-Object SnapshotID -eq 1 | Restore-CloudVMDiskSnapshot
        
    .EXAMPLE
        # Restore all snapshots for a VM (with confirmation for each)
        Get-CloudVMDiskSnapshot -ID 77 | Restore-CloudVMDiskSnapshot
	
    .EXAMPLE
        # Restore snapshot without confirmation prompt
        Restore-CloudVMDiskSnapshot -ID 77 -SnapshotID 1 -Confirm:$false
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Snapshot_ID')]
        [int]$SnapshotID,
		
		[Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Disk_ID')]
        [int]$DiskID
    )
    
    process {
        # Get the snapshot details for confirmation message
        $snapshot = Get-CloudVMDiskSnapshot -ID $ID | Where-Object { $_.SnapshotID -eq $SnapshotID -and $_.DiskID -eq $DiskID }
        
        if (-not $snapshot) {
            Write-Warning "Snapshot with ID $SnapshotID not found on VM $ID."
            return
        }
        
        $snapshotName = if ($snapshot.SnapshotName) { $snapshot.SnapshotName } else { "Unnamed" }
        
        # Confirm before reversion
        if ($PSCmdlet.ShouldProcess("VM: $ID Snapshot: $SnapshotID Name: $snapshotName", "Restore VM Snapshot")) {
            
            $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/disk/${DiskID}/snapshot/${SnapshotID}/revert"
            
            Write-Verbose "Reverting snapshot ID ${SnapshotID}: $snapshotName"
            
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method PATCH
                Write-Host "Snapshot $SnapshotID reverted successfully." -ForegroundColor Green
                return $response
            }
            catch {
                if ($_.Exception.Message -match "not found|does not exist") {
                    Write-Warning "Snapshot $SnapshotID not found"
                    return
                }
                else {
                    throw
                }
            }
        }
    }
}

function Rename-CloudVMDiskSnapshot {
    <#
    .SYNOPSIS
        Renames a VM's disk snapshot from the Cloud Server.
    
    .DESCRIPTION
        Renames a VM's disk snapshot. Automatically handles token refresh.
    
    .PARAMETER ID
        Required. VM ID.
    
    .PARAMETER SnapshotID
        Required. Snapshot ID.
		
	.PARAMETER DiskID
        Required. DiskID.
		
	.PARAMETER Name
        Required. The new name of the snapshot
	
    .EXAMPLE
        # Rename specific snapshot
        Rename-CloudVMDiskSnapshot -ID 77 -SnapshotID 1 -DiskID 2 -Name "New-snapshot"
		
    .EXAMPLE
        # Rename snapshot from pipeline
        Get-CloudVMDiskSnapshot -ID 77 | Where-Object SnapshotID -eq 1 | Rename-CloudVMDiskSnapshot -Name "New-snapshot"
        
    .EXAMPLE
        # Rename all snapshots for a VM (with confirmation and prompt for name name for each)
        Get-CloudVMDiskSnapshot -ID 77 | Rename-CloudVMDiskSnapshot -Name "New-snapshot"
	
    .EXAMPLE
        # Rename snapshot without confirmation prompt
        Rename-CloudVMDiskSnapshot -ID 77 -SnapshotID 1 -DiskID 2 -Confirm:$false -Name "New-snapshot"
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='Medium')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Snapshot_ID')]
        [int]$SnapshotID,
		
		[Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Disk_ID')]
        [int]$DiskID,
		
		[Parameter(Mandatory = $true)]
        [string]$Name
    )
    
    process {
        # Get the snapshot details for confirmation message
        $snapshot = Get-CloudVMDiskSnapshot -ID $ID | Where-Object { $_.SnapshotID -eq $SnapshotID -and $_.DiskID -eq $DiskID }
        
        if (-not $snapshot) {
            Write-Warning "Snapshot with ID $SnapshotID not found on VM $ID."
            return
        }
		
		$newname= @{
            name = $Name
        }
                        
        # Confirm before reversion
        if ($PSCmdlet.ShouldProcess("VM: $ID Snapshot: $SnapshotID Name: $snapshotName", "Rename VM Disk Snapshot")) {
            
            $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/disk/${DiskID}/snapshot/${SnapshotID}/name"
            
            Write-Verbose "Renaming snapshot ID ${SnapshotID}: $ame"
            
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method PATCH -body $newname
                Write-Host "Snapshot $SnapshotID renamed successfully." -ForegroundColor Green
                return $response
            }
            catch {
                if ($_.Exception.Message -match "not found|does not exist") {
                    Write-Warning "Snapshot $SnapshotID not found"
                    return
                }
                else {
                    throw
                }
            }
        }
    }
}

function Remove-CloudVMNICSecurityGroup {
    <#
    .SYNOPSIS
        Removes a security group from a VM on the Cloud Server.
    
    .DESCRIPTION
        Removes a security group from a VM. Automatically handles token refresh.
		
    .PARAMETER NICID
        Required. NIC ID.
		
    .PARAMETER ID
        Required. VM ID.
    
    .PARAMETER SGID
        Required. Security Group ID.
		
	.EXAMPLE
		# Remove security groups from NIC 0 on VM 77 with confirmation prompt (default behavior):
        Remove-CloudVMNICSecurityGroup -ID 77 -NICID 0 -SGID 5
		Confirm
		Are you sure you want to perform this action?
		Performing the operation "Remove Security Group 5" on target "VM 77".
		[Y] Yes  [A] Yes to All  [N] No  [L] No to All  [S] Suspend  [?] Help (default is "Y"): Y

	.EXAMPLE
		# Remove security groups from NIC 0 on VM 77 without confirmation prompt:
	    Remove-CloudVMNICSecurityGroup -ID 77 -NICID 0 -SGID 5 -Confirm:$false
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
	    [Parameter(Mandatory = $true)]
        [Alias('NIC_ID')]
        [int]$NICID,	

	    [Parameter(Mandatory = $true)]
        [int]$SGID	
		
    )
    
    process {
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/nic/${NICID}/security-group/${SGID}"
                        
        Invoke-CloudResourceRemoval `
            -CallerPSCmdlet $PSCmdlet `
            -ResourceType "Security group on VM" `
            -ID $ID `
            -Uri $uri `
            -GetResourceScript { Get-CloudVMNic -ID $ID }
    }
}

function New-CloudVMNICSecurityGroup {
    <#
    .SYNOPSIS
        Attaches a new network security group to an interface to a Cloud VM instance.
    
    .DESCRIPTION
        Attaches a new network security group. 
    
    .PARAMETER ID
        Required. ID of the VM instance to attach the NIC to.
    
    .PARAMETER NICID
        Required. ID of the NIC to attach to. 
    
    .PARAMETER SGID
        Required. ID of the security group to attach

    .EXAMPLE
        # Attach to a network by ID
        New-CloudVMNICSecurityGroup -ID 80 -NICID 1 -SGID 101
        
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
		
        [Parameter(Mandatory = $true)]
        [Alias('NIC_ID')]
        [int]$NICID,

        [Parameter(Mandatory = $true)]
        [int]$SGID
    )
    
    process {
        # Build the URI
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/nic/${NICID}/security-group/${SGID}"

        if ($PSCmdlet.ShouldProcess("VM ID $ID NIC ID $NICID", "Attach security group $SGID")) {
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method Post
                Write-Host "Security group attached successfully to VM ID $ID." -ForegroundColor Green
                return $response
            }
            catch {
                Write-Error "Failed to attach security group on VM ${ID}: $_"
                throw
            }
        }
    }
}

function New-CloudVMSchedule {
    <#
    .SYNOPSIS
        Adds a scheduled action to a Cloud VM instance.
    
    .DESCRIPTION
        Creates a new scheduled action for a VM. Schedules can perform actions like
        poweroff, resume, snapshot, terminate, etc. at specified times.
    
    .PARAMETER ID
        Required. ID of the VM instance to add the schedule to.
    
    .PARAMETER Action
        Required. Action to perform (e.g., "poweroff", "resume", "snapshot", "terminate", "reboot").
    
    .PARAMETER Time
        Required. When to execute the action. Can be:
        - Relative time in seconds: "+3600" (1 hour from now), "+300" (5 minutes from now)
        - Absolute epoch timestamp: "1735689600"
        Note: Relative times starting with + are automatically converted to epoch timestamps.
    
    .PARAMETER Repeat
        Optional. Repeat interval in seconds. 0 = no repeat (default).
        - 3600 = hourly
        - 86400 = daily
        - 604800 = weekly
    
    .PARAMETER EndType
        Optional. When to end the recurring schedule:
        - "NONE" (default) - never ends
        - "TIMES" - end after X repetitions
        - "DATE" - end at specific date
    
    .PARAMETER EndValue
        Optional. Value for EndType:
        - Number of times to repeat (if EndType = "TIMES")
        - Epoch timestamp (if EndType = "DATE")
    
    .PARAMETER Days
        Optional. Days of week to run (for weekly schedules). Comma-separated: "0,1,2,3,4,5,6"
        - 0 = Sunday, 1 = Monday, etc.
    
    .PARAMETER Args
        Optional. Additional arguments for the action (e.g., snapshot name).
    
    .EXAMPLE
        # Power off VM in 1 minute (60 seconds)
        New-CloudVMSchedule -ID 80 -Action "poweroff" -Time "+60"
        
    .EXAMPLE
        # Power off VM in 5 minutes
        New-CloudVMSchedule -ID 80 -Action "poweroff" -Time "+300"
        
    .EXAMPLE
        # Daily reboot at specific time (using epoch timestamp)
        $tomorrow3AM = [DateTimeOffset]::Parse("2024-12-01 03:00:00").ToUnixTimeSeconds()
        New-CloudVMSchedule -ID 80 -Action "reboot" -Time "$tomorrow3AM" -Repeat 86400
        
    .EXAMPLE
        # Weekly snapshot (run in 1 hour, then repeat weekly)
        New-CloudVMSchedule -ID 80 -Action "snapshot" -Time "+3600" -Repeat 604800
        
    .EXAMPLE
        # Power off in 2 hours, repeat 5 times with 1 hour interval
        New-CloudVMSchedule -ID 80 -Action "poweroff" -Time "+7200" -Repeat 3600 -EndType "TIMES" -EndValue 5
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory = $true)]
        [ValidateSet("poweroff", "poweroff-hard", "resume", "reboot", "reboot-hard", "snapshot", "snapshot-revert", "snapshot-delete", "terminate", "terminate-hard", "undeploy", "undeploy-hard")]
        [string]$Action,
        
        [Parameter(Mandatory = $true)]
        [string]$Time,
        
        [Parameter(Mandatory = $false)]
        [int]$Repeat = 0,
        
        [Parameter(Mandatory = $false)]
        [ValidateSet("NONE", "TIMES", "DATE")]
        [string]$EndType = "NONE",
        
        [Parameter(Mandatory = $false)]
        [string]$EndValue,
        
        [Parameter(Mandatory = $false)]
        [string]$Days,
        
        [Parameter(Mandatory = $false)]
        [string]$Args
    )
    
    process {
        # Convert relative time to epoch timestamp if it starts with +
        if ($Time -match '^\+(\d+)$') {
            $seconds = [int]$matches[1]
            $epochTime = [DateTimeOffset]::Now.AddSeconds($seconds).ToUnixTimeSeconds()
            Write-Verbose "Converted relative time '+$seconds' to epoch timestamp: $epochTime"
            $Time = "$epochTime"
        }
        
        # Build the schedule attributes (comma-separated, inside brackets)
        $scheduleParts = @()
        
        $scheduleParts += "ACTION = $Action"
        $scheduleParts += "TIME = $Time"
        
        if ($Repeat -gt 0) {
            $scheduleParts += "REPEAT = $Repeat"
        }
        
        if ($EndType -ne "NONE") {
            $scheduleParts += "END_TYPE = $EndType"
            
            if ($PSBoundParameters.ContainsKey('EndValue')) {
                $scheduleParts += "END_VALUE = $EndValue"
            }
        }
        
        if ($PSBoundParameters.ContainsKey('Days')) {
            $scheduleParts += "DAYS = `"$Days`""
        }
        
        if ($PSBoundParameters.ContainsKey('Args')) {
            $scheduleParts += "ARGS = `"$Args`""
        }
        
        # Format as SCHED_ACTION = [ ... ] with comma-separated values
        $scheduleAttributes = $scheduleParts -join ", "
        $scheduleTemplate = "SCHED_ACTION = [ $scheduleAttributes ]"
        
        # Build the request body
        $body = [PSCustomObject]@{
            template = $scheduleTemplate
        }
        
        # Build the URI
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/schedule"
        
        Write-Verbose "Adding schedule to VM ID: $ID"
        Write-Verbose "Schedule template: $scheduleTemplate"
        Write-Verbose "Request body: $($body | ConvertTo-Json -Compress)"
        
        try {
            $response = Invoke-CloudApiRequest -Uri $uri -Method Post -Body $body
            
            Write-Host "Schedule added successfully to VM ID $ID." -ForegroundColor Green
            return $response
        }
        catch {
            Write-Error "Failed to add schedule to VM '$ID': $_"
            throw
        }
    }
}

function Update-CloudVMSchedule {
    <#
    .SYNOPSIS
        Updates a scheduled action for a Cloud VM instance.
    
    .DESCRIPTION
        Modifies an existing scheduled action for a VM.
    
    .PARAMETER ID
        Required. ID of the VM instance.
    
    .PARAMETER ScheduleID
        Required. ID of the schedule action to update.
    
    .PARAMETER Action
        Optional. New action to perform.
    
    .PARAMETER Time
        Optional. New time to execute the action.
    
    .PARAMETER Repeat
        Optional. New repeat interval in seconds.
    
    .PARAMETER EndType
        Optional. When to end the recurring schedule.
    
    .PARAMETER EndValue
        Optional. Value for EndType.
    
    .PARAMETER Days
        Optional. Days of week to run.
    
    .PARAMETER Args
        Optional. Additional arguments for the action.
    
    .EXAMPLE
        # Update schedule 0 to run at a different time
        Update-CloudVMSchedule -ID 80 -ScheduleID 0 -Time "04:00"
        
    .EXAMPLE
        # Change action and repeat interval
        Update-CloudVMSchedule -ID 80 -ScheduleID 0 -Action "reboot" -Repeat 86400
        
    .EXAMPLE
        # Update without confirmation
        Update-CloudVMSchedule -ID 80 -ScheduleID 0 -Time "+7200" -Confirm:$false
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory = $true)]
        [int]$ScheduleID,
        
        [Parameter(Mandatory = $false)]
        [ValidateSet("poweroff", "poweroff-hard", "resume", "reboot", "reboot-hard", "snapshot", "snapshot-revert", "snapshot-delete", "terminate", "terminate-hard", "undeploy", "undeploy-hard")]
        [string]$Action,
        
        [Parameter(Mandatory = $false)]
        [string]$Time,
        
        [Parameter(Mandatory = $false)]
        [int]$Repeat,
        
        [Parameter(Mandatory = $false)]
        [ValidateSet("NONE", "TIMES", "DATE")]
        [string]$EndType,
        
        [Parameter(Mandatory = $false)]
        [string]$EndValue,
        
        [Parameter(Mandatory = $false)]
        [string]$Days,
        
        [Parameter(Mandatory = $false)]
        [string]$Args
    )
    
    process {
        # Build the schedule template - only include specified parameters
        $scheduleParts = @()
        
        if ($PSBoundParameters.ContainsKey('Action')) {
            $scheduleParts += "ACTION = $Action"
        }
        
        if ($PSBoundParameters.ContainsKey('Time')) {
            $scheduleParts += "TIME = $Time"
        }
        
        if ($PSBoundParameters.ContainsKey('Repeat')) {
            $scheduleParts += "REPEAT = $Repeat"
        }
        
        if ($PSBoundParameters.ContainsKey('EndType')) {
            $scheduleParts += "END_TYPE = $EndType"
        }
        
        if ($PSBoundParameters.ContainsKey('EndValue')) {
            $scheduleParts += "END_VALUE = $EndValue"
        }
        
        if ($PSBoundParameters.ContainsKey('Days')) {
            $scheduleParts += "DAYS = `"$Days`""
        }
        
        if ($PSBoundParameters.ContainsKey('Args')) {
            $scheduleParts += "ARGS = `"$Args`""
        }
        
        # Check if any parameters were specified
        if ($scheduleParts.Count -eq 0) {
            Write-Warning "No parameters specified for update. Please specify at least one parameter to update."
            return
        }
        
        # Join with newlines
        $scheduleTemplate = $scheduleParts -join "`n"
        
        # Build the request body
        $body = @{
            action = $ScheduleID
            template = $scheduleTemplate
        }
        
        # Build the URI
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/schedule"
        
        Write-Verbose "Updating schedule ID $ScheduleID for VM ID: $ID"
        Write-Verbose "Schedule template:`n$scheduleTemplate"
        Write-Verbose "Request body: $($body | ConvertTo-Json -Compress)"
        
        try {
            Invoke-CloudResourceUpdate `
                -CallerPSCmdlet $PSCmdlet `
                -ResourceType "VM Schedule" `
                -ID $ID `
                -Uri $uri `
                -Body $body `
                -Action "Update" `
                -GetResourceScript { Get-CloudVM -ID $ID | Select-Object -ExpandProperty template | Select-Object -ExpandProperty sched_action }
            
            Write-Verbose "Successfully updated schedule ID $ScheduleID for VM ID: $ID"
            Write-Host "VM Schedule updated successfully." -ForegroundColor Green
        }
        catch {
            Write-Error "Failed to update schedule for VM '$ID': $_"
            throw
        }
    }
}

function Remove-CloudVMSchedule {
    <#
    .SYNOPSIS
        Removes a scheduled action from a Cloud VM instance.
    
    .DESCRIPTION
        Deletes a scheduled action from a VM.
    
    .PARAMETER ID
        Required. ID of the VM instance.
    
    .PARAMETER ScheduleID
        Required. ID of the schedule action to remove.
    
    .EXAMPLE
        # Remove schedule 0 from VM 80
        Remove-CloudVMSchedule -ID 80 -ScheduleID 0
        
    .EXAMPLE
        # Remove without confirmation
        Remove-CloudVMSchedule -ID 80 -ScheduleID 0 -Confirm:$false
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory = $true)]
        [int]$ScheduleID
    )
    
    process {
        # Build the URI
        $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/schedule/${ScheduleID}"
        
        if ($PSCmdlet.ShouldProcess("VM ID $ID", "Remove schedule ID $ScheduleID")) {
            Write-Verbose "Removing schedule ID $ScheduleID from VM ID: $ID"
            Write-Verbose "Request URI: $uri"
            
            try {
                $response = Invoke-CloudApiRequest -Uri $uri -Method Delete
                
                Write-Host "Schedule ID $ScheduleID removed successfully from VM ID $ID." -ForegroundColor Green
                return $response
            }
            catch {
                Write-Error "Failed to remove schedule from VM '$ID': $_"
                throw
            }
        }
    }
}

function Get-CloudVMSchedule {
    <#
    .SYNOPSIS
        Gets scheduled actions for a Cloud VM instance.
    
    .DESCRIPTION
        Retrieves all scheduled actions configured for a VM, including one-time
        and recurring schedules.
    
    .PARAMETER ID
        Required. ID of the VM instance to get schedules for.
    
    .PARAMETER ScheduleID
        Optional. Get a specific schedule by ID. If not specified, returns all schedules.
    
    .EXAMPLE
        # Get all schedules for VM 77
        Get-CloudVMSchedule -ID 77
        
    .EXAMPLE
        # Get a specific schedule
        Get-CloudVMSchedule -ID 77 -ScheduleID 0
        
    .EXAMPLE
        # Get schedules from pipeline
        Get-CloudVM -ID 77 | Get-CloudVMSchedule
        
    .EXAMPLE
        # Get schedules and format as table
        Get-CloudVMSchedule -ID 77 | Format-Table ID, Action, TimeFormatted, DoneFormatted, Repeat
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID,
        
        [Parameter(Mandatory = $false)]
        [int]$ScheduleID
    )
    
    process {
        try {
            Write-Verbose "Getting schedules for VM ID: $ID"
            
            # Get the VM
            $vm = Get-CloudVM -ID $ID
            
            if (-not $vm) {
                Write-Warning "VM with ID $ID not found"
                return
            }
            
            # Get scheduled actions from template
            $schedules = $vm.template.sched_action
            
            if (-not $schedules -or $schedules.Count -eq 0) {
                Write-Verbose "No schedules found for VM ID: $ID"
                return
            }
            
            # Filter by ScheduleID if specified
            if ($PSBoundParameters.ContainsKey('ScheduleID')) {
                $schedules = $schedules | Where-Object { $_.id -eq $ScheduleID }
                
                if (-not $schedules) {
                    Write-Warning "Schedule ID $ScheduleID not found for VM ID: $ID"
                    return
                }
            }
            
            # Process and enhance each schedule object
            foreach ($schedule in $schedules) {
                # Add VM context
                $schedule | Add-Member -NotePropertyName 'vm_id' -NotePropertyValue $vm.id -Force
                $schedule | Add-Member -NotePropertyName 'vm_name' -NotePropertyValue $vm.name -Force
                
                # Add formatted time if it's an epoch timestamp
                if ($schedule.time -match '^\d+$') {
                    try {
                        $timeFormatted = [DateTimeOffset]::FromUnixTimeSeconds([long]$schedule.time).LocalDateTime
                        $schedule | Add-Member -NotePropertyName 'time_formatted' -NotePropertyValue $timeFormatted -Force
                    }
                    catch {
                        $schedule | Add-Member -NotePropertyName 'time_formatted' -NotePropertyValue $null -Force
                    }
                }
                else {
                    $schedule | Add-Member -NotePropertyName 'time_formatted' -NotePropertyValue $schedule.time -Force
                }
                
                # Add formatted done time if present
                if ($schedule.done -and $schedule.done -match '^\d+$') {
                    try {
                        $doneFormatted = [DateTimeOffset]::FromUnixTimeSeconds([long]$schedule.done).LocalDateTime
                        $schedule | Add-Member -NotePropertyName 'done_formatted' -NotePropertyValue $doneFormatted -Force
                    }
                    catch {
                        $schedule | Add-Member -NotePropertyName 'done_formatted' -NotePropertyValue $null -Force
                    }
                }
                else {
                    $schedule | Add-Member -NotePropertyName 'done_formatted' -NotePropertyValue $null -Force
                }
                
                # Add status (completed or pending)
                $status = if ($schedule.done) { "Completed" } else { "Pending" }
                $schedule | Add-Member -NotePropertyName 'status' -NotePropertyValue $status -Force
                
                # Output the enhanced schedule
                Write-Output $schedule
            }
            
        }
        catch {
            Write-Error "Failed to get schedules for VM '$ID': $_"
            throw
        }
    }
}

function New-CloudVMVNCProxy {
    <#
    .SYNOPSIS
        Creates a VNC proxy for a VM in the Cloud Server.
    
    .DESCRIPTION
        Creates a VNC proxy for a VM. Automatically handles token refresh.
    
    .PARAMETER Zone
        Optional. ID of the zone, defaults to 0 unless otherwise specified.
        
    .PARAMETER ID
        Required. ID of the VM
            
    .EXAMPLE
        New-CloudVMVNCProxy -ID 5 -Zone 0
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [int]$Zone=0,
        
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('InstanceID', 'VMID', 'VM_ID')]
        [int]$ID
    )
        
    $vnc = @{
        zone = $zone
    }
    
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/instance/${ID}/vnc"
       
    $response = Invoke-CloudApiRequest -Uri $uri -Method POST -Body $vnc
    
    return $response
}
