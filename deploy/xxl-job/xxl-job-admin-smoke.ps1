param(
    [string] $EnvFile = ".\deploy\docker-compose\platform-infra.env.example",
    [string] $AdminBaseUrl = "",
    [string] $Username = "admin",
    [string] $Password = "123456",
    [int] $TimeoutSeconds = 90
)

$ErrorActionPreference = "Stop"

function Get-EnvFileValue {
    param(
        [string] $Name,
        [string] $DefaultValue
    )

    $processValue = [Environment]::GetEnvironmentVariable($Name)
    if (-not [string]::IsNullOrWhiteSpace($processValue)) {
        return $processValue
    }

    if (Test-Path -LiteralPath $EnvFile) {
        $line = Get-Content -LiteralPath $EnvFile |
            Where-Object { $_ -match "^\s*$([regex]::Escape($Name))\s*=" } |
            Select-Object -First 1
        if ($line) {
            return ($line -replace "^\s*$([regex]::Escape($Name))\s*=\s*", "").Trim().Trim('"').Trim("'")
        }
    }

    return $DefaultValue
}

if ([string]::IsNullOrWhiteSpace($AdminBaseUrl)) {
    $port = Get-EnvFileValue "XXL_JOB_ADMIN_HOST_PORT" "18088"
    $AdminBaseUrl = "http://127.0.0.1:$port/xxl-job-admin"
}
$AdminBaseUrl = $AdminBaseUrl.TrimEnd("/")

$deadline = (Get-Date).AddSeconds($TimeoutSeconds)
$loginPage = "$AdminBaseUrl/toLogin"
$lastError = $null
do {
    try {
        $page = Invoke-WebRequest -Uri $loginPage -UseBasicParsing -TimeoutSec 5 -SessionVariable session
        if ($page.StatusCode -eq 200) {
            break
        }
    } catch {
        $lastError = $_.Exception.Message
        Start-Sleep -Seconds 3
    }
} while ((Get-Date) -lt $deadline)

if (-not $page -or $page.StatusCode -ne 200) {
    throw "XXL-JOB admin login page is not ready: $lastError"
}

$body = @{
    userName = $Username
    password = $Password
    ifRemember = "on"
}
$result = Invoke-RestMethod -Uri "$AdminBaseUrl/login" -Method Post -Body $body -ContentType "application/x-www-form-urlencoded" -WebSession $session -TimeoutSec 10
if ($result.code -ne 200) {
    throw "XXL-JOB admin login failed: code=$($result.code) msg=$($result.msg)"
}

$index = Invoke-WebRequest -Uri "$AdminBaseUrl/" -UseBasicParsing -WebSession $session -TimeoutSec 10
if ($index.StatusCode -ne 200) {
    throw "XXL-JOB admin index check failed: status=$($index.StatusCode)"
}

Write-Output "status=OK admin=$AdminBaseUrl login=OK user=$Username"
