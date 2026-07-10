param(
    [string]$Endpoint = "http://127.0.0.1:19000",
    [string]$Bucket = "huaxia-platform-files",
    [string]$ObjectKey = "",
    [Parameter(Mandatory = $true)]
    [string]$AccessKey,
    [Parameter(Mandatory = $true)]
    [string]$SecretKey,
    [string]$Region = "us-east-1"
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($ObjectKey)) {
    $ObjectKey = "platform/storage-smoke/{0}.txt" -f ([guid]::NewGuid().ToString("N"))
}

function Convert-ToHex {
    param([byte[]]$Bytes)

    $builder = [System.Text.StringBuilder]::new($Bytes.Length * 2)
    foreach ($byte in $Bytes) {
        [void]$builder.AppendFormat("{0:x2}", $byte)
    }
    return $builder.ToString()
}

function Get-Sha256Hex {
    param([byte[]]$Bytes)

    $sha256 = [System.Security.Cryptography.SHA256]::Create()
    try {
        return Convert-ToHex -Bytes ($sha256.ComputeHash($Bytes))
    } finally {
        $sha256.Dispose()
    }
}

function Get-HmacSha256 {
    param(
        [byte[]]$Key,
        [string]$Data
    )

    $hmac = [System.Security.Cryptography.HMACSHA256]::new($Key)
    try {
        return $hmac.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($Data))
    } finally {
        $hmac.Dispose()
    }
}

function Get-SigningKey {
    param(
        [string]$Secret,
        [string]$DateStamp,
        [string]$RegionName
    )

    $dateKey = Get-HmacSha256 -Key ([System.Text.Encoding]::UTF8.GetBytes("AWS4$Secret")) -Data $DateStamp
    $regionKey = Get-HmacSha256 -Key $dateKey -Data $RegionName
    $serviceKey = Get-HmacSha256 -Key $regionKey -Data "s3"
    return Get-HmacSha256 -Key $serviceKey -Data "aws4_request"
}

function ConvertTo-S3CanonicalPath {
    param(
        [string]$BucketName,
        [string]$Key
    )

    $segments = @([uri]::EscapeDataString($BucketName))
    if (-not [string]::IsNullOrWhiteSpace($Key)) {
        $segments += ($Key -split "/" | ForEach-Object { [uri]::EscapeDataString($_) })
    }
    return "/" + ($segments -join "/")
}

function Invoke-S3Request {
    param(
        [string]$Method,
        [string]$BucketName,
        [string]$Key = "",
        [byte[]]$Body = [byte[]]::new(0)
    )

    $endpointUri = [uri]$Endpoint
    $hostHeader = $endpointUri.Authority
    $canonicalUri = ConvertTo-S3CanonicalPath -BucketName $BucketName -Key $Key
    $requestUri = "$Endpoint$canonicalUri"
    $now = [DateTimeOffset]::UtcNow
    $amzDate = $now.ToString("yyyyMMddTHHmmssZ")
    $dateStamp = $now.ToString("yyyyMMdd")
    $payloadHash = Get-Sha256Hex -Bytes $Body
    $canonicalHeaders = "host:$hostHeader`n" +
            "x-amz-content-sha256:$payloadHash`n" +
            "x-amz-date:$amzDate`n"
    $signedHeaders = "host;x-amz-content-sha256;x-amz-date"
    $canonicalRequest = "$Method`n$canonicalUri`n`n$canonicalHeaders`n$signedHeaders`n$payloadHash"
    $credentialScope = "$dateStamp/$Region/s3/aws4_request"
    $canonicalRequestHash = Get-Sha256Hex -Bytes ([System.Text.Encoding]::UTF8.GetBytes($canonicalRequest))
    $stringToSign = "AWS4-HMAC-SHA256`n$amzDate`n$credentialScope`n$canonicalRequestHash"
    $signingKey = Get-SigningKey -Secret $SecretKey -DateStamp $dateStamp -RegionName $Region
    $signature = Convert-ToHex -Bytes (Get-HmacSha256 -Key $signingKey -Data $stringToSign)
    $headers = @{
        Authorization = "AWS4-HMAC-SHA256 Credential=$AccessKey/$credentialScope, SignedHeaders=$signedHeaders, Signature=$signature"
        "x-amz-content-sha256" = $payloadHash
        "x-amz-date" = $amzDate
    }

    if ($Body.Length -eq 0) {
        return Invoke-WebRequest -Method $Method -Uri $requestUri -Headers $headers -UseBasicParsing
    }

    return Invoke-WebRequest -Method $Method -Uri $requestUri -Headers $headers -Body $Body -UseBasicParsing
}

$bucketStatus = "created"
try {
    Invoke-S3Request -Method "PUT" -BucketName $Bucket | Out-Null
} catch {
    $statusCode = $_.Exception.Response.StatusCode.value__
    if ($statusCode -eq 409) {
        $bucketStatus = "exists"
    } else {
        throw
    }
}

$payloadText = "huaxia file storage smoke {0}" -f ([DateTimeOffset]::UtcNow.ToString("o"))
$payloadBytes = [System.Text.Encoding]::UTF8.GetBytes($payloadText)
Invoke-S3Request -Method "PUT" -BucketName $Bucket -Key $ObjectKey -Body $payloadBytes | Out-Null

$readResponse = Invoke-S3Request -Method "GET" -BucketName $Bucket -Key $ObjectKey
$readText = [System.Text.Encoding]::UTF8.GetString($readResponse.Content)
if ($readText -ne $payloadText) {
    throw "MinIO storage smoke failed: uploaded payload did not match downloaded payload."
}

Invoke-S3Request -Method "DELETE" -BucketName $Bucket -Key $ObjectKey | Out-Null

[pscustomobject]@{
    status = "OK"
    endpoint = $Endpoint
    bucket = $Bucket
    bucketStatus = $bucketStatus
    objectKey = $ObjectKey
    checksumSha256 = Get-Sha256Hex -Bytes $payloadBytes
    rollback = "Set huaxia.file-storage.enabled=false and keep business records as FileStorageReference only"
} | ConvertTo-Json -Depth 5
