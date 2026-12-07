function Send-CloudImageUpload {
    <#
    .SYNOPSIS
        Uploads a local file to the Cloud Server staging directory using the tus protocol.

    .DESCRIPTION
        Creates a tus upload target, sends the file in chunks, and returns the staged
        file path on the server (<staging_dir>/<upload id>) for use as PATH in an image template.
        All requests go through Invoke-CloudApiRequest so token refresh is handled
        automatically, including between chunks of long uploads.

    .PARAMETER FilePath
        Local file to upload.

    .PARAMETER DatastoreID
        Datastore the image will be registered in; its staging_dir determines the staged path.

    .PARAMETER ChunkSize
        Bytes per PATCH request (default 32MB).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,

        [Parameter(Mandatory = $true)]
        [int]$DatastoreID,

        [Parameter(Mandatory = $false)]
        [int]$ChunkSize = 32MB,

        [Parameter(Mandatory = $false)]
        [int]$MaxChunkRetries = 3
    )

    $apiBase = "$($script:CloudConnection.BaseUri)/manifold-api"
    $uploadUri = "$apiBase/v3-preview/upload"

    $item = Get-Item -LiteralPath $FilePath -ErrorAction Stop
    $fileSize = [int64]$item.Length

    # Look up the staging directory for the datastore
    $datastore = Invoke-CloudApiRequest -Uri "$apiBase/v2/cloud/datastore/$DatastoreID" -Method Get
    $stagingDir = $datastore.datastore.template.staging_dir
    if (-not $stagingDir) {
        throw "Could not determine staging_dir for datastore $DatastoreID."
    }
    $stagingDir = $stagingDir.TrimEnd('/')

    # Create the upload target
    $encodedName = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($item.Name))
    $create = Invoke-CloudApiRequest -Uri $uploadUri -Method Post -IncludeResponseHeaders -NoWebSession -AdditionalHeaders @{
        'Tus-Resumable'   = '1.0.0'
        'Connection'      = 'close'
        'Upload-Length'   = "$fileSize"
        'Upload-Metadata' = "filename $encodedName"
    }
    $location = $create.Headers['Location'] | Select-Object -First 1
    if (-not $location) {
        throw "Upload server did not return a Location header."
    }
    $uploadId = ($location.TrimEnd('/') -split '/')[-1]
    Write-Verbose "Created upload target $uploadId for '$($item.Name)' ($fileSize bytes)"

    $chunkUri = "$uploadUri/$uploadId"
    $offset = [int64]0
    $stream = [IO.File]::OpenRead($item.FullName)

    try {
        while ($offset -lt $fileSize) {
            $length = [int][Math]::Min([int64]$ChunkSize, $fileSize - $offset)
            $buffer = New-Object byte[] $length
            $stream.Position = $offset
            $read = 0
            while ($read -lt $length) {
                $n = $stream.Read($buffer, $read, $length - $read)
                if ($n -le 0) { throw "Unexpected end of file while reading '$($item.FullName)'." }
                $read += $n
            }

            $attempt = 0
            while ($true) {
                $attempt++
                try {
                    $patch = Invoke-CloudApiRequest -Uri $chunkUri -Method Patch -RawBody $buffer `
                        -ContentType 'application/offset+octet-stream' -IncludeResponseHeaders -NoWebSession -AdditionalHeaders @{
                            'Tus-Resumable' = '1.0.0'
                            'Connection'    = 'close'
                            'Upload-Offset' = "$offset"
                        }
                    $offset = [int64]($patch.Headers['Upload-Offset'] | Select-Object -First 1)
                    break
                }
                catch {
                    if ($attempt -ge $MaxChunkRetries) { throw }
                    Write-Warning "Chunk at offset $offset failed (attempt $attempt of $MaxChunkRetries): $_"
                    # Resume: ask the server where it actually is
                    $head = Invoke-CloudApiRequest -Uri $chunkUri -Method Head -IncludeResponseHeaders -NoWebSession -AdditionalHeaders @{
                        'Tus-Resumable' = '1.0.0'
                            'Connection'    = 'close'
                    }
                    $serverOffset = [int64]($head.Headers['Upload-Offset'] | Select-Object -First 1)
                    if ($serverOffset -ne $offset) {
                        # Server accepted some/all of the chunk; realign and re-read from there
                        $offset = $serverOffset
                        break
                    }
                }
            }

            $percent = [int](($offset / $fileSize) * 100)
            Write-Progress -Activity "Uploading $($item.Name)" -Status "$offset of $fileSize bytes" -PercentComplete $percent
        }
    }
    catch {
        # Best-effort cleanup of the partial upload (tus termination extension)
        try {
            Invoke-CloudApiRequest -Uri $chunkUri -Method Delete -NoWebSession -AdditionalHeaders @{ 'Tus-Resumable' = '1.0.0'
                            'Connection'    = 'close' } | Out-Null
        }
        catch {
            Write-Verbose "Could not terminate partial upload ${uploadId}: $_"
        }
        throw "File upload failed: $_"
    }
    finally {
        $stream.Dispose()
        Write-Progress -Activity "Uploading $($item.Name)" -Completed
    }

    return "$stagingDir/$uploadId"
}
