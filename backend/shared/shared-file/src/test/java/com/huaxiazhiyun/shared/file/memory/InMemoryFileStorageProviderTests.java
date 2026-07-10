package com.huaxiazhiyun.shared.file.memory;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.huaxiazhiyun.shared.file.FileStorageException;
import com.huaxiazhiyun.shared.file.FileStorageProviderType;
import com.huaxiazhiyun.shared.file.FileVisibility;
import com.huaxiazhiyun.shared.file.ObjectKeyPolicy;
import com.huaxiazhiyun.shared.file.StoreFileCommand;
import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class InMemoryFileStorageProviderTests {

    @Test
    void storesBusinessSafeReferenceAndReadsContentBack() throws Exception {
        InMemoryFileStorageProvider provider = new InMemoryFileStorageProvider(
                "huaxia-platform-files",
                new ObjectKeyPolicy(
                        Clock.fixed(Instant.parse("2026-07-07T00:00:00Z"), ZoneOffset.UTC),
                        () -> UUID.fromString("00000000-0000-0000-0000-000000000002"),
                        "platform"
                )
        );
        byte[] content = "hello file storage".getBytes(StandardCharsets.UTF_8);

        var reference = provider.store(StoreFileCommand.fromBytes(
                "tenant-001",
                "pricing-attachment",
                "quote.txt",
                "text/plain",
                content,
                FileVisibility.TENANT_INTERNAL,
                Map.of("auditScenario", "P1_FILE_STORAGE_SMOKE"),
                "system"
        ));

        assertThat(reference.providerType()).isEqualTo(FileStorageProviderType.MEMORY);
        assertThat(reference.bucket()).isEqualTo("huaxia-platform-files");
        assertThat(reference.objectKey())
                .startsWith("platform/tenant-001/pricing-attachment/20260707/")
                .endsWith("-quote.txt");
        assertThat(reference.metadata()).containsEntry("auditScenario", "P1_FILE_STORAGE_SMOKE");
        assertThat(new String(provider.open(reference).readAllBytes(), StandardCharsets.UTF_8))
                .isEqualTo("hello file storage");

        provider.delete(reference);

        assertThatThrownBy(() -> provider.open(reference))
                .isInstanceOf(FileStorageException.class)
                .hasMessageContaining("not found");
    }
}
