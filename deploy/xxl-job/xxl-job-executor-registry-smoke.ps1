param(
    [string] $EnvFile = ".\deploy\docker-compose\platform-infra.env.example",
    [string] $AdminBaseUrl = "",
    [string] $AccessToken = "",
    [string] $AppName = "platform-scheduler-smoke",
    [string] $ExecutorAddress = "http://host.docker.internal:19999/",
    [string] $MysqlContainer = "huaxia-platform-mysql",
    [string] $DbName = "",
    [string] $DbUser = "",
    [string] $DbPassword = ""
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
if ([string]::IsNullOrWhiteSpace($AccessToken)) {
    $AccessToken = Get-EnvFileValue "XXL_JOB_ACCESS_TOKEN" ""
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
if ([string]::IsNullOrWhiteSpace($AccessToken)) {
    throw "XXL-JOB access token is required. Set XXL_JOB_ACCESS_TOKEN."
}
if ([string]::IsNullOrWhiteSpace($DbPassword)) {
    throw "MySQL password is required. Set XXL_JOB_DB_PASSWORD or MYSQL_ROOT_PASSWORD."
}

$AdminBaseUrl = $AdminBaseUrl.TrimEnd("/")

$escapedAppName = $AppName.Replace("'", "''")
$escapedTitle = "Scheduler"
$ensureGroupSql = @"
INSERT INTO $DbName.xxl_job_group(app_name, title, address_type, address_list, update_time)
SELECT '$escapedAppName', '$escapedTitle', 0, NULL, NOW()
WHERE NOT EXISTS (
  SELECT 1 FROM $DbName.xxl_job_group WHERE app_name = '$escapedAppName'
);
"@
& docker exec -e "MYSQL_PWD=$DbPassword" $MysqlContainer mysql -u $DbUser -e $ensureGroupSql
if ($LASTEXITCODE -ne 0) {
    throw "Failed to ensure XXL-JOB executor group."
}

$groupQuerySql = "SELECT id FROM $DbName.xxl_job_group WHERE app_name='$escapedAppName' ORDER BY id LIMIT 1;"
$groupId = (& docker exec -e "MYSQL_PWD=$DbPassword" $MysqlContainer mysql -u $DbUser -N -B -e $groupQuerySql).Trim()
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($groupId)) {
    throw "Failed to locate XXL-JOB executor group."
}

$smokeHandler = "platformSmokeJobHandler"
$ensureJobSql = @"
INSERT INTO $DbName.xxl_job_info(
  job_group, job_desc, add_time, update_time, author, alarm_email,
  schedule_type, schedule_conf, misfire_strategy, executor_route_strategy,
  executor_handler, executor_param, executor_block_strategy, executor_timeout,
  executor_fail_retry_count, glue_type, glue_source, glue_remark, glue_updatetime,
  child_jobid, trigger_status, trigger_last_time, trigger_next_time
)
SELECT
  $groupId, 'Platform scheduler smoke', NOW(), NOW(), 'platform', '',
  'NONE', NULL, 'DO_NOTHING', 'FIRST',
  '$smokeHandler', '', 'SERIAL_EXECUTION', 30,
  2, 'BEAN', '', 'P1 smoke job', NOW(),
  '', 0, 0, 0
WHERE NOT EXISTS (
  SELECT 1 FROM $DbName.xxl_job_info WHERE job_group=$groupId AND executor_handler='$smokeHandler'
);
UPDATE $DbName.xxl_job_info
SET executor_fail_retry_count=2,
    trigger_status=0,
    executor_timeout=30,
    update_time=NOW()
WHERE job_group=$groupId AND executor_handler='$smokeHandler';
"@
& docker exec -e "MYSQL_PWD=$DbPassword" $MysqlContainer mysql -u $DbUser -e $ensureJobSql
if ($LASTEXITCODE -ne 0) {
    throw "Failed to ensure XXL-JOB smoke job policy."
}

$payload = @{
    registryGroup = "EXECUTOR"
    registryKey = $AppName
    registryValue = $ExecutorAddress
} | ConvertTo-Json -Compress
$headers = @{
    "XXL-JOB-ACCESS-TOKEN" = $AccessToken
}
$result = Invoke-RestMethod -Uri "$AdminBaseUrl/api/registry" -Method Post -Headers $headers -Body $payload -ContentType "application/json" -TimeoutSec 10
if ($result.code -ne 200) {
    throw "XXL-JOB executor registry failed: code=$($result.code) msg=$($result.msg)"
}

$querySql = "SELECT COUNT(*) FROM $DbName.xxl_job_registry WHERE registry_group='EXECUTOR' AND registry_key='$escapedAppName' AND registry_value='$ExecutorAddress';"
$registryCount = (& docker exec -e "MYSQL_PWD=$DbPassword" $MysqlContainer mysql -u $DbUser -N -B -e $querySql).Trim()
if ($LASTEXITCODE -ne 0 -or [int]$registryCount -lt 1) {
    throw "XXL-JOB executor registry row was not found."
}

$jobQuerySql = "SELECT id, executor_fail_retry_count, trigger_status, executor_timeout FROM $DbName.xxl_job_info WHERE job_group=$groupId AND executor_handler='$smokeHandler' ORDER BY id LIMIT 1;"
$jobPolicy = (& docker exec -e "MYSQL_PWD=$DbPassword" $MysqlContainer mysql -u $DbUser -N -B -e $jobQuerySql).Trim()
if ($LASTEXITCODE -ne 0) {
    throw "Failed to inspect XXL-JOB smoke job policy."
}
$jobParts = $jobPolicy -split "\s+"

Write-Output "status=OK admin=$AdminBaseUrl app=$AppName groupId=$groupId registered=$registryCount jobId=$($jobParts[0]) retry=$($jobParts[1]) triggerStatus=$($jobParts[2]) timeoutSeconds=$($jobParts[3]) address=$ExecutorAddress"
