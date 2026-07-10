# XXL-JOB scheduler sample

This directory keeps the P1 scheduler baseline runnable without moving any pricing code into the new platform boundary.

## Scope

| Item | Decision |
| --- | --- |
| Bottom problem | Prove that the platform can own a scheduler center, executor registry, task logs, retry policy, pause policy, and rollback path. |
| Business validation sample | Future pricing publish and snapshot refresh jobs. P1 only verifies platform scheduler infrastructure. |
| Platform capability | XXL-JOB Admin 2.4.2 with an auto-registered platform smoke executor name. |
| Rollback | Keep `huaxia.scheduler.enabled=false`, stop the `jobs` profile, or pause individual jobs in XXL-JOB Admin. |

## Files

| File | Purpose |
| --- | --- |
| `tables_xxl_job_2.4.2.sql` | Official XXL-JOB 2.4.2 schema copied from `xuxueli/xxl-job`. |
| `init-xxl-job-schema.ps1` | Idempotently initializes the local `xxl_job` schema when `xxl_job_lock` is absent. |
| `xxl-job-admin-smoke.ps1` | Waits for Admin, verifies the login page, and logs in with the default admin account. |
| `xxl-job-executor-registry-smoke.ps1` | Ensures a smoke executor group and verifies `/api/registry` with `XXL-JOB-ACCESS-TOKEN`. |

## Runbook

Initialize the schema:

```powershell
powershell -ExecutionPolicy Bypass -File .\deploy\xxl-job\init-xxl-job-schema.ps1
```

Start the jobs profile:

```powershell
docker compose --env-file deploy/docker-compose/platform-infra.env.example -f deploy/docker-compose/platform-infra.yml --profile jobs up -d xxl-job-admin
```

Verify Admin login:

```powershell
powershell -ExecutionPolicy Bypass -File .\deploy\xxl-job\xxl-job-admin-smoke.ps1
```

Verify executor registry protocol:

```powershell
powershell -ExecutionPolicy Bypass -File .\deploy\xxl-job\xxl-job-executor-registry-smoke.ps1
```

## Policy

| Concern | P1 policy |
| --- | --- |
| Task logs | Use XXL-JOB Admin job logs and `xxl_job_log`; later platform adapters must carry platform trace id and business idempotency key into task parameters. |
| Failure retry | Default retry count is `0`; idempotent jobs may opt in up to `3` retries. Non-idempotent jobs need an explicit exception record before retry is enabled. |
| Pause | Pause jobs in Admin by stopping the job (`trigger_status=0`). Platform rollout keeps `huaxia.scheduler.enabled=false` until a business adapter passes acceptance. |
| Rollback | Stop the `jobs` profile or disable the executor adapter. Legacy pricing scheduled paths stay on the old route until a separate adapter migration is approved. |

## Source

The schema file is copied from the official XXL-JOB 2.4.2 repository:

`https://github.com/xuxueli/xxl-job/blob/2.4.2/doc/db/tables_xxl_job.sql`
