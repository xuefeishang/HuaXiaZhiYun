param(
    [string] $EnvFile = ".\deploy\docker-compose\platform-infra.env.example",
    [string] $MysqlContainer = "huaxia-platform-mysql",
    [string] $DbName = "",
    [string] $DbUser = "",
    [string] $DbPassword = "",
    [string] $SchemaFile = ".\deploy\xxl-job\tables_xxl_job_2.4.2.sql"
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

if ([string]::IsNullOrWhiteSpace($DbName)) {
    $DbName = Get-EnvFileValue "XXL_JOB_DB_NAME" "xxl_job"
}
if ([string]::IsNullOrWhiteSpace($DbUser)) {
    $DbUser = Get-EnvFileValue "XXL_JOB_DB_USER" "root"
}
if ([string]::IsNullOrWhiteSpace($DbPassword)) {
    $DbPassword = Get-EnvFileValue "XXL_JOB_DB_PASSWORD" (Get-EnvFileValue "MYSQL_ROOT_PASSWORD" "")
}
if ([string]::IsNullOrWhiteSpace($DbPassword)) {
    throw "MySQL password is required. Set XXL_JOB_DB_PASSWORD or MYSQL_ROOT_PASSWORD."
}

$schemaPath = Resolve-Path -LiteralPath $SchemaFile
$containerStatus = (& docker inspect -f "{{.State.Running}}" $MysqlContainer 2>$null)
if ($LASTEXITCODE -ne 0 -or $containerStatus -ne "true") {
    throw "MySQL container '$MysqlContainer' is not running."
}

$existsSql = "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='$DbName' AND table_name='xxl_job_lock';"
$tableExists = (& docker exec -e "MYSQL_PWD=$DbPassword" $MysqlContainer mysql -u $DbUser -N -B -e $existsSql).Trim()
if ($LASTEXITCODE -ne 0) {
    throw "Failed to inspect XXL-JOB schema."
}

if ([int]$tableExists -gt 0) {
    $tableCount = (& docker exec -e "MYSQL_PWD=$DbPassword" $MysqlContainer mysql -u $DbUser -N -B -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='$DbName' AND table_name LIKE 'xxl_job_%';").Trim()
    Write-Output "status=SKIPPED reason=schema_exists database=$DbName xxlJobTables=$tableCount"
    exit 0
}

docker cp $schemaPath "$MysqlContainer`:/tmp/tables_xxl_job_2.4.2.sql" | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Failed to copy schema into MySQL container."
}

& docker exec -e "MYSQL_PWD=$DbPassword" $MysqlContainer mysql -u $DbUser -D $DbName -e "source /tmp/tables_xxl_job_2.4.2.sql"
if ($LASTEXITCODE -ne 0) {
    throw "Failed to initialize XXL-JOB schema."
}

$summarySql = @"
SELECT
  (SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='$DbName' AND table_name LIKE 'xxl_job_%') AS table_count,
  (SELECT COUNT(*) FROM $DbName.xxl_job_user) AS user_count,
  (SELECT COUNT(*) FROM $DbName.xxl_job_group) AS group_count;
"@
$summary = (& docker exec -e "MYSQL_PWD=$DbPassword" $MysqlContainer mysql -u $DbUser -N -B -e $summarySql).Trim()
if ($LASTEXITCODE -ne 0) {
    throw "XXL-JOB schema was imported but summary query failed."
}

$parts = $summary -split "\s+"
Write-Output "status=OK database=$DbName xxlJobTables=$($parts[0]) users=$($parts[1]) groups=$($parts[2])"
