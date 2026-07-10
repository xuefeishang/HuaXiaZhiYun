package com.huaxiazhiyun.shared.file;

import java.io.InputStream;
import java.net.URI;
import java.time.Duration;

public interface FileStorageProvider {

    FileStorageProviderType providerType();

    FileStorageReference store(StoreFileCommand command);

    InputStream open(FileStorageReference reference);

    void delete(FileStorageReference reference);

    URI presignDownload(FileStorageReference reference, Duration ttl);
}
