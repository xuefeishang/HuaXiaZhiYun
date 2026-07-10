param(
    [string]$BaseUrl = "http://127.0.0.1:13100",
    [string]$TraceId = "",
    [int]$Retries = 10,
    [int]$RetryDelaySeconds = 2
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($TraceId)) {
    $TraceId = "trace-smoke-{0}" -f ([guid]::NewGuid().ToString("N"))
}

function Get-UnixTimeNanoseconds {
    return [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() * 1000000
}

function New-LogLine {
    param(
        [string]$Service,
        [string]$Stage
    )

    return @{
        traceId = $TraceId
        service = $Service
        stage = $Stage
        message = "huaxia observability smoke"
        timestamp = [DateTimeOffset]::UtcNow.ToString("o")
    } | ConvertTo-Json -Compress
}

$gatewayValue = @(
    [string](Get-UnixTimeNanoseconds),
    (New-LogLine -Service "platform-gateway" -Stage "gateway_request_received")
)

$outboxValue = @(
    [string](Get-UnixTimeNanoseconds),
    (New-LogLine -Service "platform-event-outbox" -Stage "outbox_event_pending")
)

$streams = @(
    @{
        stream = @{
            job = "huaxia-observability-smoke"
            service = "platform-gateway"
            trace_id = $TraceId
            stage = "gateway"
        }
        values = @(,$gatewayValue)
    },
    @{
        stream = @{
            job = "huaxia-observability-smoke"
            service = "platform-event-outbox"
            trace_id = $TraceId
            stage = "outbox"
        }
        values = @(,$outboxValue)
    }
)

$pushBody = @{ streams = $streams } | ConvertTo-Json -Depth 20
Invoke-RestMethod -Method Post -Uri "$BaseUrl/loki/api/v1/push" -ContentType "application/json" -Body $pushBody | Out-Null

$query = [uri]::EscapeDataString("{trace_id=`"$TraceId`"}")
$result = $null
$entryCount = 0

for ($attempt = 1; $attempt -le $Retries; $attempt++) {
    $result = Invoke-RestMethod -Method Get -Uri "$BaseUrl/loki/api/v1/query_range?query=$query&limit=10"
    $entryCount = 0

    foreach ($stream in $result.data.result) {
        $entryCount += $stream.values.Count
    }

    if ($entryCount -ge 2) {
        break
    }

    Start-Sleep -Seconds $RetryDelaySeconds
}

if ($entryCount -lt 2) {
    throw "Loki trace smoke failed: expected at least 2 log entries for trace_id=$TraceId, got $entryCount"
}

[pscustomobject]@{
    status = "OK"
    traceId = $TraceId
    entries = $entryCount
    query = "{trace_id=`"$TraceId`"}"
    rollback = "Stop observability profile or leave diagnostic streams idle"
} | ConvertTo-Json -Depth 5
