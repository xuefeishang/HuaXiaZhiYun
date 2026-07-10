package com.huaxiazhiyun.shared.file;

import java.io.ByteArrayInputStream;
import java.io.InputStream;
import java.util.Map;
import java.util.Objects;

public record StoreFileCommand(
        String tenantId,
        String businessScope,
        String originalFilename,
        String contentType,
        long contentLength,
        InputStream content,
        FileVisibility visibility,
        Map<String, String> metadata,
        String createdBy
) {

    public StoreFileCommand {
        tenantId = requireText(tenantId, "tenantId");
        businessScope = requireText(businessScope, "businessScope");
        originalFilename = requireText(originalFilename, "originalFilename");
        contentType = requireText(contentType, "contentType");
        if (contentLength < 0) {
            throw new IllegalArgumentException("contentLength must not be negative");
        }
        content = Objects.requireNonNull(content, "content is required");
        visibility = Objects.requireNonNull(visibility, "visibility is required");
        metadata = metadata == null ? Map.of() : Map.copyOf(metadata);
        createdBy = requireText(createdBy, "createdBy");
    }

    public static StoreFileCommand fromBytes(
            String tenantId,
            String businessScope,
            String originalFilename,
            String contentType,
            byte[] content,
            FileVisibility visibility,
            Map<String, String> metadata,
            String createdBy
    ) {
        byte[] safeContent = Objects.requireNonNull(content, "content is required").clone();
        return new StoreFileCommand(
                tenantId,
                businessScope,
                originalFilename,
                contentType,
                safeContent.length,
                new ByteArrayInputStream(safeContent),
                visibility,
                metadata,
                createdBy
        );
    }

    private static String requireText(String value, String field) {
        if (value == null || value.isBlank()) {
            throw new IllegalArgumentException(field + " is required");
        }
        return value.strip();
    }
}
