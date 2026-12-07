function Get-CloudComputeFailoverCapacity {
    <#
    .SYNOPSIS
        Analyzes cluster compute capacity for N-X redundancy (multiple host failure scenario).
    
    .DESCRIPTION
        Calculates whether the cluster can sustain the failure of its largest host(s)
        per architecture type (x86_64, aarch64, etc.). Shows current usage vs 
        remaining capacity if the biggest host(s) in each architecture group fail.
        
    .PARAMETER Detailed
        Optional. Show detailed per-host breakdown.
        
    .PARAMETER Graph
        Optional. Display visual graphs of current and post-failure capacity.
        
    .PARAMETER FailedHosts
        Optional. Number of largest hosts to simulate failing (default: 1).
        For example, 2 tests N-2 redundancy (can survive 2 host failures).
        
    .EXAMPLE
		# Get the failover capacity for each cluster
        Get-CloudFailoverCapacity
        
    .EXAMPLE
		# Get the failover capacity for each cluster and display it graphically 
        Get-CloudFailoverCapacity -Graph
        
    .EXAMPLE
        # Test N-2 redundancy (can survive 2 host failures) and display it graphically 
        Get-CloudFailoverCapacity -FailedHosts 2 -Graph
        
    .EXAMPLE
        # Test N-3 redundancy (can survive 3 host failures) and display detailed information
        Get-CloudFailoverCapacity -FailedHosts 3 -Detailed
    #>
    
    [CmdletBinding()]
    param(
        [Parameter()]
        [switch]$Detailed,
        
        [Parameter()]
        [switch]$Graph,
        
        [Parameter()]
        [ValidateRange(1, 10)]
        [int]$FailedHosts = 1
    )
    
    Write-Verbose "Retrieving host information..."
    $hosts = Get-CloudHost
    
    if (-not $hosts) {
        Write-Error "No hosts found"
        return
    }
    
    # Parse host data and group by architecture
    $hostData = foreach ($h in $hosts) {
        # Extract architecture from template_text
        if ($h.template_text -match 'ARCH\s*=\s*(\S+)') {
            $arch = $matches[1]
        } else {
            $arch = "unknown"
        }
        
        # Get CPU and memory capacity (convert KB to GB for memory)
        $cpuTotal = $h.host_share.total_cpu
        $memTotal = [math]::Round($h.host_share.total_mem / 1048576, 2)  # KB to GB
        
        # Get current usage (note: cpuusage is lowercase!)
        $cpuUsed = $h.host_share.cpuusage
        $memUsed = [math]::Round($h.host_share.mem_usage / 1048576, 2)  # KB to GB
        
        # Get state
        $stateMap = @{
            0 = "INIT"
            1 = "MONITORING_MONITORED"
            2 = "MONITORED"
            3 = "ERROR"
            4 = "DISABLED"
            5 = "MONITORING_ERROR"
            6 = "MONITORING_INIT"
            7 = "MONITORING_DISABLED"
            8 = "OFFLINE"
        }
        $state = $stateMap[$h.state]
        
        [PSCustomObject]@{
            HostID = $h.id
            HostName = $h.name
            Architecture = $arch
            State = $state
            StateCode = $h.state
            CPUTotal = $cpuTotal
            CPUUsed = $cpuUsed
            MemoryTotalGB = $memTotal
            MemoryUsedGB = $memUsed
        }
    }
    
    # Filter to only online/monitored hosts (state 2 = MONITORED)
    $activeHosts = $hostData | Where-Object { $_.StateCode -eq 2 }
    
    if (-not $activeHosts) {
        Write-Warning "No active monitored hosts found"
        return
    }
    
    # Group by architecture
    $archGroups = $activeHosts | Group-Object Architecture
    
    $results = foreach ($archGroup in $archGroups) {
        $arch = $archGroup.Name
        $hostsInArch = $archGroup.Group
        
        # Calculate totals
        $totalCPU = ($hostsInArch | Measure-Object -Property CPUTotal -Sum).Sum
        $totalMemory = ($hostsInArch | Measure-Object -Property MemoryTotalGB -Sum).Sum
        $usedCPU = ($hostsInArch | Measure-Object -Property CPUUsed -Sum).Sum
        $usedMemory = ($hostsInArch | Measure-Object -Property MemoryUsedGB -Sum).Sum
        
        # Find largest N hosts (by combined CPU and memory capacity)
        $largestHosts = $hostsInArch | Sort-Object @{
            Expression = { $_.CPUTotal + ($_.MemoryTotalGB * 10) }
            Descending = $true
        } | Select-Object -First $FailedHosts
        
        # Calculate capacity lost from failed hosts
        $lostCPU = ($largestHosts | Measure-Object -Property CPUTotal -Sum).Sum
        $lostMemory = ($largestHosts | Measure-Object -Property MemoryTotalGB -Sum).Sum
        
        # Calculate remaining capacity without failed hosts
        $remainingCPU = $totalCPU - $lostCPU
        $remainingMemory = $totalMemory - $lostMemory
        
        # CRITICAL: If there are fewer hosts than FailedHosts, we cannot survive
        if ($hostsInArch.Count -le $FailedHosts) {
            $cpuCanSurvive = $false
            $memoryCanSurvive = $false
            $canSurvive = $false
        }
        else {
            # Check if we can survive the failure
            $cpuCanSurvive = $usedCPU -le $remainingCPU
            $memoryCanSurvive = $usedMemory -le $remainingMemory
            $canSurvive = $cpuCanSurvive -and $memoryCanSurvive
        }
        
        # Calculate headroom percentages
        $cpuHeadroomPercent = if ($remainingCPU -gt 0) { 
            [math]::Round((($remainingCPU - $usedCPU) / $remainingCPU) * 100, 1) 
        } else { 0 }
        
        $memoryHeadroomPercent = if ($remainingMemory -gt 0) { 
            [math]::Round((($remainingMemory - $usedMemory) / $remainingMemory) * 100, 1) 
        } else { 0 }
        
        # Calculate post-failure utilization percentages
        $postFailureCPUPercent = if ($remainingCPU -gt 0) {
            [math]::Round(($usedCPU / $remainingCPU) * 100, 1)
        } else { 100 }
        
        $postFailureMemoryPercent = if ($remainingMemory -gt 0) {
            [math]::Round(($usedMemory / $remainingMemory) * 100, 1)
        } else { 100 }
        
        [PSCustomObject]@{
            Architecture = $arch
            HostCount = $hostsInArch.Count
            FailedHostCount = $FailedHosts
            TotalCPU = $totalCPU
            UsedCPU = $usedCPU
            TotalMemoryGB = [math]::Round($totalMemory, 2)
            UsedMemoryGB = [math]::Round($usedMemory, 2)
            FailedHosts = $largestHosts
            LostCPU = $lostCPU
            LostMemoryGB = [math]::Round($lostMemory, 2)
            RemainingCPU = $remainingCPU
            RemainingMemoryGB = [math]::Round($remainingMemory, 2)
            CanSurviveFailure = $canSurvive
            CPUCanSurvive = $cpuCanSurvive
            MemoryCanSurvive = $memoryCanSurvive
            CPUHeadroomPercent = $cpuHeadroomPercent
            MemoryHeadroomPercent = $memoryHeadroomPercent
            CPUUtilizationPercent = if ($totalCPU -gt 0) { [math]::Round(($usedCPU / $totalCPU) * 100, 1) } else { 0 }
            MemoryUtilizationPercent = if ($totalMemory -gt 0) { [math]::Round(($usedMemory / $totalMemory) * 100, 1) } else { 0 }
            PostFailureCPUPercent = $postFailureCPUPercent
            PostFailureMemoryPercent = $postFailureMemoryPercent
        }
    }
    
    # Display formatted output
    $redundancyLevel = "N-$FailedHosts"
    Write-Host "=============================================================================" -ForegroundColor Cyan
    Write-Host "CLUSTER COMPUTE-ONLY FAILOVER CAPACITY ANALYSIS ($redundancyLevel Redundancy)" -ForegroundColor Cyan
    Write-Host "=============================================================================`n" -ForegroundColor Cyan
    
    foreach ($result in $results) {
        $statusColor = if ($result.CanSurviveFailure) { "Green" } else { "Red" }
        $statusText = if ($result.CanSurviveFailure) { "CAN SURVIVE" } else { "CANNOT SURVIVE" }
        
        Write-Host "Architecture: " -NoNewline
        Write-Host "$($result.Architecture)" -ForegroundColor Yellow
        Write-Host "Status: " -NoNewline
        Write-Host $statusText -ForegroundColor $statusColor
        Write-Host ""
        
        Write-Host "  Current State:"
        Write-Host "    Active Hosts: $($result.HostCount)"
        
        # Add warning for insufficient hosts
        if ($result.HostCount -le $FailedHosts) {
            Write-Host "    WARNING: Only $($result.HostCount) host(s) - cannot survive $FailedHosts host failure(s)!" -ForegroundColor Red
        }
        
        if ($Graph) {
            # Current state graphs
            Write-Host "    Current CPU      " -NoNewline
            Show-PercentageGraph -percent ([int]$result.CPUUtilizationPercent)
            Write-Host " $([math]::Round($result.CPUUtilizationPercent, 1))% - $($result.UsedCPU) / $($result.TotalCPU) threads"
            
            Write-Host "    Current Memory   " -NoNewline
            Show-PercentageGraph -percent ([int]$result.MemoryUtilizationPercent)
            Write-Host " $([math]::Round($result.MemoryUtilizationPercent, 1))% - $($result.UsedMemoryGB) / $($result.TotalMemoryGB) GB"
        }
        else {
            Write-Host "    Total CPU: $($result.TotalCPU) threads | Used: $($result.UsedCPU) ($($result.CPUUtilizationPercent)%)"
            Write-Host "    Total Memory: $($result.TotalMemoryGB) GB | Used: $($result.UsedMemoryGB) GB ($($result.MemoryUtilizationPercent)%)"
        }
        
        Write-Host ""
        
        Write-Host "  Largest Host(s) (Failure Scenario):"
        foreach ($host in $result.FailedHosts) {
            Write-Host "    Host: $($host.HostName) (ID: $($host.HostID)) - $($host.CPUTotal) CPU, $($host.MemoryTotalGB) GB RAM"
        }
        Write-Host "    Total Lost: $($result.LostCPU) CPU threads, $($result.LostMemoryGB) GB RAM"
        Write-Host ""
        
        Write-Host "  After $FailedHosts Host Failure$(if($FailedHosts -gt 1){'s'}):"
        
        if ($Graph) {
            # Post-failure graphs
            Write-Host "    Remaining CPU    " -NoNewline
            if ($result.HostCount -le $FailedHosts) {
                Show-PercentageGraph -percent 0
                Write-Host " INSUFFICIENT REDUNDANCY - 0 / 0 threads" -ForegroundColor Red
            }
            else {
                Show-PercentageGraph -percent ([int]$result.PostFailureCPUPercent)
                $color = if ($result.CPUCanSurvive) { "Green" } else { "Red" }
                Write-Host " $([math]::Round($result.PostFailureCPUPercent, 1))% - $($result.UsedCPU) / $($result.RemainingCPU) threads" -ForegroundColor $color
            }
            
            Write-Host "    Remaining Memory " -NoNewline
            if ($result.HostCount -le $FailedHosts) {
                Show-PercentageGraph -percent 0
                Write-Host " INSUFFICIENT REDUNDANCY - 0 / 0 GB" -ForegroundColor Red
            }
            else {
                Show-PercentageGraph -percent ([int]$result.PostFailureMemoryPercent)
                $color = if ($result.MemoryCanSurvive) { "Green" } else { "Red" }
                Write-Host " $([math]::Round($result.PostFailureMemoryPercent, 1))% - $($result.UsedMemoryGB) / $($result.RemainingMemoryGB) GB" -ForegroundColor $color
            }
        }
        else {
            Write-Host "    Remaining CPU: $($result.RemainingCPU) threads" -NoNewline
            if ($result.HostCount -le $FailedHosts) {
                Write-Host " INSUFFICIENT REDUNDANCY" -ForegroundColor Red
            }
            elseif ($result.CPUCanSurvive) {
                Write-Host " (Headroom: $($result.CPUHeadroomPercent)%)" -ForegroundColor Green
            } else {
                Write-Host " INSUFFICIENT" -ForegroundColor Red
            }
            
            Write-Host "    Remaining Memory: $($result.RemainingMemoryGB) GB" -NoNewline
            if ($result.HostCount -le $FailedHosts) {
                Write-Host " INSUFFICIENT REDUNDANCY" -ForegroundColor Red
            }
            elseif ($result.MemoryCanSurvive) {
                Write-Host " (Headroom: $($result.MemoryHeadroomPercent)%)" -ForegroundColor Green
            } else {
                Write-Host " INSUFFICIENT" -ForegroundColor Red
            }
        }
        
        Write-Host "`n---------------------------------------------------------------------"
    }
    
    Write-Host ""
    
    # Show detailed host breakdown if requested
    if ($Detailed) {
        Write-Host "`nDETAILED HOST BREAKDOWN:" -ForegroundColor Cyan
        Write-Host "=====================================================================`n" -ForegroundColor Cyan
        
        foreach ($archGroup in $archGroups) {
            Write-Host "Architecture: $($archGroup.Name)" -ForegroundColor Yellow
            $archGroup.Group | Format-Table HostID, HostName, State, CPUTotal, CPUUsed, MemoryTotalGB, MemoryUsedGB -AutoSize
        }
    }
    
    # Return the data objects for further processing
    return $results
}

