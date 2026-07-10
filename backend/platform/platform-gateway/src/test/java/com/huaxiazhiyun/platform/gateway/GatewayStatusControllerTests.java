package com.huaxiazhiyun.platform.gateway;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.cloud.gateway.route.RouteDefinition;
import org.springframework.cloud.gateway.route.RouteDefinitionLocator;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.test.web.reactive.server.WebTestClient;

@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
class GatewayStatusControllerTests {

    private final WebTestClient webTestClient;

    @Autowired
    private RouteDefinitionLocator routeDefinitionLocator;

    GatewayStatusControllerTests(@LocalServerPort int port) {
        this.webTestClient = WebTestClient.bindToServer()
                .baseUrl("http://localhost:" + port)
                .build();
    }

    @Test
    void statusReturnsStaticGatewayRouteAndRollbackHint() {
        webTestClient.get()
                .uri("/gateway/status")
                .exchange()
                .expectStatus().isOk()
                .expectBody()
                .jsonPath("$.service").isEqualTo("platform-gateway")
                .jsonPath("$.status").isEqualTo("UP")
                .jsonPath("$.routeMode").isEqualTo("static")
                .jsonPath("$.staticRouteIds[0]").isEqualTo("pricing-compat-static")
                .jsonPath("$.nacosDynamicRouteReserved").isEqualTo(true)
                .jsonPath("$.sentinelEnabled").isEqualTo(true)
                .jsonPath("$.sentinelRouteId").isEqualTo("pricing-compat-static")
                .jsonPath("$.sentinelQps").isEqualTo(2.0)
                .jsonPath("$.sentinelIntervalSec").isEqualTo(1)
                .jsonPath("$.rollbackSwitch").isEqualTo("spring.cloud.gateway.enabled / platform.gateway.sentinel.enabled");
    }

    @Test
    void routeDefinitionKeepsPricingCompatAsStaticEntry() {
        List<String> routeIds = routeDefinitionLocator.getRouteDefinitions()
                .map(RouteDefinition::getId)
                .collectList()
                .block();

        assertThat(routeIds).contains("pricing-compat-static");
    }
}
