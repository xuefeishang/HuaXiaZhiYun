package com.huaxiazhiyun.shared.file;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class ObjectKeyPolicyTests {

    @Test
    void buildsTenantScopedAuditableObjectKeyAndStripsPathTraversal() {
        ObjectKeyPolicy policy = new ObjectKeyPolicy(
                Clock.fixed(Instant.parse("2026-07-07T00:00:00Z"), ZoneOffset.UTC),
                () -> UUID.fromString("00000000-0000-0000-0000-000000000001"),
                "platform-files"
        );

        String objectKey = policy.buildObjectKey(
                "Tenant A",
                "Price Publish",
                "../secret/价格 表.xlsx"
        );

        assertThat(objectKey)
                .isEqualTo("platform-files/tenant-a/price-publish/20260707/00000000-0000-0000-0000-000000000001-价格-表.xlsx")
                .doesNotContain("..")
                .doesNotContain("\\");
    }
}