function Convert-ToBase64 {
    <#
    .SYNOPSIS
        Converts a string or file to Base64 encoding.
    
    .DESCRIPTION
        Encodes a string or file content to Base64 format. Useful for encoding
        credentials, file contents, or other data that needs to be transmitted
        as text.
        
    .PARAMETER String
        String to encode to Base64.
        
    .PARAMETER Path
        Path to a file to encode to Base64.
        
    .PARAMETER Encoding
        Text encoding to use (default: UTF8). Options: UTF8, ASCII, Unicode, UTF32.
        
    .EXAMPLE
        # Encode a simple string
        Convert-ToBase64 -String "Hello World"
        
    .EXAMPLE
        # Encode credentials
        Convert-ToBase64 -String "username:password"
        
    .EXAMPLE
        # Encode from pipeline
        "My secret text" | Convert-ToBase64
        
    .EXAMPLE
        # Encode a file
        Convert-ToBase64 -Path "C:\config.txt"
        
    .EXAMPLE
        # Encode with different encoding
        Convert-ToBase64 -String "Special chars: éàü" -Encoding Unicode
    #>
    
    [CmdletBinding(DefaultParameterSetName = 'String')]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ParameterSetName = 'String')]
        [string]$String,
        
        [Parameter(Mandatory = $true, ParameterSetName = 'File')]
        [ValidateScript({Test-Path $_ -PathType Leaf})]
        [string]$Path,
        
        [Parameter()]
        [ValidateSet('UTF8', 'ASCII', 'Unicode', 'UTF32', 'UTF7')]
        [string]$Encoding = 'UTF8'
    )
    
    process {
        try {
            if ($PSCmdlet.ParameterSetName -eq 'File') {
                # Read file as bytes
                $bytes = [System.IO.File]::ReadAllBytes($Path)
            }
            else {
                # Convert string to bytes using specified encoding
                $bytes = [System.Text.Encoding]::$Encoding.GetBytes($String)
            }
            
            # Convert to Base64
            $base64 = [System.Convert]::ToBase64String($bytes)
            
            return $base64
        }
        catch {
            Write-Error "Failed to convert to Base64: $_"
            throw
        }
    }
}

function Convert-FromBase64 {
    <#
    .SYNOPSIS
        Converts a Base64 encoded string back to plain text or saves to file.
    
    .DESCRIPTION
        Decodes a Base64 encoded string back to its original format. Can output
        as a string or save binary content to a file.
        
    .PARAMETER Base64String
        Base64 encoded string to decode.
        
    .PARAMETER OutFile
        Optional. Path to save the decoded content as a file (for binary data).
        
    .PARAMETER Encoding
        Text encoding to use when converting to string (default: UTF8).
        Options: UTF8, ASCII, Unicode, UTF32.
        
    .EXAMPLE
        # Decode a Base64 string
        Convert-FromBase64 -Base64String "SGVsbG8gV29ybGQ="
        
    .EXAMPLE
        # Decode from pipeline
        "SGVsbG8gV29ybGQ=" | Convert-FromBase64
        
    .EXAMPLE
        # Decode and save to file
        Convert-FromBase64 -Base64String "..." -OutFile "C:\decoded.bin"
        
    .EXAMPLE
        # Decode with different encoding
        Convert-FromBase64 -Base64String "..." -Encoding Unicode
        
    .EXAMPLE
        # Round-trip example
        $encoded = "Secret message" | Convert-ToBase64
        $decoded = $encoded | Convert-FromBase64
        # $decoded now contains "Secret message"
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [string]$Base64String,
        
        [Parameter()]
        [string]$OutFile,
        
        [Parameter()]
        [ValidateSet('UTF8', 'ASCII', 'Unicode', 'UTF32', 'UTF7')]
        [string]$Encoding = 'UTF8'
    )
    
    process {
        try {
            # Convert from Base64 to bytes
            $bytes = [System.Convert]::FromBase64String($Base64String)
            
            if ($OutFile) {
                # Save to file
                [System.IO.File]::WriteAllBytes($OutFile, $bytes)
                Write-Host "Decoded content saved to: $OutFile" -ForegroundColor Green
            }
            else {
                # Convert bytes to string using specified encoding
                $decodedString = [System.Text.Encoding]::$Encoding.GetString($bytes)
                return $decodedString
            }
        }
        catch {
            Write-Error "Failed to convert from Base64: $_"
            throw
        }
    }
}

