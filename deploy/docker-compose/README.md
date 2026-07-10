# Platform Infrastructure Compose

This directory contains the Phase 1 infrastructure baseline for HuaXia ZhiYun.

## First Principles

| Question | Phase 1 answer |
| --- | --- |
| Bottom problem | Prove the platform has a runnable, observable, configurable, rollbackable foundation before business reconstruction. |
| Business validation sample | Keep legacy pricing login, query, publish, notification, and external API paths alive while infrastructure is introduced. |
| Platform capability | MySQL, Redis, Nacos, Sentinel, RabbitMQ, MinIO, XXL-JOB, Loki/Grafana, SkyWalking, and Spring Boot Admin baseline. |
| Acceptance and rollback | `docker compose config` must pass first; services start by profile; old direct backend/frontend compose remains available as rollback. |

## Files

| File | Purpose |
| --- | --- |
| `platform-infra.yml` | Platform infrastructure compose file. |
| `platform-infra.env.example` | Secret-safe environment example. |
| `mysql-init/01-platform-databases.sql` | Initial platform database names for empty MySQL volumes. |

## Profiles

Default services:

- MySQL
- Redis
- Nacos
- Sentinel Dashboard
- RabbitMQ
- MinIO

Default host ports intentionally avoid the legacy local defaults for MySQL and Redis:

| Service | Container port | Default host port |
| --- | --- | --- |
| MySQL | 3306 | 13306 |
| Redis | 6379 | 16379 |
| Nacos HTTP | 8848 | 18848 |
| Sentinel Dashboard | 8858 | 18858 |
| MinIO API / console | 9000 / 9001 | 19000 / 19001 |

MySQL data files are bind-mounted to `F:/mysql/data` by default through `MYSQL_DATA_DIR`.
This directory is the persistent database state for the Docker MySQL container.

Optional profiles:

- `jobs`: XXL-JOB Admin. Initialize the local schema first with `deploy/xxl-job/init-xxl-job-schema.ps1`, then verify login and executor registry with the smoke scripts.
- `observability`: Loki, Grafana, SkyWalking OAP/UI, Spring Boot Admin.

## Commands

Validate compose syntax:

```bash
docker compose --env-file deploy/docker-compose/platform-infra.env.example -f deploy/docker-compose/platform-infra.yml config
```

Start the default infrastructure baseline:

```bash
docker compose --env-file deploy/docker-compose/platform-infra.env.example -f deploy/docker-compose/platform-infra.yml up -d
```

Start optional observability:

```bash
docker compose --env-file deploy/docker-compose/platform-infra.env.example -f deploy/docker-compose/platform-infra.yml --profile observability up -d
```

Run the Loki trace smoke after Loki is healthy:

```bash
powershell -ExecutionPolicy Bypass -File .\deploy\observability\loki-trace-smoke.ps1
```

Initialize and verify optional scheduling:

```bash
powershell -ExecutionPolicy Bypass -File .\deploy\xxl-job\init-xxl-job-schema.ps1
docker compose --env-file deploy/docker-compose/platform-infra.env.example -f deploy/docker-compose/platform-infra.yml --profile jobs up -d xxl-job-admin
powershell -ExecutionPolicy Bypass -File .\deploy\xxl-job\xxl-job-admin-smoke.ps1
powershell -ExecutionPolicy Bypass -File .\deploy\xxl-job\xxl-job-executor-registry-smoke.ps1
```

Stop without deleting data:

```bash
docker compose --env-file deploy/docker-compose/platform-infra.env.example -f deploy/docker-compose/platform-infra.yml down
```

Rollback path:

- Stop this compose file.
- Keep the existing root `docker-compose.yml` or local `mvn spring-boot:run` path.
- Keep legacy pricing endpoints on the old direct route until Gateway and routing rollback are separately verified.
