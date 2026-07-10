# shared-file

`shared-file` is the platform-neutral file storage abstraction for HuaXia ZhiYun.

It keeps business modules away from vendor SDKs. Business code should persist only `FileStorageReference` data plus its own permission and audit records.

## Contracts

- `FileStorageProvider`: store, open, delete, and create download links.
- `StoreFileCommand`: tenant, business scope, original filename, content type, content, visibility, metadata, and creator.
- `FileStorageReference`: provider, bucket, object key, tenant, scope, filename, content type, length, checksum, visibility, metadata, creator, and creation time.
- `ObjectKeyPolicy`: tenant-scoped object key generation that strips path traversal.

## Providers

- `MinioFileStorageProvider`: current Phase 1 provider sample.
- `InMemoryFileStorageProvider`: test-only and local contract smoke provider.

Rollback for Phase 1 is to keep application file-storage wiring disabled and leave MinIO idle. Stored references remain provider-neutral.