function New-CloudTenant {
    <#
    .SYNOPSIS
        Creates a complete tenant setup with groups, admin user, network, and ACLs.
    
    .DESCRIPTION
        Orchestrates the creation of a new cloud tenant including:
        - Admin group (<tenant>-admins)
        - Users group (<tenant>-users)
        - Admin user account (<tenant>-admin)
        - Network (<tenant>-NET-01)
        - ACLs for group permissions
    
    .PARAMETER TenantName
        Required. Name of the tenant. This will be used as a prefix for all resources.
    
    .PARAMETER AdminPassword
        Required. Password for the admin user account.
    
    .PARAMETER ClusterID
        Required. Cluster ID where the network will be created.
    
    .PARAMETER NetworkConfig
        Optional. Hashtable containing network configuration in OpenNebula template format.
        Use OpenNebula template keys (e.g., BRIDGE, BRIDGE_TYPE, VN_MAD, GATEWAY, NETWORK_MASK, DNS, VLAN, VLAN_ID).
        Note: NAME is automatically set to <tenant>-NET-01
        
        To avoid VLAN conflicts, either:
        - Set VLAN = "NO" (no VLAN tagging)
        - Set VLAN_ID = "100" (use specific VLAN, omit VLAN key or set VLAN = "YES")
    
    .PARAMETER SkipNetwork
        Optional. Skip network creation.
    
    .PARAMETER PassThru
        Optional. Returns an object with all created resource IDs.
    
    .EXAMPLE
		# Create a new tenant
        New-CloudTenant -TenantName "Acme" -AdminPassword "SecureP@ss123" -ClusterID 0
        
    .EXAMPLE
        # Create tenant with custom network config (OpenNebula template format)
        $networkConfig = @{
            BRIDGE = "br0"
            BRIDGE_TYPE = "linux"
            VN_MAD = "fw"
            GATEWAY = "192.168.10.1"
            NETWORK_MASK = "255.255.255.0"
            DNS = "8.8.8.8 8.8.4.4"
            VLAN = "NO"
        }
        New-CloudTenant -TenantName "Contoso" -AdminPassword "P@ssw0rd" -ClusterID 0 -NetworkConfig $networkConfig -PassThru
        
    .EXAMPLE
        # Create tenant with a specific VLAN and network
        $networkConfig = @{
            BRIDGE = "br0"
            VLAN_ID = "100"
            GATEWAY = "10.100.0.1"
            NETWORK_MASK = "255.255.0.0"
        }
        New-CloudTenant -TenantName "VlanTenant" -AdminPassword "P@ssw0rd" -ClusterID 0 -NetworkConfig $networkConfig
        
    .EXAMPLE
        # Create a new tenant without a network
        New-CloudTenant -TenantName "TestCorp" -AdminPassword "Test123!" -ClusterID 0 -SkipNetwork
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true)]
        [ValidatePattern('^[a-zA-Z0-9_-]+$')]
        [string]$TenantName,
        
        [Parameter(Mandatory = $true)]
        [string]$AdminPassword,
        
        [Parameter(Mandatory = $true)]
        [int]$ClusterID,
        
        [Parameter(Mandatory = $false)]
        [hashtable]$NetworkConfig,
        
        [Parameter(Mandatory = $false)]
        [switch]$SkipNetwork,
        
        [Parameter(Mandatory = $false)]
        [switch]$PassThru
    )
    
    process {
        if ($PSCmdlet.ShouldProcess("Tenant '$TenantName'", "Create complete tenant infrastructure")) {
            
            $results = [PSCustomObject]@{
                TenantName = $TenantName
                AdminGroupID = $null
                UsersGroupID = $null
                AdminUserID = $null
                NetworkID = $null
                ACLs = @()
                Errors = @()
            }
            
            Write-Host "`n=== Creating Tenant: $TenantName ===" -ForegroundColor Cyan
            Write-Host ("=" * 60)
            
            # Step 1: Create Admin Group
            Write-Host "`n[1/6] Creating admin group: ${TenantName}-admins" -ForegroundColor Yellow
            try {
                $adminGroup = New-CloudGroup -Name "${TenantName}-admins" -Confirm:$false
                # Extract ID from the returned object
                $adminGroupId = if ($adminGroup -is [int]) { $adminGroup } else { $adminGroup.id }
                $results.AdminGroupID = $adminGroupId
                Write-Host "  [OK] Admin group created (ID: $adminGroupId)" -ForegroundColor Green
                
                # Clean up any auto-created ACLs for this group
                $adminGroupEncoded = [long]0x200000000 + $adminGroupId
                $autoAcls = Get-CloudACL | Where-Object { $_.user -eq $adminGroupEncoded }
                if ($autoAcls) {
                    Write-Host "  [INFO] Removing $($autoAcls.Count) auto-created ACL(s)..." -ForegroundColor Gray
                    $autoAcls | ForEach-Object {
                        Remove-CloudACL -ID $_.id -Confirm:$false | Out-Null
                    }
                }
            }
            catch {
                $results.Errors += "Failed to create admin group: $_"
                Write-Error "Failed to create admin group: $_"
                if ($PassThru) { return $results }
                throw
            }
            
            # Step 2: Create Users Group
            Write-Host "`n[2/6] Creating users group: ${TenantName}-users" -ForegroundColor Yellow
            try {
                $usersGroup = New-CloudGroup -Name "${TenantName}-users" -Confirm:$false
                # Extract ID from the returned object
                $usersGroupId = if ($usersGroup -is [int]) { $usersGroup } else { $usersGroup.id }
                $results.UsersGroupID = $usersGroupId
                Write-Host "  [OK] Users group created (ID: $usersGroupId)" -ForegroundColor Green
                
                # Clean up any auto-created ACLs for this group
                $usersGroupEncoded = [long]0x200000000 + $usersGroupId
                $autoAcls = Get-CloudACL | Where-Object { $_.user -eq $usersGroupEncoded }
                if ($autoAcls) {
                    Write-Host "  [INFO] Removing $($autoAcls.Count) auto-created ACL(s)..." -ForegroundColor Gray
                    $autoAcls | ForEach-Object {
                        Remove-CloudACL -ID $_.id -Confirm:$false | Out-Null
                    }
                }
            }
            catch {
                $results.Errors += "Failed to create users group: $_"
                Write-Error "Failed to create users group: $_"
                if ($PassThru) { return $results }
                throw
            }
            
            # Step 3: Create Admin User
            Write-Host "`n[3/6] Creating admin user: ${TenantName}-admin" -ForegroundColor Yellow
            try {
                $adminUser = New-CloudUser -Username "${TenantName}-admin" `
                                             -Password $AdminPassword `
                                             -GroupIDs @($adminGroupId) `
                                             -Confirm:$false
                # Extract ID from the returned object
                $adminUserId = if ($adminUser -is [int]) { $adminUser } else { $adminUser.id }
                $results.AdminUserID = $adminUserId
                Write-Host "  [OK] Admin user created (ID: $adminUserId)" -ForegroundColor Green
                
                # Make the admin user an admin of the admin group
                Write-Host "  [-->] Making user admin of ${TenantName}-admins group..." -ForegroundColor Gray
                New-CloudGroupAdmin -ID $adminGroupId -User $adminUserId -Confirm:$false | Out-Null
                Write-Host "  [OK] User promoted to group admin" -ForegroundColor Green
            }
            catch {
                $results.Errors += "Failed to create admin user: $_"
                Write-Error "Failed to create admin user: $_"
                if ($PassThru) { return $results }
                throw
            }
            
            # Step 4: Create Network (if not skipped)
            if (-not $SkipNetwork) {
                Write-Host "`n[4/6] Creating network: ${TenantName}-NET-01" -ForegroundColor Yellow
                try {
                    # Build template string from network config
                    $templateComponents = @()
                    $templateComponents += "NAME = `"${TenantName}-NET-01`""
                    
                    if ($NetworkConfig) {
                        # User provided custom config - use all provided values
                        foreach ($key in $NetworkConfig.Keys) {
                            $value = $NetworkConfig[$key]
                            # Handle values that need quotes
                            if ($key -in @('NAME', 'DNS', 'DESCRIPTION')) {
                                $templateComponents += "$key = `"$value`""
                            }
                            else {
                                $templateComponents += "$key = $value"
                            }
                        }
                    }
                    else {
                        # Default network configuration
                        $templateComponents += "BRIDGE = br0"
                        $templateComponents += "BRIDGE_TYPE = linux"
                        $templateComponents += "VN_MAD = fw"
                        $templateComponents += "VLAN = NO"  # Explicitly set to NO to avoid storage network conflict
                    }
                    
                    $templateText = $templateComponents -join "`n"
                    
                    Write-Verbose "Network template:`n$templateText"
                    
                    $network = New-CloudNetwork -ClusterID $ClusterID -TemplateText $templateText -Confirm:$false
                    # Extract ID from the returned object
                    $networkId = if ($network -is [int]) { $network } else { $network.id }
                    $results.NetworkID = $networkId
                    Write-Host "  [OK] Network created (ID: $networkId)" -ForegroundColor Green
                }
                catch {
                    $results.Errors += "Failed to create network: $_"
                    Write-Warning "Failed to create network: $_"
                    Write-Host "  [WARNING] Continuing with ACL creation..." -ForegroundColor Yellow
                }
            }
            else {
                Write-Host "`n[4/6] Skipping network creation" -ForegroundColor Gray
            }
            
            # Step 5: Create ACLs for Admin Group
            Write-Host "`n[5/6] Creating ACLs for admin group" -ForegroundColor Yellow
            
            # Create single ACL for all resource types with group-owned selector
            # Note: We include DATASTORE here too, even though it will use @GID selector
            # If this fails due to DATASTORE infrastructure restriction, we'll handle it
            try {
                $adminResourceTypes = @("VM", "IMAGE", "TEMPLATE", "NET", "DOCUMENT", "SECGROUP", "DATASTORE")
                
                Write-Host "  [-->] Granting admin group access to group-owned resources..." -ForegroundColor Gray
                $adminAcl = New-CloudACL -GroupID $adminGroupId `
                                         -ResourceType $adminResourceTypes `
                                         -ResourceGroupID $adminGroupId `
                                         -Rights "USE","MANAGE","ADMIN","CREATE" `
                                         -ZoneID 0 `
                                         -Verbose:$false
                $results.ACLs += $adminAcl
                Write-Host "  [OK] Admin ACL created for group-owned resources (zone 0)" -ForegroundColor Green
            }
            catch {
                # If DATASTORE causes issues, try without it
                if ($_.Exception.Message -match "DATASTORE") {
                    Write-Host "  [INFO] DATASTORE not supported with group selector, retrying without it..." -ForegroundColor Yellow
                    
                    try {
                        $adminResourceTypes = @("VM", "IMAGE", "TEMPLATE", "NET", "DOCUMENT", "SECGROUP")
                        
                        $adminAcl = New-CloudACL -GroupID $adminGroupId `
                                                 -ResourceType $adminResourceTypes `
                                                 -ResourceGroupID $adminGroupId `
                                                 -Rights "USE","MANAGE","ADMIN","CREATE" `
                                                 -ZoneID 0 `
                                                 -Verbose:$false
                        $results.ACLs += $adminAcl
                        Write-Host "  [OK] Admin ACL created (without DATASTORE)" -ForegroundColor Green
                    }
                    catch {
                        if ($_.Exception.Message -match "already exists") {
                            Write-Host "  [INFO] ACL already exists (skipped)" -ForegroundColor Cyan
                        }
                        else {
                            $results.Errors += "Failed to create admin ACL: $_"
                            Write-Warning "Failed to create admin ACL: $_"
                        }
                    }
                }
                elseif ($_.Exception.Message -match "already exists") {
                    Write-Host "  [INFO] ACL already exists (skipped)" -ForegroundColor Cyan
                }
                else {
                    $results.Errors += "Failed to create admin ACL: $_"
                    Write-Warning "Failed to create admin ACL: $_"
                }
            }
            
            # Step 6: Create ACLs for Users Group
            Write-Host "`n[6/6] Creating ACLs for users group" -ForegroundColor Yellow
            try {
                # Users group gets USE access to group-owned resources only (must use specific zone, not AllZones)
                $userResourceTypes = @("VM", "IMAGE", "TEMPLATE", "NET")
                
                Write-Host "  [-->] Granting users group USE access to group-owned resources..." -ForegroundColor Gray
                $userAcl = New-CloudACL -GroupID $usersGroupId `
                                       -ResourceType $userResourceTypes `
                                       -ResourceGroupID $usersGroupId `
                                       -Rights "USE" `
                                       -ZoneID 0 `
                                       -Verbose:$false
                $results.ACLs += $userAcl
                Write-Host "  [OK] Users ACL created for group-owned resources (zone 0)" -ForegroundColor Green
            }
            catch {
                # Check if it's an "already exists" error
                if ($_.Exception.Message -match "already exists") {
                    Write-Host "  [INFO] ACL already exists (skipped)" -ForegroundColor Cyan
                }
                else {
                    $results.Errors += "Failed to create users ACL: $_"
                    Write-Warning "Failed to create users ACL: $_"
                }
            }
            
            # Summary
            Write-Host "`n=== Tenant Creation Summary ===" -ForegroundColor Cyan
            Write-Host ("=" * 60)
            Write-Host "Tenant Name:     " -NoNewline; Write-Host $TenantName -ForegroundColor White
            Write-Host "Admin Group:     " -NoNewline; Write-Host "${TenantName}-admins (ID: $($results.AdminGroupID))" -ForegroundColor White
            Write-Host "Users Group:     " -NoNewline; Write-Host "${TenantName}-users (ID: $($results.UsersGroupID))" -ForegroundColor White
            Write-Host "Admin User:      " -NoNewline; Write-Host "${TenantName}-admin (ID: $($results.AdminUserID))" -ForegroundColor White
            if ($results.NetworkID) {
                Write-Host "Network:         " -NoNewline; Write-Host "${TenantName}-NET-01 (ID: $($results.NetworkID))" -ForegroundColor White
            }
            Write-Host "ACLs Created:    " -NoNewline; Write-Host $results.ACLs.Count -ForegroundColor White
            
            if ($results.Errors.Count -gt 0) {
                Write-Host "`nErrors encountered:" -ForegroundColor Red
                $results.Errors | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
            }
            else {
                Write-Host "`n[SUCCESS] Tenant created successfully!" -ForegroundColor Green
            }
            
            # Important note about resource ownership
            if ($results.NetworkID) {
                Write-Host "`n[IMPORTANT] Network Ownership:" -ForegroundColor Yellow
                Write-Host "The network was created by admin and is owned by admin." -ForegroundColor Gray
                Write-Host "To make it owned by the tenant group, run:" -ForegroundColor Gray
                Write-Host "  Update-CloudNetworkOwner -ID $($results.NetworkID) -UserID $($results.AdminUserID) -GroupID $($results.AdminGroupID)" -ForegroundColor Cyan
				
				Update-CloudNetworkOwner -ID $($results.NetworkID) -UserID $($results.AdminUserID) -GroupID $($results.AdminGroupID) -Confirm:$false
				#Resolve-CloudNetwork -ID $($results.NetworkID) -Confirm:$false
            }
            
            if ($PassThru) {
                return $results
            }
        }
    }
}

function New-CloudTenantNetwork {
    <#
    .SYNOPSIS
        Adds an additional network to an existing tenant.
    
    .DESCRIPTION
        Creates a new network for an existing tenant with proper naming convention
        and optional ACL configuration.
    
    .PARAMETER TenantName
        Required. Name of the existing tenant.
    
    .PARAMETER NetworkNumber
        Optional. Network number suffix (default: next available number).
    
    .PARAMETER ClusterID
        Required. Cluster ID where the network will be created.
    
    .PARAMETER NetworkConfig
        Optional. Hashtable containing network configuration in OpenNebula template format.
        Use OpenNebula template keys (e.g., BRIDGE, BRIDGE_TYPE, VN_MAD, GATEWAY, NETWORK_MASK, DNS, VLAN, VLAN_ID).
        Note: NAME is automatically set based on TenantName and NetworkNumber
        
        To avoid VLAN conflicts, either:
        - Set VLAN = "NO" (no VLAN tagging)
        - Set VLAN_ID = "100" (use specific VLAN)
    
    .PARAMETER ConfigureACLs
        Optional. If specified, configures ACLs for the admin and users groups.
    
    .PARAMETER PassThru
        Optional. Returns the created network object.
    
    .EXAMPLE
		# Create a new tenant network
        New-CloudTenantNetwork -TenantName "Acme" -ClusterID 0
        
    .EXAMPLE
        # Create network with VLAN="NO" to avoid storage network conflict
        $networkConfig = @{
            BRIDGE = "br1"
            GATEWAY = "192.168.20.1"
            NETWORK_MASK = "255.255.255.0"
            VLAN = "NO"
        }
        New-CloudTenantNetwork -TenantName "Acme" -NetworkNumber 2 -ClusterID 0 -NetworkConfig $networkConfig -ConfigureACLs
        
    .EXAMPLE
        # Create network with specific VLAN
        $networkConfig = @{
            BRIDGE = "br0"
            VLAN_ID = "200"
        }
        New-CloudTenantNetwork -TenantName "Acme" -ClusterID 0 -NetworkConfig $networkConfig
        
    .EXAMPLE
        $network = New-CloudTenantNetwork -TenantName "Acme" -ClusterID 0 -PassThru
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='Medium')]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TenantName,
        
        [Parameter(Mandatory = $false)]
        [int]$NetworkNumber,
        
        [Parameter(Mandatory = $true)]
        [int]$ClusterID,
        
        [Parameter(Mandatory = $false)]
        [hashtable]$NetworkConfig,
        
        [Parameter(Mandatory = $false)]
        [switch]$ConfigureACLs,
        
        [Parameter(Mandatory = $false)]
        [switch]$PassThru
    )
    
    process {
        # Determine network number
        if (-not $NetworkNumber) {
            # Find existing tenant networks
            $existingNetworks = Get-CloudNetwork | Where-Object { $_.name -match "^${TenantName}-NET-(\d+)$" }
            
            if ($existingNetworks) {
                $numbers = $existingNetworks | ForEach-Object {
                    if ($_.name -match "^${TenantName}-NET-(\d+)$") {
                        [int]$matches[1]
                    }
                }
                $NetworkNumber = ($numbers | Measure-Object -Maximum).Maximum + 1
            }
            else {
                $NetworkNumber = 1
            }
        }
        
        $networkName = "${TenantName}-NET-{0:D2}" -f $NetworkNumber
        
        if ($PSCmdlet.ShouldProcess($networkName, "Create tenant network")) {
            Write-Host "`nCreating network: $networkName" -ForegroundColor Yellow
            
            try {
                # Build template string from network config
                $templateComponents = @()
                $templateComponents += "NAME = `"$networkName`""
                
                if ($NetworkConfig) {
                    # User provided custom config - use all provided values
                    foreach ($key in $NetworkConfig.Keys) {
                        $value = $NetworkConfig[$key]
                        # Skip NAME if provided in config, we already set it
                        if ($key -eq 'NAME') { continue }
                        
                        # Handle values that need quotes
                        if ($key -in @('DNS', 'DESCRIPTION')) {
                            $templateComponents += "$key = `"$value`""
                        }
                        else {
                            $templateComponents += "$key = $value"
                        }
                    }
                }
                else {
                    # Default configuration
                    $templateComponents += "BRIDGE = br0"
                    $templateComponents += "BRIDGE_TYPE = linux"
                    $templateComponents += "VN_MAD = fw"
                    $templateComponents += "VLAN = NO"  # Explicitly set to NO to avoid storage network conflict
                }
                
                $templateText = $templateComponents -join "`n"
                
                Write-Verbose "Network template:`n$templateText"
                
                $network = New-CloudNetwork -ClusterID $ClusterID -TemplateText $templateText -Confirm:$false
                Write-Host "[OK] Network created successfully" -ForegroundColor Green
                
                # Configure ACLs if requested
                if ($ConfigureACLs) {
                    Write-Host "`nConfiguring ACLs for tenant groups..." -ForegroundColor Yellow
                    
                    # Find tenant groups
                    $adminGroup = Get-CloudGroup | Where-Object { $_.name -eq "${TenantName}-admins" }
                    $usersGroup = Get-CloudGroup | Where-Object { $_.name -eq "${TenantName}-users" }
                    
                    if ($adminGroup) {
                        Write-Host "  [-->] Granting admin group access to group-owned networks..." -ForegroundColor Gray
                        try {
                            New-CloudACL -GroupID $adminGroup.id `
                                       -ResourceType "NET" `
                                       -ResourceGroupID $adminGroup.id `
                                       -Rights "USE","MANAGE","ADMIN" `
                                       -ZoneID 0 `
                                       -Verbose:$false | Out-Null
                            Write-Host "  [OK] Admin group ACL configured (group-owned only, zone 0)" -ForegroundColor Green
                        }
                        catch {
                            if ($_.Exception.Message -match "already exists") {
                                Write-Host "  [INFO] ACL already exists" -ForegroundColor Cyan
                            }
                            else {
                                Write-Warning "Failed to create admin ACL: $_"
                            }
                        }
                    }
                    
                    if ($usersGroup) {
                        Write-Host "  [-->] Granting users group access to group-owned networks..." -ForegroundColor Gray
                        try {
                            New-CloudACL -GroupID $usersGroup.id `
                                       -ResourceType "NET" `
                                       -ResourceGroupID $usersGroup.id `
                                       -Rights "USE" `
                                       -ZoneID 0 `
                                       -Verbose:$false | Out-Null
                            Write-Host "  [OK] Users group ACL configured (group-owned only, zone 0)" -ForegroundColor Green
                        }
                        catch {
                            if ($_.Exception.Message -match "already exists") {
                                Write-Host "  [INFO] ACL already exists" -ForegroundColor Cyan
                            }
                            else {
                                Write-Warning "Failed to create users ACL: $_"
                            }
                        }
                    }
                }
                
                if ($PassThru) {
                    return $network
                }
                else {
                    # Extract and return just the ID
                    if ($network -is [int]) {
                        return $network
                    }
                    else {
                        return $network.id
                    }
                }
            }
            catch {
                Write-Error "Failed to create tenant network: $_"
                throw
            }
        }
    }
}

