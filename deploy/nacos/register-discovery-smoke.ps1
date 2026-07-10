param(
    [string]$NacosUrl = "http://127.0.0.1:18848/nacos",
    [string]$AdminUser = "nacos",
    [string]$AdminPassword = "",
    [string]$NamespaceId = "huaxia-dev",
    [string]$GroupName = "PLATFORM",
    [string]$ServiceName = "platform-gateway-smoke",
    [string]$Ip = "127.0.0.1",
    [int]$Port = 18080,
    [switch]$Deregister
)

$ErrorActionPreference = "Stop"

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
        [hashtable]$Body = @{}
    )

    $uri = "$NacosUrl$Path"
    if ($Method -eq "Get") {
        return Invoke-RestMethod -Method Get -Uri $uri -TimeoutSec 20
    }
    if ($Method -eq "Delete") {
        return Invoke-RestMethod -Method Delete -Uri $uri -TimeoutSec 20
    }
    return Invoke-RestMethod -Method Post -Uri $uri -Body $Body -TimeoutSec 20
}

$login = Invoke-NacosRequest -Method Post -Path "/v1/auth/users/login" -Body @{
    username = $AdminUser
    password = $AdminPassword
}
$token = $login.accessToken
if ([string]::IsNullOrWhiteSpace($token)) {
    throw "Failed to login to Nacos."
}

$encodedToken = [uri]::EscapeDataString($token)
$encodedNamespace = [uri]::EscapeDataString($NamespaceId)
$encodedGroup = [uri]::EscapeDataString($GroupName)
$encodedService = [uri]::EscapeDataString($ServiceName)

if ($Deregister) {
    Write-Host "Deregistering service instance: namespace=$NamespaceId, group=$GroupName, service=$ServiceName, endpoint=$Ip`:$Port"
    $path = "/v1/ns/instance?namespaceId=$encodedNamespace&groupName=$encodedGroup&serviceName=$encodedService&ip=$([uri]::EscapeDataString($Ip))&port=$Port&ephemeral=true&accessToken=$encodedToken"
    Invoke-NacosRequest -Method Delete -Path $path | Out-Null
} else {
    Write-Host "Registering service instance: namespace=$NamespaceId, group=$GroupName, service=$ServiceName, endpoint=$Ip`:$Port"
    Invoke-NacosRequest -Method Post -Path "/v1/ns/instance" -Body @{
        namespaceId = $NamespaceId
        groupName = $GroupName
        serviceName = $ServiceName
        ip = $Ip
        port = "$Port"
        ephemeral = "true"
        healthy = "true"
        enabled = "true"
        metadata = '{"source":"deploy/nacos/register-discovery-smoke.ps1","purpose":"phase1-discovery-smoke"}'
        accessToken = $token
    } | Out-Null
}

Start-Sleep -Milliseconds 500
$listPath = "/v1/ns/instance/list?namespaceId=$encodedNamespace&groupName=$encodedGroup&serviceName=$encodedService&accessToken=$encodedToken"
$result = Invoke-NacosRequest -Method Get -Path $listPath
$match = @($result.hosts | Where-Object { $_.ip -eq $Ip -and $_.port -eq $Port -and $_.healthy -eq $true })

if ($Deregister) {
    if ($match.Count -gt 0) {
        throw "Deregister validation failed: instance still exists."
    }
    Write-Host "Nacos discovery smoke deregister validation completed."
} else {
    if ($match.Count -eq 0) {
        throw "Register validation failed: healthy instance not found."
    }
    Write-Host "Nacos discovery smoke register and query validation completed."
}
