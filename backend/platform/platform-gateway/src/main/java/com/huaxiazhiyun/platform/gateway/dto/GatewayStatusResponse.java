package com.huaxiazhiyun.platform.gateway.dto;

import java.net.URI;
import java.util.List;

public record GatewayStatusResponse(
        String service,
        String status,
        String routeMode,
        String authMode,
        boolean authenticationRequired,
        URI pricingCompatUri,
        List<String> staticRouteIds,
        boolean nacosDynamicRouteReserved,
        boolean sentinelEnabled,
        String sentinelRouteId,
        double sentinelQps,
        long sentinelIntervalSec,
        String rollbackSwitch,
        String rollbackHint
) {
}