function New-CloudTenantUser {
    <#
    .SYNOPSIS
        Adds a new user to an existing tenant.
    
    .DESCRIPTION
        Creates a new user and adds them to the specified tenant's users group.
        Optionally can add them to the admin group as well.
    
    .PARAMETER TenantName
        Required. Name of the existing tenant.
    
    .PARAMETER Username
        Required. Username for the new user.
    
    .PARAMETER Password
        Required. Password for the new user.
    
    .PARAMETER MakeAdmin
        Optional. If specified, adds the user to the admin group instead of users group.
    
    .PARAMETER PassThru
        Optional. Returns the created user object.
    
    .EXAMPLE
		# Create a new tenant user 
        New-CloudTenantUser -TenantName "Acme" -Username "jdoe" -Password "SecureP@ss"
        
    .EXAMPLE
		# Create a new tenant admin user 
        New-CloudTenantUser -TenantName "Acme" -Username "admin2" -Password "SecureP@ss" -MakeAdmin
        
    .EXAMPLE
		# Create a new tenant user, saving the results to a variable for passthrough to another function
        $user = New-CloudTenantUser -TenantName "Acme" -Username "jsmith" -Password "P@ssw0rd" -PassThru
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='Medium')]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TenantName,
        
        [Parameter(Mandatory = $true)]
        [string]$Username,
        
        [Parameter(Mandatory = $true)]
        [string]$Password,
        
        [Parameter(Mandatory = $false)]
        [switch]$MakeAdmin,
        
        [Parameter(Mandatory = $false)]
        [switch]$PassThru
    )
    
    process {
        if ($PSCmdlet.ShouldProcess("User '$Username' in tenant '$TenantName'", "Create tenant user")) {
            
            # Find tenant groups
            $groupName = if ($MakeAdmin) { "${TenantName}-admins" } else { "${TenantName}-users" }
            $group = Get-CloudGroup | Where-Object { $_.name -eq $groupName }
            
            if (-not $group) {
                Write-Error "Tenant group '$groupName' not found. Please create the tenant first with New-CloudTenant."
                return
            }
            
            Write-Host "`nCreating user: $Username" -ForegroundColor Yellow
            Write-Host "  Adding to group: $groupName" -ForegroundColor Gray
            
            try {
                $userParams = @{
                    Username = $Username
                    Password = $Password
                    GroupIDs = @($group.id)
                    Confirm = $false
                }
                
                $user = New-CloudUser @userParams
                # Extract ID from the returned object
                $userId = if ($user -is [int]) { $user } else { $user.id }
                
                Write-Host "[OK] User created successfully (ID: $userId)" -ForegroundColor Green
                
                # If making admin, promote to group admin
                if ($MakeAdmin) {
                    Write-Host "  [-->] Promoting to group admin..." -ForegroundColor Gray
                    New-CloudGroupAdmin -ID $group.id -User $userId -Confirm:$false | Out-Null
                    Write-Host "  [OK] User promoted to group admin" -ForegroundColor Green
                }
                
                if ($PassThru) {
                    # Return the full user object if it's not already
                    if ($user -is [int]) {
                        return Get-CloudUser -ID $user
                    }
                    else {
                        return $user
                    }
                }
                else {
                    return $userId
                }
            }
            catch {
                Write-Error "Failed to create tenant user: $_"
                throw
            }
        }
    }
}

function Get-CloudTenant {
    <#
    .SYNOPSIS
        Gets information about a tenant's resources.
    
    .DESCRIPTION
        Retrieves and displays all resources associated with a tenant, including
        groups, users, networks, and ACLs.
    
    .PARAMETER TenantName
        Required. Name of the tenant to query.
    
    .PARAMETER IncludeACLs
        Optional. Include detailed ACL information.
    
    .EXAMPLE
		# Get tenants matching a name string
        Get-CloudTenant -TenantName "Acme"
        
    .EXAMPLE
		# Get tenants matching a specific name string and also return the associated ACLs
        Get-CloudTenant -TenantName "Acme" -IncludeACLs
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TenantName,
        
        [Parameter(Mandatory = $false)]
        [switch]$IncludeACLs
    )
    
    process {
        Write-Host "`n=== Tenant: $TenantName ===" -ForegroundColor Cyan
        Write-Host ("=" * 60)
        
        $tenantInfo = [PSCustomObject]@{
            TenantName = $TenantName
            Groups = @()
            Users = @()
            Networks = @()
            ACLs = @()
        }
        
        # Get Groups
        Write-Host "`nGroups:" -ForegroundColor Yellow
        $groups = Get-CloudGroup | Where-Object { $_.name -like "${TenantName}-*" }
        if ($groups) {
            $groups | ForEach-Object {
                Write-Host "  - $($_.name) (ID: $($_.id))" -ForegroundColor White
                $tenantInfo.Groups += $_
            }
        }
        else {
            Write-Host "  (none found)" -ForegroundColor Gray
        }
        
        # Get Users
        Write-Host "`nUsers:" -ForegroundColor Yellow
        if ($groups) {
            $groupIds = $groups.id
            $allUsers = Get-CloudUser
            $tenantUsers = @()
            
            foreach ($user in $allUsers) {
                # User object has 'groups' property, not 'gids'
                $userGroupIds = $user.groups
                # Check if user is in any of the tenant groups
                foreach ($gid in $groupIds) {
                    if ($userGroupIds -contains $gid) {
                        $tenantUsers += $user
                        break
                    }
                }
            }
            
            if ($tenantUsers.Count -gt 0) {
                $tenantUsers | ForEach-Object {
                    # Get group names for display
                    $groupNames = ($_.groups | ForEach-Object { 
                        $gid = $_
                        ($groups | Where-Object { $_.id -eq $gid }).name 
                    } | Where-Object { $_ }) -join ", "
                    Write-Host "  - $($_.name) (ID: $($_.id)) - Groups: $groupNames" -ForegroundColor White
                    $tenantInfo.Users += $_
                }
            }
            else {
                Write-Host "  (none found)" -ForegroundColor Gray
            }
        }
        else {
            Write-Host "  (no groups found)" -ForegroundColor Gray
        }
        
        # Get Networks
        Write-Host "`nNetworks:" -ForegroundColor Yellow
        $networks = Get-CloudNetwork | Where-Object { $_.name -like "${TenantName}-NET-*" }
        if ($networks) {
            $networks | ForEach-Object {
                Write-Host "  - $($_.name) (ID: $($_.id))" -ForegroundColor White
                $tenantInfo.Networks += $_
            }
        }
        else {
            Write-Host "  (none found)" -ForegroundColor Gray
        }
        
        # Get ACLs if requested
        if ($IncludeACLs -and $groups) {
            Write-Host "`nACLs:" -ForegroundColor Yellow
            $groupIds = $groups.id
            $allAcls = Get-CloudACL
            
            $tenantAcls = $allAcls | Where-Object {
                # Check if the ACL applies to any of our tenant groups
                $aclString = $_.string
                $groupIds | ForEach-Object {
                    $groupId = $_
                    if ($aclString -match "@$groupId\b") {
                        return $true
                    }
                }
            }
            
            if ($tenantAcls) {
                $tenantAcls | ForEach-Object {
                    Write-Host "  - ACL $($_.id): $($_.string)" -ForegroundColor White
                    $tenantInfo.ACLs += $_
                }
            }
            else {
                Write-Host "  (none found)" -ForegroundColor Gray
            }
        }
        
        Write-Host ""
        
        return $tenantInfo
    }
}

