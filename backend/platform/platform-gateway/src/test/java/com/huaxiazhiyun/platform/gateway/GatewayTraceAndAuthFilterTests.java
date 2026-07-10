package com.huaxiazhiyun.platform.gateway;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.test.web.reactive.server.WebTestClient;

@SpringBootTest(
        webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
        properties = "platform.gateway.authentication-required=true"
)
@ExtendWith(OutputCaptureExtension.class)
class GatewayTraceAndAuthFilterTests {

    private final WebTestClient webTestClient;

    GatewayTraceAndAuthFilterTests(@LocalServerPort int port) {
        this.webTestClient = WebTestClient.bindToServer()
                .baseUrl("http://localhost:" + port)
                .build();
    }

    @Test
    void protectedGatewayRouteRejectsMissingCredentialWhenAuthIsEnabled(CapturedOutput output) {
        webTestClient.get()
                .uri("/compat/pricing/api/prices")
                .header("X-Huaxia-Trace-Id", "trace-test-001")
                .exchange()
                .expectStatus().isUnauthorized()
                .expectHeader().valueEquals("X-Huaxia-Trace-Id", "trace-test-001")
                .expectBody()
                .jsonPath("$.code").isEqualTo("PLATFORM_GATEWAY_AUTH_REQUIRED")
                .jsonPath("$.traceId").isEqualTo("trace-test-001");

        assertThat(output)
                .contains("gateway_request_received")
                .contains("gateway_request_rejected")
                .contains("traceId=trace-test-001")
                .contains("path=/compat/pricing/api/prices");
    }

    @Test
    void gatewayStatusStaysPublicForHealthAndSmokeChecks() {
        webTestClient.get()
                .uri("/gateway/status")
                .exchange()
                .expectStatus().isOk();
    }
}
