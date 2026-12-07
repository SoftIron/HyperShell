function Invoke-CloudResourceUpdateOld {
    <#
    .SYNOPSIS
        Private helper function to handle resource updates with confirmation.
    
    .DESCRIPTION
        Centralizes the ShouldProcess logic and update workflow for cloud resources.
        Used for PATCH operations like changing ownership, permissions, etc.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCmdlet]$CallerPSCmdlet,
        
        [Parameter(Mandatory = $true)]
        [string]$ResourceType,
        
        [Parameter(Mandatory = $true)]
        [int]$ID,
        
        [Parameter(Mandatory = $true)]
        [string]$Uri,
        
        [Parameter(Mandatory = $true)]
        [object]$Body,
        
        [Parameter(Mandatory = $true)]
        [string]$Action,
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$GetResourceScript,
        
        [Parameter(Mandatory = $false)]
        [string]$SuccessMessage
    )
    
    # Try to get resource details for a better confirmation message
    $resourceName = "Unnamed"
    if ($GetResourceScript) {
        try {
            $resource = & $GetResourceScript
            if ($resource -and $resource.name) {
                $resourceName = $resource.name
            }
        }
        catch {
            Write-Warning "$ResourceType with ID $ID not found."
            return
        }
        
        if (-not $resource) {
            Write-Warning "$ResourceType with ID $ID not found."
            return
        }
    }
    
    # Use the caller's ShouldProcess
    if ($CallerPSCmdlet.ShouldProcess("$ResourceType ID $ID ($resourceName)", $Action)) {
        Write-Verbose "$Action for $ResourceType ID ${ID}: $resourceName"
        
        try {
            $response = Invoke-CloudApiRequest -Uri $Uri -Method Patch -Body $Body
            
            if ($SuccessMessage) {
                Write-Host $SuccessMessage -ForegroundColor Green
            } else {
                Write-Host "$ResourceType $ID updated successfully." -ForegroundColor Green
            }
            
            return $response
        }
        catch {
            if ($_.Exception.Message -match "not found|does not exist") {
                Write-Warning "$ResourceType $ID not found."
                return
            }
            else {
                throw
            }
        }
    }
}


function Invoke-CloudResourceUpdate {
    <#
    .SYNOPSIS
        Private helper for updating Cloud resources.

    .DESCRIPTION
        Centralizes resource updates, confirmation, and API requests.

        Supports PATCH, PUT, and POST.
        Supports resources with or without numeric IDs.

        Interactive confirmation defaults to No.

        The calling function must use SupportsShouldProcess
        and should set ConfirmImpact to Medium.

    .PARAMETER CallerPSCmdlet
        PSCmdlet object from the calling function.

    .PARAMETER ResourceType
        Type of resource being updated.

    .PARAMETER ID
        Optional numeric resource ID.

    .PARAMETER Uri
        API endpoint.

    .PARAMETER Body
        Request body.

    .PARAMETER Action
        Description of the update operation.

    .PARAMETER Method
        HTTP method. Defaults to Patch.

    .PARAMETER GetResourceScript
        Optional script block to retrieve resource information.

    .PARAMETER SuccessMessage
        Optional success message.

    .PARAMETER Force
        Skips custom confirmation.
        Intended for automation.
    #>

    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCmdlet]$CallerPSCmdlet,

        [Parameter(Mandatory = $true)]
        [string]$ResourceType,

        [Parameter(Mandatory = $false)]
        [int]$ID,

        [Parameter(Mandatory = $true)]
        [string]$Uri,

        [Parameter(Mandatory = $true)]
        [object]$Body,

        [Parameter(Mandatory = $true)]
        [string]$Action,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Patch', 'Put', 'Post')]
        [string]$Method = 'Patch',

        [Parameter(Mandatory = $false)]
        [scriptblock]$GetResourceScript,

        [Parameter(Mandatory = $false)]
        [string]$SuccessMessage,

        [Parameter(Mandatory = $false)]
        [switch]$Force
    )

    # Build resource description
    $resourceDescription = $ResourceType

    if ($PSBoundParameters.ContainsKey('ID')) {
        $resourceDescription += " ID $ID"
    }

    # Retrieve resource details if requested
    if ($GetResourceScript) {
        try {
            $resource = & $GetResourceScript

            if (-not $resource) {
                Write-Warning "$resourceDescription not found."
                return
            }

            if ($resource.name) {
                $resourceDescription += " ($($resource.name))"
            }
        }
        catch {
            Write-Warning "Unable to retrieve ${resourceDescription}: $($_.Exception.Message)"
            return
        }
    }

    # Respect caller's -WhatIf
    # This also covers $WhatIfPreference propagated by the caller.
    if ($CallerPSCmdlet.WhatIfPreference) {
        $CallerPSCmdlet.ShouldProcess(
            $resourceDescription,
            $Action
        ) | Out-Null

        return
    }

    # Custom confirmation (defaults to No)
    if (-not $Force) {
        $choices = [System.Management.Automation.Host.ChoiceDescription[]]@(
            (New-Object System.Management.Automation.Host.ChoiceDescription(
                '&Yes', 'Proceed with update'
            )),
            (New-Object System.Management.Automation.Host.ChoiceDescription(
                '&No', 'Cancel update'
            ))
        )

		# Build confirmation message
		$confirmationMessage = "{0} on {1}?" -f $Action, $resourceDescription
		
		$selection = $Host.UI.PromptForChoice(
			"Confirm Cloud Resource Update",
			$confirmationMessage,
			$choices,
			1
		)

        if ($selection -ne 0) {
            Write-Verbose "Operation cancelled."
            return
        }
    }

    # Execute API update
    try {
        Write-Verbose "$Method $Uri"

        $response = Invoke-CloudApiRequest `
            -Uri $Uri `
            -Method $Method `
            -Body $Body `
            -ErrorAction Stop

        if ($SuccessMessage) {
            Write-Host $SuccessMessage -ForegroundColor Green
        }
        else {
            Write-Host "$resourceDescription updated successfully." -ForegroundColor Green
        }

        return $response
    }
    catch {
        if ($_.Exception.Message -match "not found|does not exist") {
            Write-Warning "$resourceDescription not found."
            return
        }

        throw
    }
}


