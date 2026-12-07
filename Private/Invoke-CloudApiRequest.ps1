function Invoke-CloudApiRequest {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Uri,
        
        [Parameter(Mandatory = $false)]
        [string]$Method = 'Get',
        
        [Parameter(Mandatory = $false)]
        [object]$Body = $null,
        
        [Parameter(Mandatory = $false)]
        [switch]$IsRetry,

        # Raw request body (e.g. file chunks). Sent as-is, not JSON-encoded.
        [Parameter(Mandatory = $false)]
        [byte[]]$RawBody = $null,

        # Content type for the request. When set, it replaces the default JSON content type.
        [Parameter(Mandatory = $false)]
        [string]$ContentType,

        # Extra request headers. When supplied, the default JSON Content-Type header is dropped
        # (needed for tus uploads, which must not send application/json).
        [Parameter(Mandatory = $false)]
        [hashtable]$AdditionalHeaders,

        # Return @{ Body; Headers; StatusCode } instead of only the parsed body.
        [Parameter(Mandatory = $false)]
        [switch]$IncludeResponseHeaders,

        # Do not send the stored web session (cookies); authenticate with the token header only.
        [Parameter(Mandatory = $false)]
        [switch]$NoWebSession
    )
    
    # Check if connected
    if (-not $script:CloudConnection -or -not $script:CloudConnection.Connected) {
        throw "Not connected to Cloud Server. Please run Connect-CloudServer first."
    }
    
    # Check if token is expired or about to expire (within 1 minute)
    if ($script:CloudConnection.TokenExpiresAt -and (Get-Date) -ge $script:CloudConnection.TokenExpiresAt.AddMinutes(-1)) {
        Write-Verbose "Token expired or expiring soon, re-authenticating..."
        
        try {
            # Reconstruct credential from stored secure data
            $savedCred = New-Object System.Management.Automation.PSCredential(
                $script:CloudConnection.CredentialUsername,
                $script:CloudConnection.CredentialSecurePassword
            )
            
            Connect-CloudServer -Server $script:CloudConnection.Server `
                                -Port $script:CloudConnection.Port `
                                -Credential $savedCred `
                                -IgnoreInvalidCertificate:$script:CloudConnection.IgnoreInvalidCertificate | Out-Null
            
            Write-Verbose "Re-authentication successful"
        }
        catch {
            throw "Failed to re-authenticate: $_"
        }
        finally {
            # Clear the temporary credential object
            if ($savedCred) {
                $savedCred = $null
            }
        }
    }
    
    # Build request parameters
    $requestHeaders = $script:CloudConnection.Headers.Clone()
    if ($AdditionalHeaders -or $ContentType -or $null -ne $RawBody) {
        $requestHeaders.Remove('Content-Type')
    }
    if ($AdditionalHeaders) {
        foreach ($key in $AdditionalHeaders.Keys) {
            $requestHeaders[$key] = $AdditionalHeaders[$key]
        }
    }

    $requestParams = @{
        Uri = $Uri
        Method = $Method
        Headers = $requestHeaders
    }
    if (-not $NoWebSession) {
        $requestParams['WebSession'] = $script:CloudConnection.WebSession
    }
    
    if ($null -ne $RawBody) {
        $requestParams['Body'] = $RawBody
    }
    elseif ($Body) {
        $requestParams['Body'] = ($Body | ConvertTo-Json -Depth 10)
    }
    if ($ContentType) {
        $requestParams['ContentType'] = $ContentType
    }
    
    # Add certificate bypass for PS6+
    if ($script:CloudConnection.IgnoreInvalidCertificate -and $PSVersionTable.PSVersion.Major -ge 6) {
        $requestParams['SkipCertificateCheck'] = $true
    }
    
    try {
        if ($IncludeResponseHeaders) {
            $webResponse = Invoke-WebRequest @requestParams -UseBasicParsing
            $parsedBody = $null
            if ($webResponse.Content -and $webResponse.Content -is [string]) {
                try { $parsedBody = $webResponse.Content | ConvertFrom-Json } catch { $parsedBody = $webResponse.Content }
            }
            return [PSCustomObject]@{
                Body       = $parsedBody
                Headers    = $webResponse.Headers
                StatusCode = [int]$webResponse.StatusCode
            }
        }

        $response = Invoke-RestMethod @requestParams -UseBasicParsing
        return $response
    }
    catch {
        # Check if this is a 401 error and we haven't already retried
        if ($_.Exception.Response.StatusCode -eq 401 -and -not $IsRetry) {
            Write-Verbose "Received 401 error, attempting to re-authenticate..."
            
            try {
                # Reconstruct credential from stored secure data
                $savedCred = New-Object System.Management.Automation.PSCredential(
                    $script:CloudConnection.CredentialUsername,
                    $script:CloudConnection.CredentialSecurePassword
                )
                
                # Re-authenticate
                Connect-CloudServer -Server $script:CloudConnection.Server `
                                    -Port $script:CloudConnection.Port `
                                    -Credential $savedCred `
                                    -IgnoreInvalidCertificate:$script:CloudConnection.IgnoreInvalidCertificate | Out-Null
                
                Write-Verbose "Re-authentication successful, retrying request..."
                
                # Retry the request once with the new token
                $retryParams = @{
                    Uri                    = $Uri
                    Method                 = $Method
                    Body                   = $Body
                    RawBody                = $RawBody
                    AdditionalHeaders      = $AdditionalHeaders
                    IncludeResponseHeaders = $IncludeResponseHeaders
                    NoWebSession           = $NoWebSession
                    IsRetry                = $true
                }
                if ($ContentType) { $retryParams['ContentType'] = $ContentType }
                return Invoke-CloudApiRequest @retryParams
            }
            catch {
                throw "Failed to re-authenticate after 401 error: $_"
            }
            finally {
                # Clear the temporary credential object
                if ($savedCred) {
                    $savedCred = $null
                }
            }
        }
        else {
            # Either not a 401, or this is already a retry - just throw the error
            throw "API request failed: $_"
        }
    }
}

