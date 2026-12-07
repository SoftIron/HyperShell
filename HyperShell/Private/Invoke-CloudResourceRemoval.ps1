function Invoke-CloudResourceRemovalOld {
    <#
    .SYNOPSIS
        Private helper function to handle resource removal with confirmation.
    
    .DESCRIPTION
        Centralizes the ShouldProcess logic and deletion workflow for cloud resources.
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
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$GetResourceScript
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
    if ($CallerPSCmdlet.ShouldProcess("$ResourceType ID $ID ($resourceName)", "Remove $ResourceType")) {
        Write-Verbose "Removing $ResourceType ID ${ID}: $resourceName"
        
        try {
            $response = Invoke-CloudApiRequest -Uri $Uri -Method Delete
            Write-Host "$ResourceType $ID removed successfully." -ForegroundColor Green
            return $response
        }
        catch {
            if ($_.Exception.Message -match "not found|does not exist") {
                Write-Warning "$ResourceType $ID not found or already deleted."
                return
            }
            else {
                throw
            }
        }
    }
}

function Invoke-CloudResourceRemoval {
    <#
    .SYNOPSIS
        Private helper for removing Cloud resources.

    .DESCRIPTION
        Centralizes resource removal, confirmation, and API requests.

        Supports DELETE by default, as well as PUT, PATCH, and POST
        for resources removed by modifying their configuration.

        Supports resources with or without numeric IDs.

        Interactive confirmation defaults to No.

    .PARAMETER CallerPSCmdlet
        PSCmdlet object from the calling function.

    .PARAMETER ResourceType
        Type of resource being removed.

    .PARAMETER ID
        Optional numeric resource ID.

    .PARAMETER Uri
        API endpoint.

    .PARAMETER Method
        HTTP method. Defaults to Delete.

    .PARAMETER Body
        Optional request body.

    .PARAMETER GetResourceScript
        Optional script block to retrieve resource information.

    .PARAMETER SuccessMessage
        Optional custom success message.

    .PARAMETER Force
        Bypasses the custom confirmation prompt.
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

        [Parameter(Mandatory = $false)]
        [ValidateSet('Delete', 'Put', 'Patch', 'Post')]
        [string]$Method = 'Delete',

        [Parameter(Mandatory = $false)]
        [AllowNull()]
        [object]$Body,

        [Parameter(Mandatory = $false)]
        [scriptblock]$GetResourceScript,

        [Parameter(Mandatory = $false)]
        [string]$SuccessMessage,

        [Parameter(Mandatory = $false)]
        [switch]$Force
    )

    # ------------------------------------------------------------
    # 1. Build resource description
    # ------------------------------------------------------------

    $resourceDescription = $ResourceType

    if ($PSBoundParameters.ContainsKey('ID')) {
        $resourceDescription += " ID $ID"
    }

    # ------------------------------------------------------------
    # 2. Retrieve resource details if requested
    # ------------------------------------------------------------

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

    # ------------------------------------------------------------
    # 3. Respect -WhatIf
    # ------------------------------------------------------------

    if ($CallerPSCmdlet.WhatIfPreference) {
        $CallerPSCmdlet.ShouldProcess(
            $resourceDescription,
            "Remove $ResourceType"
        ) | Out-Null

        return
    }

    # ------------------------------------------------------------
    # 4. Confirmation (defaults to No)
    # ------------------------------------------------------------

    if (-not $Force) {
        $choices = [System.Management.Automation.Host.ChoiceDescription[]]@(
            (New-Object System.Management.Automation.Host.ChoiceDescription(
                '&Yes', 'Proceed with removal'
            )),
            (New-Object System.Management.Automation.Host.ChoiceDescription(
                '&No', 'Cancel removal'
            ))
        )

        $confirmationMessage = "Remove {0}?" -f $resourceDescription

        $selection = $Host.UI.PromptForChoice(
            "Confirm Cloud Resource Removal",
            $confirmationMessage,
            $choices,
            1
        )

        if ($selection -ne 0) {
            Write-Verbose "Removal cancelled."
            return
        }
    }

    # ------------------------------------------------------------
    # 5. Execute API request
    # ------------------------------------------------------------

    try {
        Write-Verbose "$Method $Uri"

        $requestParams = @{
            Uri         = $Uri
            Method      = $Method
            ErrorAction = 'Stop'
        }

        if ($PSBoundParameters.ContainsKey('Body')) {
            $requestParams.Body = $Body
        }

        $response = Invoke-CloudApiRequest @requestParams

        if ($SuccessMessage) {
            Write-Host $SuccessMessage -ForegroundColor Green
        }
        else {
            Write-Host "$resourceDescription removal request completed." -ForegroundColor Green
        }

        return $response
    }
    catch {
        if ($_.Exception.Message -match "not found|does not exist") {
            Write-Warning "$resourceDescription not found or already removed."
            return
        }

        throw
    }
}

