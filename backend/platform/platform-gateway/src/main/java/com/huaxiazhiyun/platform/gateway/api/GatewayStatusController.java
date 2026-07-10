package com.huaxiazhiyun.platform.gateway.api;

import com.huaxiazhiyun.platform.gateway.application.GatewayStatusService;
import com.huaxiazhiyun.platform.gateway.dto.GatewayStatusResponse;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import reactor.core.publisher.Mono;

@RestController
@RequestMapping("/gateway")
public class GatewayStatusController {

    private final GatewayStatusService gatewayStatusService;

    public GatewayStatusController(GatewayStatusService gatewayStatusService) {
        this.gatewayStatusService = gatewayStatusService;
    }

    @GetMapping("/status")
    public Mono<GatewayStatusResponse> status() {
        return gatewayStatusService.currentStatus();
    }
}
