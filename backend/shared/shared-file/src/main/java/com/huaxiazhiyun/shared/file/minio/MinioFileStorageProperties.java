package com.huaxiazhiyun.shared.file.minio;

import java.util.Objects;

public record MinioFileStorageProperties(
        String endpoint,
        String bucket,
        String accessKey,
        String secretKey,
        String region,
        boolean createBucketIfMissing,
        String objectKeyPrefix
) {

    public MinioFileStorageProperties {
        endpoint = requireText(endpoint, "endpoint");
        bucket = requireText(bucket, "bucket");
        accessKey = requireText(accessKey, "accessKey");
        secretKey = requireText(secretKey, "secretKey");
        region = Objects.requireNonNullElse(region, "us-east-1");
        objectKeyPrefix = Objects.requireNonNullElse(objectKeyPrefix, "platform");
    }

    private static String requireText(String value, String field) {
        if (value == null || value.isBlank()) {
            throw new IllegalArgumentException(field + " is required");
        }
        return value.strip();
    }
}