function Set-CloudTenantResourceOwnership {
    <#
    .SYNOPSIS
        Changes ownership of tenant resources to the tenant admin user and group.
    
    .DESCRIPTION
        Updates the ownership of networks, VMs, images, and templates to be owned by
        the tenant's admin user and admin group. This ensures ACLs work correctly.
    
    .PARAMETER TenantName
        Required. Name of the tenant.
    
    .PARAMETER ResourceType
        Optional. Type of resources to update ownership for.
        Valid values: Network, VM, Image, Template, All
        Default: All
    
    .EXAMPLE
		# Update the required permissions for all tenant-owned resources
        Set-CloudTenantResourceOwnership -TenantName "Contoso"
        
    .EXAMPLE
		# Update the required permissions for tenant-owned network resources
        Set-CloudTenantResourceOwnership -TenantName "Contoso" -ResourceType "Network"
        
    .EXAMPLE
        # After creating a tenant, fix ownership
        New-CloudTenant -TenantName "Acme" -AdminPassword "P@ss" -ClusterID 0
        Set-CloudTenantResourceOwnership -TenantName "Acme"
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TenantName,
        
        [Parameter(Mandatory = $false)]
        [ValidateSet('Network', 'VM', 'Image', 'Template', 'All')]
        [string]$ResourceType = 'All'
    )
    
    process {
        Write-Host "`n=== Setting Resource Ownership for Tenant: $TenantName ===" -ForegroundColor Cyan
        Write-Host ("=" * 60)
        
        # Get tenant info
        $tenantInfo = Get-CloudTenant -TenantName $TenantName
        
        if ($tenantInfo.Groups.Count -eq 0) {
            Write-Error "Tenant '$TenantName' not found. No groups found with that name."
            return
        }
        
        # Find admin group and admin user
        $adminGroup = $tenantInfo.Groups | Where-Object { $_.name -eq "${TenantName}-admins" }
        
        if (-not $adminGroup) {
            Write-Error "Admin group '${TenantName}-admins' not found."
            return
        }
        
        # Find admin user (first user in admin group)
        $adminUser = $tenantInfo.Users | Where-Object { 
            $_.groups -contains $adminGroup.id 
        } | Select-Object -First 1
        
        if (-not $adminUser) {
            Write-Error "No admin user found in '${TenantName}-admins' group."
            return
        }
        
        Write-Host "Admin User:  $($adminUser.name) (ID: $($adminUser.id))" -ForegroundColor White
        Write-Host "Admin Group: $($adminGroup.name) (ID: $($adminGroup.id))" -ForegroundColor White
        Write-Host ""
        
        $updated = 0
        $errors = 0
        
        # Update Network ownership
        if ($ResourceType -in @('Network', 'All')) {
            Write-Host "Updating Network ownership..." -ForegroundColor Yellow
            foreach ($network in $tenantInfo.Networks) {
                if ($PSCmdlet.ShouldProcess("Network '$($network.name)' (ID: $($network.id))", "Change ownership to user $($adminUser.id) and group $($adminGroup.id)")) {
                    try {
                        Update-CloudNetworkOwner -ID $network.id -UserID $adminUser.id -GroupID $adminGroup.id -Confirm:$false | Out-Null
                        Write-Host "  [OK] Updated: $($network.name)" -ForegroundColor Green
                        $updated++
                    }
                    catch {
                        Write-Warning "  [ERROR] Failed to update $($network.name): $_"
                        $errors++
                    }
                }
            }
        }
        
        # Update VM ownership
        if ($ResourceType -in @('VM', 'All')) {
            Write-Host "`nUpdating VM ownership..." -ForegroundColor Yellow
            $vms = Get-CloudVM | Where-Object { $_.name -like "${TenantName}*" }
            foreach ($vm in $vms) {
                if ($PSCmdlet.ShouldProcess("VM '$($vm.name)' (ID: $($vm.id))", "Change ownership to user $($adminUser.id) and group $($adminGroup.id)")) {
                    try {
                        Update-CloudVMOwner -ID $vm.id -UserID $adminUser.id -GroupID $adminGroup.id -Confirm:$false | Out-Null
                        Write-Host "  [OK] Updated: $($vm.name)" -ForegroundColor Green
                        $updated++
                    }
                    catch {
                        Write-Warning "  [ERROR] Failed to update $($vm.name): $_"
                        $errors++
                    }
                }
            }
        }
        
        # Update Image ownership
        if ($ResourceType -in @('Image', 'All')) {
            Write-Host "`nUpdating Image ownership..." -ForegroundColor Yellow
            $images = Get-CloudImage | Where-Object { $_.name -like "${TenantName}*" }
            foreach ($image in $images) {
                if ($PSCmdlet.ShouldProcess("Image '$($image.name)' (ID: $($image.id))", "Change ownership to user $($adminUser.id) and group $($adminGroup.id)")) {
                    try {
                        Update-CloudImageOwner -ID $image.id -UserID $adminUser.id -GroupID $adminGroup.id -Confirm:$false | Out-Null
                        Write-Host "  [OK] Updated: $($image.name)" -ForegroundColor Green
                        $updated++
                    }
                    catch {
                        Write-Warning "  [ERROR] Failed to update $($image.name): $_"
                        $errors++
                    }
                }
            }
        }
        
        # Update Template ownership
        if ($ResourceType -in @('Template', 'All')) {
            Write-Host "`nUpdating Template ownership..." -ForegroundColor Yellow
            $templates = Get-CloudTemplate | Where-Object { $_.name -like "${TenantName}*" }
            foreach ($template in $templates) {
                if ($PSCmdlet.ShouldProcess("Template '$($template.name)' (ID: $($template.id))", "Change ownership to user $($adminUser.id) and group $($adminGroup.id)")) {
                    try {
                        Update-CloudTemplateOwner -ID $template.id -UserID $adminUser.id -GroupID $adminGroup.id -Confirm:$false | Out-Null
                        Write-Host "  [OK] Updated: $($template.name)" -ForegroundColor Green
                        $updated++
                    }
                    catch {
                        Write-Warning "  [ERROR] Failed to update $($template.name): $_"
                        $errors++
                    }
                }
            }
        }
        
        Write-Host "`n=== Summary ===" -ForegroundColor Cyan
        Write-Host "Resources updated: $updated" -ForegroundColor Green
        if ($errors -gt 0) {
            Write-Host "Errors: $errors" -ForegroundColor Red
        }
    }
}

function Remove-CloudTenant {
    <#
    .SYNOPSIS
        Removes a tenant and all its resources.
    
    .DESCRIPTION
        Removes all tenant resources in the correct order:
        1. Networks
        2. Users
        3. Groups
        4. ACLs (automatically cleaned up when groups are deleted)
    
    .PARAMETER TenantName
        Required. Name of the tenant to remove.
    
    .PARAMETER Force
        Optional. Skip confirmation prompts.
    
    .EXAMPLE
		# Remove a tenant by name
        Remove-CloudTenant -TenantName "Contoso"
        
    .EXAMPLE
		# Remove a tenant by name, bypassing confirmation prompt
        Remove-CloudTenant -TenantName "Contoso" -Force
        
    .EXAMPLE
		# Simulate the removal of a tenant
        Remove-CloudTenant -TenantName "Contoso" -WhatIf
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TenantName,
        
        [Parameter(Mandatory = $false)]
        [switch]$Force
    )
    
    process {
        Write-Host "`n=== Removing Tenant: $TenantName ===" -ForegroundColor Cyan
        Write-Host ("=" * 60)
        
        # Get tenant info
        $tenantInfo = Get-CloudTenant -TenantName $TenantName
        
        if ($tenantInfo.Groups.Count -eq 0) {
            Write-Error "Tenant '$TenantName' not found. No groups found with that name."
            return
        }
        
        # Show what will be deleted
        Write-Host "`nThe following resources will be deleted:" -ForegroundColor Yellow
        Write-Host "  Groups: $($tenantInfo.Groups.Count)" -ForegroundColor White
        foreach ($group in $tenantInfo.Groups) {
            Write-Host "    - $($group.name) (ID: $($group.id))" -ForegroundColor Gray
        }
        
        Write-Host "  Users: $($tenantInfo.Users.Count)" -ForegroundColor White
        foreach ($user in $tenantInfo.Users) {
            Write-Host "    - $($user.name) (ID: $($user.id))" -ForegroundColor Gray
        }
        
        Write-Host "  Networks: $($tenantInfo.Networks.Count)" -ForegroundColor White
        foreach ($network in $tenantInfo.Networks) {
            Write-Host "    - $($network.name) (ID: $($network.id))" -ForegroundColor Gray
        }
        
        # Confirm deletion
        $confirmMessage = "Are you sure you want to delete tenant '$TenantName' and all its resources?"
        if ($Force) {
            $confirmed = $true
        }
        elseif ($PSCmdlet.ShouldProcess("Tenant '$TenantName' and all its resources", "Delete")) {
            $confirmed = $true
        }
        else {
            $confirmed = $false
        }
        
        if (-not $confirmed) {
            Write-Host "`nDeletion cancelled." -ForegroundColor Yellow
            return
        }
        
        $deleted = @{
            Networks = 0
            Users = 0
            Groups = 0
        }
        $errors = @()
        
        # Step 1: Delete Networks
        if ($tenantInfo.Networks.Count -gt 0) {
            Write-Host "`n[1/3] Deleting networks..." -ForegroundColor Yellow
            foreach ($network in $tenantInfo.Networks) {
                try {
                    Remove-CloudNetwork -ID $network.id -Confirm:$false | Out-Null
                    Write-Host "  [OK] Deleted: $($network.name)" -ForegroundColor Green
                    $deleted.Networks++
                }
                catch {
                    $errorMsg = "Failed to delete network $($network.name): $_"
                    Write-Warning "  [ERROR] $errorMsg"
                    $errors += $errorMsg
                }
            }
        }
        else {
            Write-Host "`n[1/3] No networks to delete" -ForegroundColor Gray
        }
        
        # Step 2: Delete Users
        if ($tenantInfo.Users.Count -gt 0) {
            Write-Host "`n[2/3] Deleting users..." -ForegroundColor Yellow
            foreach ($user in $tenantInfo.Users) {
                try {
                    Remove-CloudUser -ID $user.id -Confirm:$false | Out-Null
                    Write-Host "  [OK] Deleted: $($user.name)" -ForegroundColor Green
                    $deleted.Users++
                }
                catch {
                    $errorMsg = "Failed to delete user $($user.name): $_"
                    Write-Warning "  [ERROR] $errorMsg"
                    $errors += $errorMsg
                }
            }
        }
        else {
            Write-Host "`n[2/3] No users to delete" -ForegroundColor Gray
        }
        
        # Step 3: Delete Groups (ACLs are automatically cleaned up)
        Write-Host "`n[3/3] Deleting groups..." -ForegroundColor Yellow
        foreach ($group in $tenantInfo.Groups) {
            try {
                Remove-CloudGroup -ID $group.id -Confirm:$false | Out-Null
                Write-Host "  [OK] Deleted: $($group.name)" -ForegroundColor Green
                $deleted.Groups++
            }
            catch {
                $errorMsg = "Failed to delete group $($group.name): $_"
                Write-Warning "  [ERROR] $errorMsg"
                $errors += $errorMsg
            }
        }
        
        # Summary
        Write-Host "`n=== Deletion Summary ===" -ForegroundColor Cyan
        Write-Host ("=" * 60)
        Write-Host "Networks deleted: $($deleted.Networks)" -ForegroundColor Green
        Write-Host "Users deleted:    $($deleted.Users)" -ForegroundColor Green
        Write-Host "Groups deleted:   $($deleted.Groups)" -ForegroundColor Green
        
        if ($errors.Count -gt 0) {
            Write-Host "`nErrors encountered: $($errors.Count)" -ForegroundColor Red
            $errors | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
        }
        else {
            Write-Host "`n[SUCCESS] Tenant '$TenantName' deleted successfully!" -ForegroundColor Green
        }
    }
}

function Repair-CloudTenantACLs {
    <#
    .SYNOPSIS
        Removes bad ACLs and recreates correct ones for a tenant.
    
    .DESCRIPTION
        Deletes all existing ACLs for a tenant and recreates them correctly
        with proper group-owned resource selectors.
    
    .PARAMETER TenantName
        Required. Name of the tenant to fix.
    
    .EXAMPLE
        # Repair the ACLs for TENANT1
        Repair-CloudTenantACLs -TenantName "TENANT1"
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TenantName
    )
    
    process {
        Write-Host "`n=== Repairing ACLs for Tenant: $TenantName ===" -ForegroundColor Cyan
        Write-Host ("=" * 60)
        
        # Get tenant info
        $tenantInfo = Get-CloudTenant -TenantName $TenantName
        
        if ($tenantInfo.Groups.Count -eq 0) {
            Write-Error "Tenant '$TenantName' not found."
            return
        }
        
        # Find admin and users groups
        $adminGroup = $tenantInfo.Groups | Where-Object { $_.name -eq "${TenantName}-admins" }
        $usersGroup = $tenantInfo.Groups | Where-Object { $_.name -eq "${TenantName}-users" }
        
        if (-not $adminGroup) {
            Write-Error "Admin group not found."
            return
        }
        
        Write-Host "Admin Group: $($adminGroup.name) (ID: $($adminGroup.id))" -ForegroundColor White
        if ($usersGroup) {
            Write-Host "Users Group: $($usersGroup.name) (ID: $($usersGroup.id))" -ForegroundColor White
        }
        
        # Step 1: Find and delete existing ACLs for these groups
        Write-Host "`n[1/3] Finding existing ACLs..." -ForegroundColor Yellow
        
        $adminGroupEncoded = [long]0x200000000 + $adminGroup.id  # This is @GID encoding
        $allAcls = Get-CloudACL
        
        $adminAcls = $allAcls | Where-Object { $_.user -eq $adminGroupEncoded }
        
        if ($adminAcls) {
            Write-Host "Found $($adminAcls.Count) ACL(s) for admin group:" -ForegroundColor Gray
            $adminAcls | ForEach-Object {
                Write-Host "  - ACL $($_.id): $($_.string)" -ForegroundColor Gray
            }
        }
        
        $usersAcls = @()
        if ($usersGroup) {
            $usersGroupEncoded = [long]0x200000000 + $usersGroup.id
            $usersAcls = $allAcls | Where-Object { $_.user -eq $usersGroupEncoded }
            
            if ($usersAcls) {
                Write-Host "Found $($usersAcls.Count) ACL(s) for users group:" -ForegroundColor Gray
                $usersAcls | ForEach-Object {
                    Write-Host "  - ACL $($_.id): $($_.string)" -ForegroundColor Gray
                }
            }
        }
        
        # Confirm deletion
        if ($PSCmdlet.ShouldProcess("All ACLs for tenant '$TenantName'", "Delete and recreate")) {
            
            # Step 2: Delete old ACLs
            Write-Host "`n[2/3] Deleting old ACLs..." -ForegroundColor Yellow
            
            $deleted = 0
            foreach ($acl in $adminAcls) {
                try {
                    Remove-CloudACL -ID $acl.id -Confirm:$false | Out-Null
                    Write-Host "  [OK] Deleted ACL $($acl.id)" -ForegroundColor Green
                    $deleted++
                }
                catch {
                    Write-Warning "  [ERROR] Failed to delete ACL $($acl.id): $_"
                }
            }
            
            foreach ($acl in $usersAcls) {
                try {
                    Remove-CloudACL -ID $acl.id -Confirm:$false | Out-Null
                    Write-Host "  [OK] Deleted ACL $($acl.id)" -ForegroundColor Green
                    $deleted++
                }
                catch {
                    Write-Warning "  [ERROR] Failed to delete ACL $($acl.id): $_"
                }
            }
            
            Write-Host "  Deleted $deleted ACL(s)" -ForegroundColor Green
            
            # Step 3: Create new correct ACLs
            Write-Host "`n[3/3] Creating new ACLs..." -ForegroundColor Yellow
            
            # Admin group ACL - group-owned resources only
            try {
                Write-Host "  [-->] Creating admin group ACL (group-owned resources)..." -ForegroundColor Gray
                $adminAcl = New-CloudACL -GroupID $adminGroup.id `
                                        -ResourceType @("VM","IMAGE","TEMPLATE","NET","DOCUMENT","SECGROUP") `
                                        -ResourceGroupID $adminGroup.id `
                                        -Rights "USE","MANAGE","ADMIN","CREATE" `
                                        -ZoneID 0 `
                                        -Verbose:$false
                Write-Host "  [OK] Admin ACL created" -ForegroundColor Green
            }
            catch {
                Write-Warning "  [ERROR] Failed to create admin ACL: $_"
            }
            
            # Users group ACL - group-owned resources only
            if ($usersGroup) {
                try {
                    Write-Host "  [-->] Creating users group ACL (group-owned resources)..." -ForegroundColor Gray
                    $usersAcl = New-CloudACL -GroupID $usersGroup.id `
                                            -ResourceType @("VM","IMAGE","TEMPLATE","NET") `
                                            -ResourceGroupID $usersGroup.id `
                                            -Rights "USE" `
                                            -ZoneID 0 `
                                            -Verbose:$false
                    Write-Host "  [OK] Users ACL created" -ForegroundColor Green
                }
                catch {
                    Write-Warning "  [ERROR] Failed to create users ACL: $_"
                }
            }
            
            # Verify results
            Write-Host "`n=== Verification ===" -ForegroundColor Cyan
            Write-Host "New ACLs for admin group:" -ForegroundColor Yellow
            $newAdminAcls = Get-CloudACL | Where-Object { $_.user -eq $adminGroupEncoded }
            $newAdminAcls | ForEach-Object {
                Write-Host "  $($_.string)" -ForegroundColor White
            }
            
            if ($usersGroup) {
                Write-Host "`nNew ACLs for users group:" -ForegroundColor Yellow
                $newUsersAcls = Get-CloudACL | Where-Object { $_.user -eq $usersGroupEncoded }
                $newUsersAcls | ForEach-Object {
                    Write-Host "  $($_.string)" -ForegroundColor White
                }
            }
            
            Write-Host "`n[SUCCESS] ACL repair completed!" -ForegroundColor Green
            Write-Host "`nExpected ACL format:" -ForegroundColor Cyan
            Write-Host "  @$($adminGroup.id) VM+IMAGE+TEMPLATE+NET+DOCUMENT+SECGROUP/@$($adminGroup.id) USE+MANAGE+ADMIN+CREATE #0" -ForegroundColor Gray
            Write-Host "`nKey: The second '@$($adminGroup.id)' means 'resources owned by this group only'" -ForegroundColor Gray
        }
    }
}

