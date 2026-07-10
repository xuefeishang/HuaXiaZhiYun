# MinIO File Storage Smoke

This directory contains Phase 1 checks for the file storage baseline.

`minio-storage-smoke.ps1` talks to the MinIO S3 API directly with AWS Signature V4:

- creates or reuses a smoke bucket
- uploads one diagnostic object
- verifies the object can be read
- deletes the diagnostic object

The script does not print secrets. Rollback for Phase 1 is to keep `huaxia.file-storage.enabled=false` and leave MinIO idle.

Run with explicit local development credentials:

```powershell
powershell -ExecutionPolicy Bypass -File .\deploy\minio\minio-storage-smoke.ps1 -AccessKey <access-key> -SecretKey <secret-key>
```
