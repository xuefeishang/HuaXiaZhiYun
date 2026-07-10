package com.huaxiazhiyun.shared.file;

import java.time.Instant;
import java.util.Map;
import java.util.Objects;

public record FileStorageReference(
        FileStorageProviderType providerType,
        String bucket,
        String objectKey,
        String tenantId,
        String businessScope,
        String originalFilename,
        String contentType,
        long contentLength,
        String checksumSha256,
        FileVisibility visibility,
        Map<String, String> metadata,
        String createdBy,
        Instant createdAt
) {

    public FileStorageReference {
        Objects.requireNonNull(providerType, "providerType is required");
        bucket = requireText(bucket, "bucket");
        objectKey = requireText(objectKey, "objectKey");
        tenantId = requireText(tenantId, "tenantId");
        businessScope = requireText(businessScope, "businessScope");
        originalFilename = requireText(originalFilename, "originalFilename");
        contentType = requireText(contentType, "contentType");
        if (contentLength < 0) {
            throw new IllegalArgumentException("contentLength must not be negative");
        }
        checksumSha256 = requireText(checksumSha256, "checksumSha256");
        Objects.requireNonNull(visibility, "visibility is required");
        metadata = metadata == null ? Map.of() : Map.copyOf(metadata);
        createdBy = requireText(createdBy, "createdBy");
        createdAt = Objects.requireNonNull(createdAt, "createdAt is required");
    }

    private static String requireText(String value, String field) {
        if (value == null || value.isBlank()) {
            throw new IllegalArgumentException(field + " is required");
        }
        return value.strip();
    }
}
