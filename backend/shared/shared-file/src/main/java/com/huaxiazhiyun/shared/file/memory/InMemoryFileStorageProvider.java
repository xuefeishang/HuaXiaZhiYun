package com.huaxiazhiyun.shared.file.memory;

import com.huaxiazhiyun.shared.file.FileStorageException;
import com.huaxiazhiyun.shared.file.FileStorageProvider;
import com.huaxiazhiyun.shared.file.FileStorageProviderType;
import com.huaxiazhiyun.shared.file.FileStorageReference;
import com.huaxiazhiyun.shared.file.ObjectKeyPolicy;
import com.huaxiazhiyun.shared.file.StoreFileCommand;
import com.huaxiazhiyun.shared.file.support.FileContent;
import java.io.ByteArrayInputStream;
import java.io.InputStream;
import java.net.URI;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

public class InMemoryFileStorageProvider implements FileStorageProvider {

    private final String bucket;
    private final ObjectKeyPolicy objectKeyPolicy;
    private final Map<String, byte[]> objects = new ConcurrentHashMap<>();

    public InMemoryFileStorageProvider(String bucket, ObjectKeyPolicy objectKeyPolicy) {
        this.bucket = requireText(bucket, "bucket");
        this.objectKeyPolicy = objectKeyPolicy;
    }

    @Override
    public FileStorageProviderType providerType() {
        return FileStorageProviderType.MEMORY;
    }

    @Override
    public FileStorageReference store(StoreFileCommand command) {
        FileContent content = FileContent.read(command.content());
        String objectKey = objectKeyPolicy.buildObjectKey(
                command.tenantId(),
                command.businessScope(),
                command.originalFilename()
        );
        objects.put(objectKey, content.bytes().clone());
        return new FileStorageReference(
                providerType(),
                bucket,
                objectKey,
                command.tenantId(),
                command.businessScope(),
                command.originalFilename(),
                command.contentType(),
                content.bytes().length,
                content.sha256(),
                command.visibility(),
                command.metadata(),
                command.createdBy(),
                Instant.now()
        );
    }

    @Override
    public InputStream open(FileStorageReference reference) {
        assertReferenceProvider(reference);
        byte[] bytes = objects.get(reference.objectKey());
        if (bytes == null) {
            throw new FileStorageException("File object not found: " + reference.objectKey());
        }
        return new ByteArrayInputStream(bytes.clone());
    }

    @Override
    public void delete(FileStorageReference reference) {
        assertReferenceProvider(reference);
        objects.remove(reference.objectKey());
    }

    @Override
    public URI presignDownload(FileStorageReference reference, Duration ttl) {
        assertReferenceProvider(reference);
        return URI.create("memory://" + bucket + "/" + reference.objectKey() + "?ttlSeconds=" + ttl.toSeconds());
    }

    private void assertReferenceProvider(FileStorageReference reference) {
        if (reference.providerType() != providerType()) {
            throw new FileStorageException("Reference provider mismatch: " + reference.providerType());
        }
    }

    private static String requireText(String value, String field) {
        if (value == null || value.isBlank()) {
            throw new IllegalArgumentException(field + " is required");
        }
        return value.strip();
    }
}
