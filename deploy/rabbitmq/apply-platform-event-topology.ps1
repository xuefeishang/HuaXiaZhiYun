param(
    [string]$BaseUrl = "http://127.0.0.1:15673",
    [string]$VHost = "/",
    [Parameter(Mandatory = $true)]
    [string]$Username,
    [Parameter(Mandatory = $true)]
    [string]$Password,
    [string]$TopologyFile = ".\deploy\rabbitmq\platform-event-topology.json"
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $TopologyFile)) {
    throw "Topology file not found: $TopologyFile"
}

$encodedVHost = [uri]::EscapeDataString($VHost)
$pair = "{0}:{1}" -f $Username, $Password
$basic = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($pair))
$headers = @{
    Authorization = "Basic $basic"
}

function Invoke-RabbitApi {
    param(
        [ValidateSet("GET", "PUT", "POST")]
        [string]$Method,
        [string]$Path,
        [object]$Body = $null
    )

    $uri = "$BaseUrl/api/$Path"
    if ($null -eq $Body) {
        return Invoke-RestMethod -Method $Method -Uri $uri -Headers $headers
    }

    $json = $Body | ConvertTo-Json -Depth 20
    return Invoke-RestMethod -Method $Method -Uri $uri -Headers $headers -ContentType "application/json" -Body $json
}

$topology = Get-Content -LiteralPath $TopologyFile -Raw | ConvertFrom-Json

foreach ($exchange in $topology.exchanges) {
    $exchangeName = [uri]::EscapeDataString($exchange.name)
    Invoke-RabbitApi -Method PUT -Path "exchanges/$encodedVHost/$exchangeName" -Body @{
        type = $exchange.type
        durable = [bool]$exchange.durable
        auto_delete = [bool]$exchange.autoDelete
        arguments = @{}
    } | Out-Null
}

foreach ($queue in $topology.queues) {
    $queueName = [uri]::EscapeDataString($queue.name)
    $arguments = @{}
    if ($queue.arguments) {
        $queue.arguments.PSObject.Properties | ForEach-Object {
            $arguments[$_.Name] = $_.Value
        }
    }
    Invoke-RabbitApi -Method PUT -Path "queues/$encodedVHost/$queueName" -Body @{
        durable = [bool]$queue.durable
        auto_delete = $false
        arguments = $arguments
    } | Out-Null
}

foreach ($binding in $topology.bindings) {
    $source = [uri]::EscapeDataString($binding.source)
    $destination = [uri]::EscapeDataString($binding.destination)
    $existingBindings = Invoke-RabbitApi -Method GET -Path "bindings/$encodedVHost/e/$source/q/$destination"
    $bindingExists = $existingBindings | Where-Object {
        $_.routing_key -eq $binding.routingKey -and $_.arguments.PSObject.Properties.Count -eq 0
    }

    if (-not $bindingExists) {
        Invoke-RabbitApi -Method POST -Path "bindings/$encodedVHost/e/$source/q/$destination" -Body @{
            routing_key = $binding.routingKey
            arguments = @{}
        } | Out-Null
    }
}

$verifiedExchanges = @()
foreach ($exchange in $topology.exchanges) {
    $exchangeName = [uri]::EscapeDataString($exchange.name)
    Invoke-RabbitApi -Method GET -Path "exchanges/$encodedVHost/$exchangeName" | Out-Null
    $verifiedExchanges += $exchange.name
}

$verifiedQueues = @()
foreach ($queue in $topology.queues) {
    $queueName = [uri]::EscapeDataString($queue.name)
    Invoke-RabbitApi -Method GET -Path "queues/$encodedVHost/$queueName" | Out-Null
    $verifiedQueues += $queue.name
}

[pscustomobject]@{
    status = "OK"
    exchanges = $verifiedExchanges
    queues = $verifiedQueues
    dispatcherRollback = "Set huaxia.platform-event.outbox.dispatcher-enabled=false"
} | ConvertTo-Json -Depth 5
