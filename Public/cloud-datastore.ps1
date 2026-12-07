function Get-CloudDatastore {
    <#
    .SYNOPSIS
        Gets datastores from the Cloud Server.

    .DESCRIPTION
        Retrieves cloud datastores and converts capacity values
        to the requested unit. Automatically handles token refresh.

    .PARAMETER Name
        Optional. Filter by datastore name.

    .PARAMETER ID
        Optional. Filter by datastore ID.

    .PARAMETER Graph
        Display datastore capacity with visual percentage graphs.

    .PARAMETER B
        Display storage in Bytes.

    .PARAMETER KB
        Display storage in Kilobytes.

    .PARAMETER MB
        Display storage in Megabytes.

    .PARAMETER GB
        Display storage in Gigabytes (default).

    .PARAMETER TB
        Display storage in Terabytes.

    .PARAMETER PB
        Display storage in Petabytes.

    .PARAMETER EB
        Display storage in Exabytes.

    .EXAMPLE
		# Get all datastores with values in default unit, Gigabytes
        Get-CloudDatastore
        
    .EXAMPLE
		# Get a specific datastore with values in default unit, Gigabytes
        Get-CloudDatastore -ID 5
        
    .EXAMPLE
		# Get the usage of all datastores and graph them with values in default unit, Gigabytes
        Get-CloudDatastore -Graph
        
    .EXAMPLE
		# Get the usage of a datastore by name and graph it with values in default unit, Gigabytes
        Get-CloudDatastore -Name "default" -Graph
        
    .EXAMPLE
		# Get the usage of all datastores in Terabytes and graph them
        Get-CloudDatastore -Graph -TB
    #>

    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$Name,

        [Parameter(Mandatory = $false)]
        [int]$ID,

        [Parameter(Mandatory = $false)]
        [switch]$Graph,

        [Parameter(Mandatory = $false)]
        [switch]$B,

        [Parameter(Mandatory = $false)]
        [switch]$KB,

        [Parameter(Mandatory = $false)]
        [switch]$MB,

        [Parameter(Mandatory = $false)]
        [switch]$GB,

        [Parameter(Mandatory = $false)]
        [switch]$TB,

        [Parameter(Mandatory = $false)]
        [switch]$PB,

        [Parameter(Mandatory = $false)]
        [switch]$EB
    )

    # Determine the requested unit
    $unitSwitches = @('B', 'KB', 'MB', 'GB', 'TB', 'PB', 'EB')

    $selectedUnits = @(
        $unitSwitches | Where-Object {
            $PSBoundParameters.ContainsKey($_) -and
            $PSBoundParameters[$_]
        }
    )

    if ($selectedUnits.Count -gt 1) {
        throw "Only one storage unit may be specified."
    }

    $targetUnit = if ($selectedUnits.Count -eq 1) {
        $selectedUnits[0]
    }
    else {
        'GB'
    }

    # Conversion factors from MB (API native unit)
    $conversionFactors = @{
        'B'  = @{ factor = 1048576.0;          decimals = 0; format = 'N0' }
        'KB' = @{ factor = 1024.0;             decimals = 0; format = 'N0' }
        'MB' = @{ factor = 1.0;                decimals = 2; format = 'N2' }
        'GB' = @{ factor = 1.0/1024;           decimals = 2; format = 'N2' }
        'TB' = @{ factor = 1.0/1048576;        decimals = 4; format = 'N4' }
        'PB' = @{ factor = 1.0/1073741824;     decimals = 6; format = 'N6' }
        'EB' = @{ factor = 1.0/1099511627776;  decimals = 8; format = 'N8' }
    }

    $unitConfig = $conversionFactors[$targetUnit]
    $unitSuffix = $targetUnit.ToLowerInvariant()

    # Retrieve datastores
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/datastore"
    $response = Invoke-CloudApiRequest -Uri $uri -Method Get

    $Datastores = @($response.datastore) |
        Where-Object { $null -ne $_ }

    # Apply filters
    if ($PSBoundParameters.ContainsKey('ID')) {
        $Datastores = @(
            $Datastores | Where-Object { $_.id -eq $ID }
        )
    }

    if ($Name) {
        $Datastores = @(
            $Datastores | Where-Object { $_.name -match $Name }
        )
    }

    # Convert datastore capacities for ALL output modes
    $convertedDatastores = @(
        foreach ($ds in $Datastores) {

            # Preserve the original datastore properties
            $newDs = $ds.PSObject.Copy()

            # Calculate utilization BEFORE rounding capacities
            $percent = 0

            if ($null -ne $ds.total_mb -and $ds.total_mb -gt 0) {
                $percent = [math]::Round(
                    ([double]$ds.used_mb / [double]$ds.total_mb) * 100
                )
            }

            # Convert capacity values
            $capacityFields = @('total', 'free', 'used')

            foreach ($field in $capacityFields) {

                $originalProperty = "${field}_mb"
                $newProperty = "${field}_${unitSuffix}"

                $originalValue = $ds.$originalProperty

                if ($null -ne $originalValue) {
                    $convertedValue = [math]::Round(
                        ([double]$originalValue * $unitConfig.factor),
                        $unitConfig.decimals
                    )
                }
                else {
                    $convertedValue = $null
                }

                # Remove the original MB property
                $newDs.PSObject.Properties.Remove($originalProperty)

                # Add the converted property
                $newDs | Add-Member `
                    -NotePropertyName $newProperty `
                    -NotePropertyValue $convertedValue `
                    -Force
            }

            # Include unit and utilization in object output
            $newDs | Add-Member `
                -NotePropertyName 'capacity_unit' `
                -NotePropertyValue $targetUnit `
                -Force

            $newDs | Add-Member `
                -NotePropertyName 'usage_percent' `
                -NotePropertyValue $percent `
                -Force

            $newDs
        }
    )

    # Graph output
    if ($Graph) {

        Write-Host ("=" * 70)

        foreach ($ds in $convertedDatastores) {

            $totalProperty = "total_${unitSuffix}"
            $freeProperty = "free_${unitSuffix}"
            $usedProperty = "used_${unitSuffix}"

            # Skip datastores without capacity information
            if ($null -eq $ds.$totalProperty -or
                $ds.$totalProperty -eq 0) {
                continue
            }

            $usedFormatted = "{0:$($unitConfig.format)}" -f $ds.$usedProperty
            $totalFormatted = "{0:$($unitConfig.format)}" -f $ds.$totalProperty
            $freeFormatted = "{0:$($unitConfig.format)}" -f $ds.$freeProperty

            Write-Host "`nDatastore: $($ds.name) (ID: $($ds.id))" -ForegroundColor Cyan

            Write-Host "  Type: $($ds.type) | State: $($ds.state)" -ForegroundColor Gray

            Write-Host "  capacity " -NoNewline

            Show-PercentageGraph -percent $ds.usage_percent

            Write-Host (
                " - {0} / {1} {2} ({3} free)" -f `
                $usedFormatted,
                $totalFormatted,
                $targetUnit,
                $freeFormatted
            )

            if ($ds.images -and $ds.images.Count -gt 0) {
                Write-Host "  Images: $($ds.images.Count)" -ForegroundColor Gray
            }
        }

        Write-Host ""
    }
    else {
        # Return converted objects to the pipeline
        return $convertedDatastores
    }
}

function Enable-CloudDatastore {
    <#
    .SYNOPSIS
        Enables a datastore on the Cloud Server.
    
    .DESCRIPTION
        Enables the specified datastore. Automatically handles token refresh.
		   
    .PARAMETER ID
        Required. Filter by Datastore ID
    
    .EXAMPLE
		# Enable a specific datastore
        Enable-CloudDatastore -ID 5
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$Name,
		
        [Parameter(Mandatory = $false)]
        [Nullable[int]]$ID
    )

        $enablejson = @{
            enable = $true
        }
    $uri = "$($script:CloudConnection.BaseUri)/manifold-api/v2/cloud/datastore/${ID}/enable"
    $response = Invoke-CloudApiRequest -Uri $Uri -Method PATCH -Body $enablejson
    return $response

}