function Get-CloudVMRecommendation {
    <#
    .SYNOPSIS
        Analyzes VM performance metrics and recommends optimal CPU and memory sizing.
    
    .DESCRIPTION
        This function retrieves VM configuration and monitoring data, analyzes utilization patterns,
        and provides rightsizing recommendations based on actual usage with appropriate headroom.
    
    .PARAMETER VMId
        The ID of the VM to analyze.
    
    .PARAMETER MonitoringPeriodHours
        Number of hours of monitoring data to analyze. Default is 24 hours.
    
    .PARAMETER CPUTargetUtilization
        Target CPU utilization percentage (0-100). Default is 70%.
        Recommendations will aim to keep peak usage below this threshold.
    
    .PARAMETER MemoryTargetUtilization
        Target memory utilization percentage (0-100). Default is 80%.
        Recommendations will aim to keep peak usage below this threshold.
    
    .PARAMETER CPUHeadroomPercent
        Additional CPU headroom buffer percentage. Default is 20%.
    
    .PARAMETER MemoryHeadroomPercent
        Additional memory headroom buffer percentage. Default is 15%.
    
    .PARAMETER MinimumCPU
        Minimum number of vCPUs to recommend. Default is 1.
    
    .PARAMETER MinimumMemoryMB
        Minimum memory in MB to recommend. Default is 1024.
    
    .PARAMETER UsePercentiles
        If specified, uses 95th percentile for peak calculations instead of maximum values.
        This helps filter out occasional spikes.
    
    .EXAMPLE
		# Analyzes VM 83 and provides sizing recommendations using default thresholds.
        Get-CloudVMRecommendation -VMId 83
    
    .EXAMPLE
		# Analyzes VM 83 using 95th percentile values with a 60% target CPU utilization.
        Get-CloudVMRecommendation -VMId 83 -UsePercentiles -CPUTargetUtilization 60
    
    .EXAMPLE
        # Analyzes VM 83 using 72 hours of monitoring data.
        Get-CloudVMRecommendation -VMId 83 -MonitoringPeriodHours 72

    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [int]$VMId,
        
        [Parameter()]
        [int]$MonitoringPeriodHours = 24,
        
        [Parameter()]
        [ValidateRange(0, 100)]
        [int]$CPUTargetUtilization = 70,
        
        [Parameter()]
        [ValidateRange(0, 100)]
        [int]$MemoryTargetUtilization = 80,
        
        [Parameter()]
        [ValidateRange(0, 100)]
        [int]$CPUHeadroomPercent = 20,
        
        [Parameter()]
        [ValidateRange(0, 100)]
        [int]$MemoryHeadroomPercent = 15,
        
        [Parameter()]
        [int]$MinimumCPU = 1,
        
        [Parameter()]
        [int]$MinimumMemoryMB = 1024,
        
        [Parameter()]
        [switch]$UsePercentiles = $true
    )
    
    process {
        try {
            Write-Verbose "Retrieving VM configuration for VM ID: $VMId"
            
            # Get VM configuration
            $vmConfig = Get-CloudVM -Id $VMId
            if (-not $vmConfig) {
                throw "VM with ID $VMId not found"
            }
            
            # Extract current configuration - try template object first, then template_text
            if ($vmConfig.template -and $vmConfig.template.vcpu -and $vmConfig.template.memory) {
                # Structured template object available
                $currentVCPU = [int]$vmConfig.template.vcpu
                $currentMemoryMB = [int]$vmConfig.template.memory
                Write-Verbose "Extracted from template object - vCPU: $currentVCPU, Memory: $currentMemoryMB MB"
            }
            elseif ($vmConfig.template_text) {
                # Parse from template_text string
                $currentVCPU = [int]($vmConfig.template_text -split "`n" | Where-Object { $_ -match "^\s*VCPU\s*=" } | ForEach-Object { ($_ -split "=")[1].Trim() })
                $currentMemoryMB = [int]($vmConfig.template_text -split "`n" | Where-Object { $_ -match "^\s*MEMORY\s*=" } | ForEach-Object { ($_ -split "=")[1].Trim() })
                Write-Verbose "Extracted from template_text - vCPU: $currentVCPU, Memory: $currentMemoryMB MB"
            }
            else {
                throw "Unable to extract VM configuration - neither template object nor template_text available"
            }
            
            if ($currentVCPU -eq 0 -or $currentMemoryMB -eq 0) {
                throw "Unable to parse VM configuration. VCPU: $currentVCPU, Memory: $currentMemoryMB"
            }
            
            # Get monitoring data
            Write-Verbose "Retrieving monitoring data for the last $MonitoringPeriodHours hours"
            $secondsToRetrieve = $MonitoringPeriodHours * 3600
            
            $monitoringData = Get-CloudVMMonitoring -Id $VMId -Seconds $secondsToRetrieve
            
            if (-not $monitoringData -or $monitoringData.Count -eq 0) {
                throw "No monitoring data available for VM $VMId"
            }
            
            Write-Verbose "Retrieved $($monitoringData.Count) monitoring samples"
            
            # Analyze CPU usage
            $cpuValues = $monitoringData | Where-Object { $_.cpu -ne $null -and $_.cpu -ge 0 } | Select-Object -ExpandProperty cpu
            
            # Determine if CPU values are already normalized or need normalization
            $maxCpuValue = ($cpuValues | Measure-Object -Maximum).Maximum
            $cpuIsTotal = $maxCpuValue -gt 100
            
            if ($cpuIsTotal) {
                # CPU appears to be reported as total percentage across all vCPUs (e.g., 400% max for 4 vCPUs)
                # Normalize to 0-100% range
                Write-Verbose "CPU values appear to be totals (max: $maxCpuValue%). Normalizing to per-VM percentage."
                $cpuValues = $cpuValues | ForEach-Object { $_ / $currentVCPU }
            }
            
            if ($UsePercentiles) {
                $cpuPeak = Get-Percentile -Values $cpuValues -Percentile 95
                $cpuAvg = ($cpuValues | Measure-Object -Average).Average
                $cpuMetricType = "95th Percentile"
            } else {
                $cpuPeak = ($cpuValues | Measure-Object -Maximum).Maximum
                $cpuAvg = ($cpuValues | Measure-Object -Average).Average
                $cpuMetricType = "Maximum"
            }
            
            # Validate CPU values are reasonable
            if ($cpuPeak -gt 100) {
                Write-Warning "CPU peak value of $cpuPeak% is unrealistic. Data may be corrupted."
            }
            
            # Analyze Memory usage (in KB from monitoring, convert to MB)
            $memoryValues = $monitoringData | Where-Object { $_.memory -ne $null -and $_.memory -gt 0 } | Select-Object -ExpandProperty memory
            $memoryValuesMB = $memoryValues | ForEach-Object { $_ / 1024 }
            
            if ($UsePercentiles) {
                $memoryPeakMB = Get-Percentile -Values $memoryValuesMB -Percentile 95
                $memoryAvgMB = ($memoryValuesMB | Measure-Object -Average).Average
                $memoryMetricType = "95th Percentile"
            } else {
                $memoryPeakMB = ($memoryValuesMB | Measure-Object -Maximum).Maximum
                $memoryAvgMB = ($memoryValuesMB | Measure-Object -Average).Average
                $memoryMetricType = "Maximum"
            }
            
            # Calculate current utilization percentages
            $currentCPUUtilization = [math]::Round($cpuPeak, 2)
            $currentMemoryUtilization = [math]::Round(($memoryPeakMB / $currentMemoryMB) * 100, 2)
            
            # Validate memory values
            if ($memoryPeakMB -gt $currentMemoryMB * 1.05) {
                Write-Warning "Memory peak ($([math]::Round($memoryPeakMB, 2)) MB) exceeds allocated memory ($currentMemoryMB MB). VM may be swapping."
            }
            
            # Calculate recommended CPU
            # Formula: (Peak CPU Usage * Current vCPUs / 100) * (100 + Headroom) / Target Utilization
            $cpuRequired = ($cpuPeak / 100) * $currentVCPU
            $cpuWithHeadroom = $cpuRequired * (1 + ($CPUHeadroomPercent / 100))
            $recommendedVCPU = [math]::Ceiling($cpuWithHeadroom / ($CPUTargetUtilization / 100))
            $recommendedVCPU = [math]::Max($recommendedVCPU, $MinimumCPU)
            
            # Calculate recommended Memory
            # Formula: Peak Memory Usage * (100 + Headroom) / Target Utilization
            $memoryWithHeadroom = $memoryPeakMB * (1 + ($MemoryHeadroomPercent / 100))
            $recommendedMemoryMB = [math]::Ceiling($memoryWithHeadroom / ($MemoryTargetUtilization / 100) / 256) * 256  # Round to nearest 256MB
            $recommendedMemoryMB = [math]::Max($recommendedMemoryMB, $MinimumMemoryMB)
            
            # Determine recommendation status
            $cpuStatus = if ($recommendedVCPU -lt $currentVCPU) {
                "Downsize"
            } elseif ($recommendedVCPU -gt $currentVCPU) {
                "Upsize"
            } else {
                "Optimal"
            }
            
            $memoryStatus = if ($recommendedMemoryMB -lt $currentMemoryMB) {
                "Downsize"
            } elseif ($recommendedMemoryMB -gt $currentMemoryMB) {
                "Upsize"
            } else {
                "Optimal"
            }
            
            # Calculate potential savings/cost
            $cpuChange = (($currentVCPU - $recommendedVCPU) / $currentVCPU) * 100
            $memoryChange = (($currentMemoryMB - $recommendedMemoryMB) / $currentMemoryMB) * 100
            
            # Create recommendation object
            $recommendation = [PSCustomObject]@{
                VMId                      = $VMId
                VMName                    = $vmConfig.name
                AnalysisPeriod            = "$MonitoringPeriodHours hours"
                SamplesAnalyzed           = $monitoringData.Count
                MetricType                = if ($UsePercentiles) { "95th Percentile" } else { "Maximum" }
                CPUDataNormalized         = $cpuIsTotal
                
                # Current Configuration
                CurrentVCPU               = $currentVCPU
                CurrentMemoryMB           = $currentMemoryMB
                
                # CPU Analysis
                CPUPeakUsage              = [math]::Round($cpuPeak, 2)
                CPUAverageUsage           = [math]::Round($cpuAvg, 2)
                CPUUtilizationPercent     = $currentCPUUtilization
                RecommendedVCPU           = $recommendedVCPU
                CPURecommendation         = $cpuStatus
                CPUChange                 = [math]::Round($cpuChange, 2)
                
                # Memory Analysis
                MemoryPeakMB              = [math]::Round($memoryPeakMB, 2)
                MemoryAverageMB           = [math]::Round($memoryAvgMB, 2)
                MemoryUtilizationPercent  = $currentMemoryUtilization
                RecommendedMemoryMB       = $recommendedMemoryMB
                MemoryRecommendation      = $memoryStatus
                MemoryChange              = [math]::Round($memoryChange, 2)
                
                # Overall Recommendation
                OverallRecommendation     = if ($cpuStatus -eq "Optimal" -and $memoryStatus -eq "Optimal") {
                    "Current sizing is optimal"
                } elseif ($cpuStatus -eq "Downsize" -or $memoryStatus -eq "Downsize") {
                    "Consider downsizing to reduce costs"
                } else {
                    "Consider upsizing to improve performance"
                }
                
                # Justification
                CPUJustification          = Get-CPUJustification -Status $cpuStatus -Current $currentVCPU -Recommended $recommendedVCPU -Peak $cpuPeak -Avg $cpuAvg
                MemoryJustification       = Get-MemoryJustification -Status $memoryStatus -Current $currentMemoryMB -Recommended $recommendedMemoryMB -Peak $memoryPeakMB -Avg $memoryAvgMB
            }
            
            return $recommendation
            
        } catch {
            Write-Error "Error analyzing VM $VMId $_"
            throw
        }
    }
}

