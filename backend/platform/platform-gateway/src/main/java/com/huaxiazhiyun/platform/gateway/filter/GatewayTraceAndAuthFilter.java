package com.huaxiazhiyun.platform.gateway.filter;

import com.huaxiazhiyun.platform.gateway.config.PlatformGatewayProperties;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.UUID;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.cloud.gateway.filter.GatewayFilterChain;
import org.springframework.cloud.gateway.filter.GlobalFilter;
import org.springframework.core.Ordered;
import org.springframework.core.io.buffer.DataBuffer;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.server.reactive.ServerHttpRequest;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;
import org.springframework.web.server.ServerWebExchange;
import reactor.core.publisher.Mono;

@Component
public class GatewayTraceAndAuthFilter implements GlobalFilter, Ordered {

    private static final Logger log = LoggerFactory.getLogger(GatewayTraceAndAuthFilter.class);
    private static final String TRACE_HEADER = "X-Huaxia-Trace-Id";

    private static final List<String> PUBLIC_PATH_PREFIXES = List.of(
            "/actuator/health",
            "/actuator/info",
            "/gateway/status"
    );

    private final PlatformGatewayProperties properties;

    public GatewayTraceAndAuthFilter(PlatformGatewayProperties properties) {
        this.properties = properties;
    }

    @Override
    public Mono<Void> filter(ServerWebExchange exchange, GatewayFilterChain chain) {
        String traceId = resolveTraceId(exchange);
        String path = exchange.getRequest().getPath().pathWithinApplication().value();
        ServerHttpRequest request = exchange.getRequest().mutate()
                .headers(headers -> {
                    headers.set(TRACE_HEADER, traceId);
                    headers.set("X-Huaxia-Gateway", "platform-gateway");
                    headers.set("X-Huaxia-Auth-Mode", properties.getAuthMode());
                })
                .build();
        ServerWebExchange tracedExchange = exchange.mutate().request(request).build();
        tracedExchange.getResponse().getHeaders().set(TRACE_HEADER, traceId);

        log.info(
                "gateway_request_received traceId={} method={} path={} routeMode={} authMode={}",
                traceId,
                tracedExchange.getRequest().getMethod(),
                path,
                properties.getRouteMode(),
                properties.getAuthMode()
        );

        if (properties.isAuthenticationRequired()
                && !isPublicEndpoint(tracedExchange)
                && !hasAuthCredential(tracedExchange)) {
            return rejectUnauthorized(tracedExchange, traceId, path);
        }

        return chain.filter(tracedExchange)
                .doOnSuccess(unused -> log.info(
                        "gateway_request_completed traceId={} status={} path={}",
                        traceId,
                        tracedExchange.getResponse().getStatusCode(),
                        path
                ))
                .doOnError(error -> log.warn(
                        "gateway_request_failed traceId={} path={} errorType={} errorMessage={}",
                        traceId,
                        path,
                        error.getClass().getSimpleName(),
                        error.getMessage()
                ));
    }

    @Override
    public int getOrder() {
        return -200;
    }

    private String resolveTraceId(ServerWebExchange exchange) {
        String existingTraceId = exchange.getRequest().getHeaders().getFirst(TRACE_HEADER);
        if (StringUtils.hasText(existingTraceId)) {
            return existingTraceId;
        }
        return UUID.randomUUID().toString();
    }

    private boolean isPublicEndpoint(ServerWebExchange exchange) {
        String path = exchange.getRequest().getPath().pathWithinApplication().value();
        return PUBLIC_PATH_PREFIXES.stream().anyMatch(path::startsWith);
    }

    private boolean hasAuthCredential(ServerWebExchange exchange) {
        HttpHeaders headers = exchange.getRequest().getHeaders();
        return StringUtils.hasText(headers.getFirst(HttpHeaders.AUTHORIZATION))
                || StringUtils.hasText(headers.getFirst("X-API-Key"));
    }

    private Mono<Void> rejectUnauthorized(ServerWebExchange exchange, String traceId, String path) {
        log.warn(
                "gateway_request_rejected traceId={} status=401 path={} code=PLATFORM_GATEWAY_AUTH_REQUIRED",
                traceId,
                path
        );
        exchange.getResponse().setStatusCode(HttpStatus.UNAUTHORIZED);
        exchange.getResponse().getHeaders().setContentType(MediaType.APPLICATION_JSON);
        String body = "{\"code\":\"PLATFORM_GATEWAY_AUTH_REQUIRED\","
                + "\"message\":\"Authorization header or X-API-Key is required by platform gateway.\","
                + "\"traceId\":\"" + traceId + "\"}";
        DataBuffer buffer = exchange.getResponse()
                .bufferFactory()
                .wrap(body.getBytes(StandardCharsets.UTF_8));
        return exchange.getResponse().writeWith(Mono.just(buffer));
    }
}