function get-softironlogo {

write-host "                                                                                                    "
write-host "                                             .:-=++      ++-   ++.  :-                              "
write-host "                                          -+++++=-:::--==+++==-..:---:.                             "
write-host "                                       .+++++++=   +++++++++++=  :++-                               "
write-host "                                      ++++++++++==+++++++++++++++=                                  "
write-host "                                     =++++++++++++++++++++++++++++                                  "
write-host "                                    =++++++++++++++-  .++++++++                                     "
write-host "                                   :+++++++++++++++-   +++++++=.                                    "
write-host "                                   +++++++++++++-.                                                  "
write-host "                                   ++++++=:           -@                                            "
write-host "                                  .++++.              %@@%  -                                       "
write-host "                                  :++. :%*            #@@@@@@@                                      "
write-host "                                  :=  %@@=            -@@@@@@@                                      "
write-host "                                  . :@@@@+              @@@@@  :                                    "
write-host "                                    %@@@@@#             .@@@  =-                                    "
write-host "                                   :@@@@@@@@            @@= .++-                                    "
write-host "                                    -- -@@@-               =+++:                                    "
write-host "                                         +@=            =++++++.                                    "
write-host "                                                  .=++++++++++=                                     "
write-host "                                   :::::-=-   :+++++++++++++++-                                     "
write-host "                                   ++++++++   :+++++++++++++++                                      "
write-host "                                :-=++++++++++++++++++++++++++                                       "
write-host "                                =+++++++++++++++++++++++++++                                        "
write-host "                             =++   +++++++++++-   ++++++++:                                         "
write-host "                            .:-=.  -+++++++==-:...+++++=:                                           "
write-host "                           -+-  -++.  ++-      =+++-:.                                              "
write-host "                                                                                                    "
write-host "                                                                                                    "
write-host "                                                                                                    "
write-host " :@@@@@#      .%@@@@@#      @@@@@@@@:  @@@@@@@@@.  ++-   .+++++++:      .=+++++-     .+++   :++-    "
write-host "+@@%+#@@%    %@@@%#%@@@#    @@@#+++-  .++%@@@+++   ++-   .+++:-=+++   .++++=-=+++:   .++++. :++-    "
write-host "*@@%=.      %@@=     #@@+   @@@-         :@@@      ++-   .++-   =++   =++:     -++:  .+++++.:++-    "
write-host " =@@@@@@-   @@@       @@%   @@@@@@%      :@@@      ++-   .++++++++-  .+++       ++-  .+++-+++++-    "
write-host "     :@@@:  %@@=     %@@+   @@@.         :@@@      ++-   .++++++-     =++:     =++.  .+++ :++++-    "
write-host "%@@%=+@@@.   %@@@@%@@@@#    @@@.         :@@@      ++-   .++- +++:     =++++=++++:   .+++  :+++- .:."
write-host " -%@@@@#.     .*@@@@%*      @@@.         :@@@      ++:   .++:  -++-     .-++++=:      =++   :++: .:."
write-host "                                                                                                    "
}