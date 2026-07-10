package com.huaxiazhiyun.platform.gateway.application;

import com.huaxiazhiyun.platform.gateway.config.PlatformGatewayProperties;
import com.huaxiazhiyun.platform.gateway.dto.GatewayStatusResponse;
import java.util.List;
import org.springframework.cloud.gateway.route.RouteDefinition;
import org.springframework.cloud.gateway.route.RouteDefinitionLocator;
import org.springframework.stereotype.Service;
import reactor.core.publisher.Mono;

@Service
public class GatewayStatusService {

    private final PlatformGatewayProperties properties;
    private final RouteDefinitionLocator routeDefinitionLocator;

    public GatewayStatusService(
            PlatformGatewayProperties properties,
            RouteDefinitionLocator routeDefinitionLocator
    ) {
        this.properties = properties;
        this.routeDefinitionLocator = routeDefinitionLocator;
    }

    public Mono<GatewayStatusResponse> currentStatus() {
        return routeDefinitionLocator.getRouteDefinitions()
                .map(RouteDefinition::getId)
                .collectList()
                .defaultIfEmpty(List.of())
                .map(routeIds -> new GatewayStatusResponse(
                        "platform-gateway",
                        "UP",
                        properties.getRouteMode(),
                        properties.getAuthMode(),
                        properties.isAuthenticationRequired(),
                        properties.getPricingCompatUri(),
                        routeIds,
                        true,
                        properties.getSentinel().isEnabled(),
                        properties.getSentinel().getRouteId(),
                        properties.getSentinel().getQps(),
                        properties.getSentinel().getIntervalSec(),
                        "spring.cloud.gateway.enabled / platform.gateway.sentinel.enabled",
                        "Stop platform-gateway, set PLATFORM_GATEWAY_ENABLED=false, or set PLATFORM_GATEWAY_SENTINEL_ENABLED=false; keep legacy direct URL available during the compatibility window."
                ));
    }
}