function Get-CloudVMRecommendations {
    <#
    .SYNOPSIS
        Analyzes multiple VMs and provides sizing recommendations with summary totals.
    
    .DESCRIPTION
        Retrieves all VMs (or filtered VMs) and analyzes their performance metrics to provide
        rightsizing recommendations. Displays summary of total CPU and memory changes across all VMs.
    
    .PARAMETER VMIds
        Optional. Array of specific VM IDs to analyze. If not specified, analyzes all VMs.
    
    .PARAMETER MonitoringPeriodHours
        Number of hours of monitoring data to analyze. Default is 24 hours.
    
    .PARAMETER CPUTargetUtilization
        Target CPU utilization percentage (0-100). Default is 70%.
    
    .PARAMETER MemoryTargetUtilization
        Target memory utilization percentage (0-100). Default is 80%.
    
    .PARAMETER CPUHeadroomPercent
        Additional CPU headroom buffer percentage. Default is 20%.
    
    .PARAMETER MemoryHeadroomPercent
        Additional memory headroom buffer percentage. Default is 15%.
    
    .PARAMETER UsePercentiles
        If specified, uses 95th percentile for peak calculations instead of maximum values.
    
    .PARAMETER ShowOnlyChanges
        Only show VMs where changes are recommended (skip VMs that are already optimal).
    
    .PARAMETER ExportCSV
        Optional. Path to export the recommendations as a CSV file.
    
    .EXAMPLE
		# Analyzes all VMs with default settings.
        Get-CloudVMRecommendations
    
    .EXAMPLE
		# Analyzes all VMs using 95th percentile and shows only VMs that need changes.
        Get-CloudVMRecommendations -UsePercentiles -ShowOnlyChanges
    
    .EXAMPLE
		# Analyzes specific VMs and exports results to CSV.
        Get-CloudVMRecommendations -VMIds 83,84,85 -ExportCSV "C:\Reports\vm-recommendations.csv"
    
    .EXAMPLE
		# Analyzes all VMs with 72 hours of data and 60% CPU target.
        Get-CloudVMRecommendations -MonitoringPeriodHours 72 -CPUTargetUtilization 60
    #>
    
    [CmdletBinding()]
    param(
        [Parameter()]
        [int[]]$VMIds,
        
        [Parameter()]
        [int]$MonitoringPeriodHours = 24,
        
        [Parameter()]
        [ValidateRange(0, 100)]
        [int]$CPUTargetUtilization = 70,
        
        [Parameter()]
        [ValidateRange(0, 100)]
        [int]$MemoryTargetUtilization = 80,
        
        [Parameter()]
        [ValidateRange(0, 100)]
        [int]$CPUHeadroomPercent = 20,
        
        [Parameter()]
        [ValidateRange(0, 100)]
        [int]$MemoryHeadroomPercent = 15,
        
        [Parameter()]
        [switch]$UsePercentiles = $true,
        
        [Parameter()]
        [switch]$ShowOnlyChanges,
        
        [Parameter()]
        [string]$ExportCSV
    )
    
    begin {
        $recommendations = @()
        $errors = @()
    }
    
    process {
        # Get VMs to analyze
        if ($VMIds) {
            Write-Host "Analyzing $($VMIds.Count) specified VMs..." -ForegroundColor Cyan
            $vmsToAnalyze = $VMIds
        } else {
            Write-Host "Retrieving all VMs..." -ForegroundColor Cyan
            $allVMs = Get-CloudVM
            $vmsToAnalyze = $allVMs | Select-Object -ExpandProperty id
            Write-Host "Found $($vmsToAnalyze.Count) VMs to analyze" -ForegroundColor Cyan
        }
        
        # Build parameters for Get-CloudVMRecommendation
        $recParams = @{
            MonitoringPeriodHours = $MonitoringPeriodHours
            CPUTargetUtilization = $CPUTargetUtilization
            MemoryTargetUtilization = $MemoryTargetUtilization
            CPUHeadroomPercent = $CPUHeadroomPercent
            MemoryHeadroomPercent = $MemoryHeadroomPercent
        }
        
        if ($UsePercentiles) {
            $recParams['UsePercentiles'] = $true
        }
        
        # Analyze each VM
        $progress = 0
        foreach ($vmId in $vmsToAnalyze) {
            $progress++
            Write-Progress -Activity "Analyzing VMs" -Status "VM $vmId ($progress of $($vmsToAnalyze.Count))" -PercentComplete (($progress / $vmsToAnalyze.Count) * 100)
            
            try {
                $rec = Get-CloudVMRecommendation -VMId $vmId @recParams -ErrorAction Stop
                $recommendations += $rec
            }
            catch {
                $errors += [PSCustomObject]@{
                    VMId = $vmId
                    Error = $_.Exception.Message
                }
                Write-Warning "Failed to analyze VM $vmId $($_.Exception.Message)"
            }
        }
        
        Write-Progress -Activity "Analyzing VMs" -Completed
        
        # Filter if requested
        if ($ShowOnlyChanges) {
            $recommendations = $recommendations | Where-Object { 
                $_.CPURecommendation -ne "Optimal" -or $_.MemoryRecommendation -ne "Optimal" 
            }
        }
        
        # Calculate summary totals
        $totalCurrentVCPU = ($recommendations | Measure-Object -Property CurrentVCPU -Sum).Sum
        $totalRecommendedVCPU = ($recommendations | Measure-Object -Property RecommendedVCPU -Sum).Sum
        $totalCurrentMemoryMB = ($recommendations | Measure-Object -Property CurrentMemoryMB -Sum).Sum
        $totalRecommendedMemoryMB = ($recommendations | Measure-Object -Property RecommendedMemoryMB -Sum).Sum
        
        $cpuChangeTotal = $totalCurrentVCPU - $totalRecommendedVCPU
        $memoryChangeMB = $totalCurrentMemoryMB - $totalRecommendedMemoryMB
        
        $cpuChangePercent = if ($totalCurrentVCPU -gt 0) { 
            [math]::Round(($cpuChangeTotal / $totalCurrentVCPU) * 100, 2) 
        } else { 0 }
        
        $memoryChangePercent = if ($totalCurrentMemoryMB -gt 0) { 
            [math]::Round(($memoryChangeMB / $totalCurrentMemoryMB) * 100, 2) 
        } else { 0 }
        
        # Count recommendations by type
        $downsizeCPU = ($recommendations | Where-Object { $_.CPURecommendation -eq "Downsize" }).Count
        $upsizeCPU = ($recommendations | Where-Object { $_.CPURecommendation -eq "Upsize" }).Count
        $optimalCPU = ($recommendations | Where-Object { $_.CPURecommendation -eq "Optimal" }).Count
        
        $downsizeMemory = ($recommendations | Where-Object { $_.MemoryRecommendation -eq "Downsize" }).Count
        $upsizeMemory = ($recommendations | Where-Object { $_.MemoryRecommendation -eq "Upsize" }).Count
        $optimalMemory = ($recommendations | Where-Object { $_.MemoryRecommendation -eq "Optimal" }).Count
        
        # Display summary
        Write-Host "`n" -NoNewline
        Write-Host ("=" * 80) -ForegroundColor Cyan
        Write-Host "VM SIZING RECOMMENDATIONS SUMMARY" -ForegroundColor Cyan
        Write-Host ("=" * 80) -ForegroundColor Cyan
        
        Write-Host "`nAnalysis Parameters:" -ForegroundColor Yellow
        Write-Host "  Period: $MonitoringPeriodHours hours"
        Write-Host "  Metric Type: $(if ($UsePercentiles) { '95th Percentile' } else { 'Maximum' })"
        Write-Host "  CPU Target: $CPUTargetUtilization% | Memory Target: $MemoryTargetUtilization%"
        Write-Host "  VMs Analyzed: $($recommendations.Count)"
        if ($errors.Count -gt 0) {
            Write-Host "  Errors: $($errors.Count)" -ForegroundColor Red
        }
        
        Write-Host "`nCPU Summary:" -ForegroundColor Yellow
        Write-Host "  Current Total:     $totalCurrentVCPU vCPUs"
        Write-Host "  Recommended Total: $totalRecommendedVCPU vCPUs"
        
        if ($cpuChangeTotal -gt 0) {
            Write-Host "  Change:            -$cpuChangeTotal vCPUs ($cpuChangePercent% reduction)" -ForegroundColor Green
        } elseif ($cpuChangeTotal -lt 0) {
            Write-Host "  Change:            +$([math]::Abs($cpuChangeTotal)) vCPUs ($([math]::Abs($cpuChangePercent))% increase)" -ForegroundColor Yellow
        } else {
            Write-Host "  Change:            No change" -ForegroundColor Gray
        }
        
        Write-Host "  Breakdown:         $downsizeCPU downsize | $upsizeCPU upsize | $optimalCPU optimal"
        
        Write-Host "`nMemory Summary:" -ForegroundColor Yellow
        Write-Host "  Current Total:     $totalCurrentMemoryMB MB ($([math]::Round($totalCurrentMemoryMB / 1024, 2)) GB)"
        Write-Host "  Recommended Total: $totalRecommendedMemoryMB MB ($([math]::Round($totalRecommendedMemoryMB / 1024, 2)) GB)"
        
        if ($memoryChangeMB -gt 0) {
            Write-Host "  Change:            -$memoryChangeMB MB ($([math]::Round($memoryChangeMB / 1024, 2)) GB, $memoryChangePercent% reduction)" -ForegroundColor Green
        } elseif ($memoryChangeMB -lt 0) {
            Write-Host "  Change:            +$([math]::Abs($memoryChangeMB)) MB ($([math]::Round([math]::Abs($memoryChangeMB) / 1024, 2)) GB, $([math]::Abs($memoryChangePercent))% increase)" -ForegroundColor Yellow
        } else {
            Write-Host "  Change:            No change" -ForegroundColor Gray
        }
        
        Write-Host "  Breakdown:         $downsizeMemory downsize | $upsizeMemory upsize | $optimalMemory optimal"
        
        # Overall savings potential
        $totalSavingsPotential = $cpuChangePercent + $memoryChangePercent
        if ($totalSavingsPotential -gt 0) {
            Write-Host "`nPotential Savings:" -ForegroundColor Green
            Write-Host "  Estimated cost reduction: ~$([math]::Round($totalSavingsPotential / 2, 2))% overall" -ForegroundColor Green
        }
        
        Write-Host "`n" -NoNewline
        Write-Host ("=" * 80) -ForegroundColor Cyan
        
        # Show errors if any
        if ($errors.Count -gt 0) {
            Write-Host "`nErrors:" -ForegroundColor Red
            $errors | Format-Table VMId, Error -AutoSize
        }
        
        # Export to CSV if requested
        if ($ExportCSV) {
            try {
                $recommendations | Export-Csv -Path $ExportCSV -NoTypeInformation
                Write-Host "`nExported $($recommendations.Count) recommendations to: $ExportCSV" -ForegroundColor Green
            }
            catch {
                Write-Error "Failed to export CSV: $_"
            }
        }
        
        # Display detailed recommendations table
        Write-Host "`nDetailed Recommendations:" -ForegroundColor Yellow
        $recommendations | Select-Object VMId, VMName, 
            @{N='CPU';E={"$($_.CurrentVCPU)→$($_.RecommendedVCPU)"}},
            @{N='CPUChange';E={"$($_.CPURecommendation) ($($_.CPUChange)%)"}},
            @{N='Memory';E={"$([math]::Round($_.CurrentMemoryMB/1024,1))→$([math]::Round($_.RecommendedMemoryMB/1024,1))GB"}},
            @{N='MemChange';E={"$($_.MemoryRecommendation) ($($_.MemoryChange)%)"}},
            @{N='Status';E={$_.OverallRecommendation}} | 
            Format-Table -AutoSize
        
        # Return the recommendations
        #return $recommendations
    }
}

