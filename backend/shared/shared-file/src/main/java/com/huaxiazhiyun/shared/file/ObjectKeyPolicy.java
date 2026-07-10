package com.huaxiazhiyun.shared.file;

import java.time.Clock;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.Locale;
import java.util.Objects;
import java.util.UUID;
import java.util.function.Supplier;

public class ObjectKeyPolicy {

    private static final DateTimeFormatter DATE_FORMAT = DateTimeFormatter.BASIC_ISO_DATE;

    private final Clock clock;
    private final Supplier<UUID> uuidSupplier;
    private final String prefix;

    public ObjectKeyPolicy(Clock clock, Supplier<UUID> uuidSupplier, String prefix) {
        this.clock = Objects.requireNonNull(clock, "clock is required");
        this.uuidSupplier = Objects.requireNonNull(uuidSupplier, "uuidSupplier is required");
        this.prefix = normalizeSegment(prefix == null ? "platform" : prefix);
    }

    public static ObjectKeyPolicy platformDefault() {
        return new ObjectKeyPolicy(Clock.systemUTC(), UUID::randomUUID, "platform");
    }

    public String buildObjectKey(String tenantId, String businessScope, String originalFilename) {
        String date = LocalDate.now(clock).format(DATE_FORMAT);
        String filename = normalizeFilename(originalFilename);
        return String.join(
                "/",
                prefix,
                normalizeSegment(tenantId),
                normalizeSegment(businessScope),
                date,
                uuidSupplier.get().toString() + "-" + filename
        );
    }

    private static String normalizeSegment(String value) {
        String normalized = requireText(value)
                .toLowerCase(Locale.ROOT)
                .replaceAll("[^a-z0-9._-]+", "-")
                .replaceAll("-{2,}", "-")
                .replaceAll("(^[-.]+|[-.]+$)", "");
        if (normalized.isBlank()) {
            throw new IllegalArgumentException("storage path segment is empty after normalization");
        }
        return normalized;
    }

    private static String normalizeFilename(String filename) {
        String normalized = requireText(filename)
                .replace("\\", "/");
        int lastSlash = normalized.lastIndexOf('/');
        if (lastSlash >= 0) {
            normalized = normalized.substring(lastSlash + 1);
        }
        normalized = normalized
                .replaceAll("[\\p{Cntrl}]+", "")
                .replaceAll("[^\\p{L}\\p{N}._-]+", "-")
                .replaceAll("-{2,}", "-")
                .replaceAll("(^[-.]+|[-.]+$)", "");
        if (normalized.isBlank() || ".".equals(normalized) || "..".equals(normalized)) {
            return "file";
        }
        return normalized;
    }

    private static String requireText(String value) {
        if (value == null || value.isBlank()) {
            throw new IllegalArgumentException("value is required");
        }
        return value.strip();
    }
}
