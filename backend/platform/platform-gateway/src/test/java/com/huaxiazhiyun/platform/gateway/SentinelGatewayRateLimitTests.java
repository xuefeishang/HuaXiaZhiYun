package com.huaxiazhiyun.platform.gateway;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.test.web.reactive.server.WebTestClient;

@SpringBootTest(
        webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
        properties = {
                "platform.gateway.sentinel.enabled=true",
                "platform.gateway.sentinel.qps=0"
        }
)
class SentinelGatewayRateLimitTests {

    private final WebTestClient webTestClient;

    SentinelGatewayRateLimitTests(@LocalServerPort int port) {
        this.webTestClient = WebTestClient.bindToServer()
                .baseUrl("http://localhost:" + port)
                .build();
    }

    @Test
    void pricingCompatRouteReturnsUnifiedRateLimitErrorWhenSentinelRuleIsExceeded() {
        webTestClient.get()
                .uri("/compat/pricing/api/prices")
                .header("X-Huaxia-Trace-Id", "trace-sentinel-001")
                .exchange()
                .expectStatus().isEqualTo(429)
                .expectBody()
                .jsonPath("$.code").isEqualTo("PLATFORM_GATEWAY_RATE_LIMITED")
                .jsonPath("$.routeId").isEqualTo("pricing-compat-static");
    }
}