function Invoke-CloudVMRecommendation {
    <#
    .SYNOPSIS
        Applies VM sizing recommendations to resize a VM's CPU and memory.
    
    .DESCRIPTION
        Takes recommendations from Get-CloudVMRecommendation and applies them to the VM.
        Supports dry-run mode, selective application (CPU only, memory only), and confirmation prompts.
        When downsizing, the VM will be stopped (with confirmation), resized, then restarted.
    
    .PARAMETER VMId
        The ID of the VM to resize. If provided without -Recommendation, will automatically get recommendations first.
    
    .PARAMETER Recommendation
        A recommendation object from Get-CloudVMRecommendation. If not provided, will automatically retrieve it.
    
    .PARAMETER CPU
        Apply only CPU changes (skip memory changes).
    
    .PARAMETER Memory
        Apply only memory changes (skip CPU changes).
    
    .PARAMETER Force
        Skip all confirmation prompts (stop VM, resize, restart) and apply changes immediately.
    
    .PARAMETER WhatIf
        Show what would be changed without actually making changes.
    
    .PARAMETER UsePercentiles
        When auto-retrieving recommendations, use 95th percentile analysis.
    
    .PARAMETER MonitoringPeriodHours
        When auto-retrieving recommendations, specify the monitoring period (default: 24).
    
    .PARAMETER NoRestart
        Keep the VM stopped after resizing. By default, if a running VM is stopped for downsizing, it will be restarted after the resize.
    
    .EXAMPLE
		# Gets recommendations for VM 83 and applies them after confirmation.
        Invoke-CloudVMRecommendation -VMId 83
        
    .EXAMPLE
		# Gets recommendations first, then applies them.
        $rec = Get-CloudVMRecommendation -VMId 83 -UsePercentiles
        Invoke-CloudVMRecommendation -Recommendation $rec
    
    .EXAMPLE
        Invoke-CloudVMRecommendation -VMId 83 -CPU -Force
        Applies only CPU changes without confirmation.
    
    .EXAMPLE
		# Shows what would change without making actual changes.
        Invoke-CloudVMRecommendation -VMId 83 -WhatIf

    .EXAMPLE
		# Applies changes but keeps the VM stopped (won't auto-restart after downsizing).
        Invoke-CloudVMRecommendation -VMId 83 -NoRestart
        
    #>
    
    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        [Parameter(Mandatory = $true, ParameterSetName = 'ByVMId')]
        [int]$VMId,
        
        [Parameter(Mandatory = $true, ParameterSetName = 'ByRecommendation', ValueFromPipeline = $true)]
        [PSCustomObject]$Recommendation,
        
        [Parameter()]
        [switch]$CPU,
        
        [Parameter()]
        [switch]$Memory,
        
        [Parameter()]
        [switch]$Force,
        
        [Parameter()]
        [switch]$UsePercentiles,
        
        [Parameter()]
        [int]$MonitoringPeriodHours = 24,
        
        [Parameter()]
        [switch]$NoRestart
    )
    
    begin {
        # Check if resize cmdlet exists
        $resizeCmdExists = Get-Command -Name Resize-CloudVM -ErrorAction SilentlyContinue
        if (-not $resizeCmdExists) {
            throw "Resize-CloudVM cmdlet not found. This function requires Resize-CloudVM to resize VMs."
        }
    }
    
    process {
        try {
            # Get recommendation if not provided
            if ($PSCmdlet.ParameterSetName -eq 'ByVMId') {
                Write-Verbose "Retrieving recommendations for VM $VMId"
                
                $recParams = @{
                    VMId = $VMId
                    MonitoringPeriodHours = $MonitoringPeriodHours
                }
                
                if ($UsePercentiles) {
                    $recParams['UsePercentiles'] = $true
                }
                
                $Recommendation = Get-CloudVMRecommendation @recParams
            }
            
            if (-not $Recommendation) {
                throw "No recommendation object available"
            }
            
            # Determine what to apply
            $applyCPU = $true
            $applyMemory = $true
            
            if ($CPU -and -not $Memory) {
                $applyMemory = $false
            }
            elseif ($Memory -and -not $CPU) {
                $applyCPU = $false
            }
            
            # Check if any changes are needed
            $cpuChanged = $Recommendation.CurrentVCPU -ne $Recommendation.RecommendedVCPU
            $memoryChanged = $Recommendation.CurrentMemoryMB -ne $Recommendation.RecommendedMemoryMB
            
            if ($applyCPU -and -not $cpuChanged) {
                Write-Host "CPU is already optimal ($($Recommendation.CurrentVCPU) vCPUs)" -ForegroundColor Green
                $applyCPU = $false
            }
            
            if ($applyMemory -and -not $memoryChanged) {
                Write-Host "Memory is already optimal ($($Recommendation.CurrentMemoryMB) MB)" -ForegroundColor Green
                $applyMemory = $false
            }
            
            if (-not $applyCPU -and -not $applyMemory) {
                Write-Host "No changes needed for VM $($Recommendation.VMId)" -ForegroundColor Green
                return
            }
            
            # Build change summary
            $changes = @()
            
            if ($applyCPU -and $cpuChanged) {
                $cpuChange = [PSCustomObject]@{
                    Resource = "CPU"
                    Current = "$($Recommendation.CurrentVCPU) vCPUs"
                    Recommended = "$($Recommendation.RecommendedVCPU) vCPUs"
                    Change = "$($Recommendation.CPURecommendation)"
                    PercentChange = "$($Recommendation.CPUChange)%"
                    Justification = $Recommendation.CPUJustification
                }
                $changes += $cpuChange
            }
            
            if ($applyMemory -and $memoryChanged) {
                $memoryChange = [PSCustomObject]@{
                    Resource = "Memory"
                    Current = "$($Recommendation.CurrentMemoryMB) MB ($([math]::Round($Recommendation.CurrentMemoryMB / 1024, 2)) GB)"
                    Recommended = "$($Recommendation.RecommendedMemoryMB) MB ($([math]::Round($Recommendation.RecommendedMemoryMB / 1024, 2)) GB)"
                    Change = "$($Recommendation.MemoryRecommendation)"
                    PercentChange = "$($Recommendation.MemoryChange)%"
                    Justification = $Recommendation.MemoryJustification
                }
                $changes += $memoryChange
            }
            
            # Display change summary
            Write-Host "`n========================================" -ForegroundColor Cyan
            Write-Host "VM Resize Plan for VM $($Recommendation.VMId) ($($Recommendation.VMName))" -ForegroundColor Cyan
            Write-Host "========================================" -ForegroundColor Cyan
            
            foreach ($change in $changes) {
                Write-Host "`n$($change.Resource):" -ForegroundColor Yellow
                Write-Host "  Current:     $($change.Current)"
                Write-Host "  Recommended: $($change.Recommended)"
                Write-Host "  Action:      $($change.Change) ($($change.PercentChange))"
                Write-Host "  Reason:      $($change.Justification)" -ForegroundColor Gray
            }
            
            Write-Host "`nOverall: $($Recommendation.OverallRecommendation)" -ForegroundColor Cyan
            Write-Host "========================================`n" -ForegroundColor Cyan
            
            # WhatIf mode
            if ($WhatIfPreference) {
                Write-Host "WhatIf: Would apply the above changes to VM $($Recommendation.VMId)" -ForegroundColor Magenta
                return
            }
            
            # Note: Resize-CloudVM has its own confirmation prompt unless -Force is used
            
            # Check if VM needs to be stopped (for downsizing)
            $needsStop = ($applyCPU -and $cpuChanged -and $Recommendation.RecommendedVCPU -lt $Recommendation.CurrentVCPU) -or 
                         ($applyMemory -and $memoryChanged -and $Recommendation.RecommendedMemoryMB -lt $Recommendation.CurrentMemoryMB)
            
            $vmWasRunning = $false
            
            if ($needsStop) {
                # Check VM state
                $vm = Get-CloudVM -Id $Recommendation.VMId
                $vmWasRunning = $vm.state -eq 'ACTIVE' -or $vm.state -eq 'RUNNING'
                
                if ($vmWasRunning) {
                    Write-Host "`nWARNING: VM must be stopped to downsize resources." -ForegroundColor Yellow
                    
                    if (-not $Force) {
                        $stopConfirm = Read-Host "Stop VM $($Recommendation.VMId) to proceed with resize? (yes/no)"
                        if ($stopConfirm -ne 'yes') {
                            Write-Host "Operation cancelled." -ForegroundColor Yellow
                            return
                        }
                    }
                    
                    Write-Host "Stopping VM $($Recommendation.VMId)..." -ForegroundColor Yellow
                    
                    $null = Stop-CloudVM -Id $Recommendation.VMId -Confirm:$false
                    
                    # Wait for VM to stop
                    $maxWait = 60
                    $waited = 0
                    do {
                        Start-Sleep -Seconds 2
                        $waited += 2
                        $vm = Get-CloudVM -Id $Recommendation.VMId
                    } while (($vm.state -eq 'ACTIVE' -or $vm.state -eq 'RUNNING') -and $waited -lt $maxWait)
                    
                    if ($vm.state -eq 'ACTIVE' -or $vm.state -eq 'RUNNING') {
                        throw "VM did not stop within $maxWait seconds"
                    }
                    
                    Write-Host "VM stopped successfully." -ForegroundColor Green
                }
            }
            
            # Apply changes
            Write-Host "`nApplying changes to VM $($Recommendation.VMId)..." -ForegroundColor Green
            
            $resizeParams = @{
                ID = $Recommendation.VMId
            }
            
            if ($applyCPU -and $cpuChanged) {
                $resizeParams['VCPU'] = $Recommendation.RecommendedVCPU
                Write-Verbose "Setting VCPU to $($Recommendation.RecommendedVCPU)"
            }
            
            if ($applyMemory -and $memoryChanged) {
                $resizeParams['Memory'] = $Recommendation.RecommendedMemoryMB
                Write-Verbose "Setting Memory to $($Recommendation.RecommendedMemoryMB) MB"
            }
            
            # Add Force if specified to skip Resize-CloudVM's confirmation
            if ($Force) {
                $resizeParams['Confirm'] = $false
            }
            
            try {
                $null = Resize-CloudVM @resizeParams
                
                Write-Host "`n✓ Successfully applied changes to VM $($Recommendation.VMId)" -ForegroundColor Green
                
                if ($applyCPU -and $cpuChanged) {
                    Write-Host "  • CPU: $($Recommendation.CurrentVCPU) → $($Recommendation.RecommendedVCPU) vCPUs" -ForegroundColor Green
                }
                
                if ($applyMemory -and $memoryChanged) {
                    Write-Host "  • Memory: $($Recommendation.CurrentMemoryMB) → $($Recommendation.RecommendedMemoryMB) MB" -ForegroundColor Green
                }
                
                # Restart VM if it was running before
                if ($vmWasRunning -and -not $NoRestart) {
                    Write-Host "`nRestarting VM $($Recommendation.VMId)..." -ForegroundColor Yellow
                    $null = Start-CloudVM -Id $Recommendation.VMId
                    Write-Host "VM started successfully." -ForegroundColor Green
                }
                else {
                    Write-Host "`nNote: VM was stopped for resizing and remains stopped." -ForegroundColor Yellow
                }
                
            }
            catch {
                Write-Error "Failed to resize VM $($Recommendation.VMId)"
                throw
            }
            
        }
        catch {
            Write-Error "Error applying recommendation"
            throw
        }
    }
}
