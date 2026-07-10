param(
    [string]$NacosUrl = "http://127.0.0.1:18848/nacos",
    [string]$ManifestPath = "",
    [string]$AdminUser = "nacos",
    [string]$AdminPassword = "",
    [switch]$InitAdmin,
    [string]$IdentityKey = "",
    [string]$IdentityValue = "",
    [switch]$Delete
)

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
if ([string]::IsNullOrWhiteSpace($ManifestPath)) {
    $ManifestPath = Join-Path $scriptDir "import-manifest.json"
}

if ([string]::IsNullOrWhiteSpace($AdminPassword)) {
    $secure = Read-Host "Nacos admin password" -AsSecureString
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try {
        $AdminPassword = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
}

function Invoke-NacosRequest {
    param(
        [ValidateSet("Get", "Post", "Delete")]
        [string]$Method,
        [string]$Path,
        [hashtable]$Body = @{},
        [hashtable]$Headers = @{}
    )

    $uri = "$NacosUrl$Path"
    if ($Method -eq "Get") {
        return Invoke-RestMethod -Method Get -Uri $uri -Headers $Headers -TimeoutSec 20
    }
    if ($Method -eq "Delete") {
        return Invoke-RestMethod -Method Delete -Uri $uri -Body $Body -Headers $Headers -TimeoutSec 20
    }
    return Invoke-RestMethod -Method Post -Uri $uri -Body $Body -Headers $Headers -TimeoutSec 20
}

function Read-NacosConfigWithRetry {
    param(
        [string]$NamespaceId,
        [string]$Group,
        [string]$DataId,
        [string]$Token
    )

    $query = "/v1/cs/configs?tenant=$([uri]::EscapeDataString($NamespaceId))&group=$([uri]::EscapeDataString($Group))&dataId=$([uri]::EscapeDataString($DataId))&accessToken=$([uri]::EscapeDataString($Token))"
    $lastError = $null
    for ($i = 1; $i -le 10; $i++) {
        try {
            $readBack = Invoke-NacosRequest -Method Get -Path $query
            if (-not [string]::IsNullOrWhiteSpace($readBack)) {
                return $readBack
            }
        } catch {
            $lastError = $_
        }
        Start-Sleep -Milliseconds 500
    }

    if ($lastError) {
        throw $lastError
    }
    throw "Read-back validation failed for $DataId."
}

if ($InitAdmin) {
    if ([string]::IsNullOrWhiteSpace($IdentityKey) -or [string]::IsNullOrWhiteSpace($IdentityValue)) {
        throw "InitAdmin requires IdentityKey and IdentityValue."
    }
    $headers = @{}
    $headers[$IdentityKey] = $IdentityValue
    Write-Host "Initializing Nacos default admin user..."
    Invoke-NacosRequest -Method Post -Path "/v1/auth/users/admin" -Body @{ password = $AdminPassword } -Headers $headers | Out-Null
}

$login = Invoke-NacosRequest -Method Post -Path "/v1/auth/users/login" -Body @{
    username = $AdminUser
    password = $AdminPassword
}
$token = $login.accessToken
if ([string]::IsNullOrWhiteSpace($token)) {
    throw "Failed to login to Nacos."
}

$manifest = Get-Content -Path $ManifestPath -Raw | ConvertFrom-Json
$manifestRoot = Split-Path -Parent $ManifestPath

if (-not $Delete) {
    $existingNamespaces = Invoke-NacosRequest -Method Get -Path "/v1/console/namespaces?accessToken=$([uri]::EscapeDataString($token))"
    $existingIds = @{}
    foreach ($ns in $existingNamespaces.data) {
        $existingIds[$ns.namespace] = $true
    }

    foreach ($ns in $manifest.namespaces) {
        if ($existingIds.ContainsKey($ns.id)) {
            Write-Host "Namespace exists: $($ns.id)"
            continue
        }
        Write-Host "Creating namespace: $($ns.id)"
        Invoke-NacosRequest -Method Post -Path "/v1/console/namespaces" -Body @{
            customNamespaceId = $ns.id
            namespaceName = $ns.name
            namespaceDesc = $ns.description
            accessToken = $token
        } | Out-Null
    }
}

foreach ($config in $manifest.configs) {
    $body = @{
        tenant = $config.namespaceId
        group = $config.group
        dataId = $config.dataId
        accessToken = $token
    }

    if ($Delete) {
        Write-Host "Deleting config: namespace=$($config.namespaceId), group=$($config.group), dataId=$($config.dataId)"
        $deletePath = "/v1/cs/configs?tenant=$([uri]::EscapeDataString($config.namespaceId))&group=$([uri]::EscapeDataString($config.group))&dataId=$([uri]::EscapeDataString($config.dataId))&accessToken=$([uri]::EscapeDataString($token))"
        Invoke-NacosRequest -Method Delete -Path $deletePath | Out-Null
        continue
    }

    $filePath = Join-Path $manifestRoot $config.file
    $content = Get-Content -Path $filePath -Raw
    Write-Host "Publishing config: namespace=$($config.namespaceId), group=$($config.group), dataId=$($config.dataId)"
    Invoke-NacosRequest -Method Post -Path "/v1/cs/configs" -Body ($body + @{
        content = $content
        type = "yaml"
    }) | Out-Null

    Read-NacosConfigWithRetry -NamespaceId $config.namespaceId -Group $config.group -DataId $config.dataId -Token $token | Out-Null
}

if ($Delete) {
    Write-Host "Nacos config delete completed."
} else {
    Write-Host "Nacos config import and read-back validation completed."
}
