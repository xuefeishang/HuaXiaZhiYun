package com.huaxiazhiyun.shared.file.minio;

import com.huaxiazhiyun.shared.file.FileStorageException;
import com.huaxiazhiyun.shared.file.FileStorageProvider;
import com.huaxiazhiyun.shared.file.FileStorageProviderType;
import com.huaxiazhiyun.shared.file.FileStorageReference;
import com.huaxiazhiyun.shared.file.ObjectKeyPolicy;
import com.huaxiazhiyun.shared.file.StoreFileCommand;
import com.huaxiazhiyun.shared.file.support.FileContent;
import io.minio.BucketExistsArgs;
import io.minio.GetObjectArgs;
import io.minio.GetPresignedObjectUrlArgs;
import io.minio.MakeBucketArgs;
import io.minio.MinioClient;
import io.minio.PutObjectArgs;
import io.minio.RemoveObjectArgs;
import io.minio.http.Method;
import java.io.ByteArrayInputStream;
import java.io.InputStream;
import java.net.URI;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.UUID;

public class MinioFileStorageProvider implements FileStorageProvider {

    private final MinioFileStorageProperties properties;
    private final MinioClient minioClient;
    private final ObjectKeyPolicy objectKeyPolicy;

    public MinioFileStorageProvider(MinioFileStorageProperties properties) {
        this(
                properties,
                MinioClient.builder()
                        .endpoint(properties.endpoint())
                        .credentials(properties.accessKey(), properties.secretKey())
                        .region(properties.region())
                        .build(),
                new ObjectKeyPolicy(Clock.systemUTC(), UUID::randomUUID, properties.objectKeyPrefix())
        );
    }

    public MinioFileStorageProvider(
            MinioFileStorageProperties properties,
            MinioClient minioClient,
            ObjectKeyPolicy objectKeyPolicy
    ) {
        this.properties = properties;
        this.minioClient = minioClient;
        this.objectKeyPolicy = objectKeyPolicy;
    }

    @Override
    public FileStorageProviderType providerType() {
        return FileStorageProviderType.MINIO;
    }

    @Override
    public FileStorageReference store(StoreFileCommand command) {
        ensureBucket();
        FileContent content = FileContent.read(command.content());
        String objectKey = objectKeyPolicy.buildObjectKey(
                command.tenantId(),
                command.businessScope(),
                command.originalFilename()
        );
        try {
            minioClient.putObject(PutObjectArgs.builder()
                    .bucket(properties.bucket())
                    .object(objectKey)
                    .stream(new ByteArrayInputStream(content.bytes()), content.bytes().length, -1)
                    .contentType(command.contentType())
                    .userMetadata(command.metadata())
                    .build());
            return new FileStorageReference(
                    providerType(),
                    properties.bucket(),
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
        } catch (Exception ex) {
            throw new FileStorageException("Failed to store file object in MinIO", ex);
        }
    }

    @Override
    public InputStream open(FileStorageReference reference) {
        assertReferenceProvider(reference);
        try {
            return minioClient.getObject(GetObjectArgs.builder()
                    .bucket(reference.bucket())
                    .object(reference.objectKey())
                    .build());
        } catch (Exception ex) {
            throw new FileStorageException("Failed to open file object from MinIO", ex);
        }
    }

    @Override
    public void delete(FileStorageReference reference) {
        assertReferenceProvider(reference);
        try {
            minioClient.removeObject(RemoveObjectArgs.builder()
                    .bucket(reference.bucket())
                    .object(reference.objectKey())
                    .build());
        } catch (Exception ex) {
            throw new FileStorageException("Failed to delete file object from MinIO", ex);
        }
    }

    @Override
    public URI presignDownload(FileStorageReference reference, Duration ttl) {
        assertReferenceProvider(reference);
        try {
            String url = minioClient.getPresignedObjectUrl(GetPresignedObjectUrlArgs.builder()
                    .method(Method.GET)
                    .bucket(reference.bucket())
                    .object(reference.objectKey())
                    .expiry(Math.toIntExact(ttl.toSeconds()))
                    .build());
            return URI.create(url);
        } catch (Exception ex) {
            throw new FileStorageException("Failed to create MinIO presigned download URL", ex);
        }
    }

    private void ensureBucket() {
        try {
            boolean exists = minioClient.bucketExists(BucketExistsArgs.builder()
                    .bucket(properties.bucket())
                    .build());
            if (!exists && properties.createBucketIfMissing()) {
                minioClient.makeBucket(MakeBucketArgs.builder()
                        .bucket(properties.bucket())
                        .build());
            } else if (!exists) {
                throw new FileStorageException("MinIO bucket does not exist: " + properties.bucket());
            }
        } catch (FileStorageException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new FileStorageException("Failed to verify MinIO bucket: " + properties.bucket(), ex);
        }
    }

    private void assertReferenceProvider(FileStorageReference reference) {
        if (reference.providerType() != providerType()) {
            throw new FileStorageException("Reference provider mismatch: " + reference.providerType());
        }
    }
}
