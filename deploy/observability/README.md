# Observability Smoke

This directory contains small Phase 1 checks for the observability baseline.

## Loki Trace Smoke

`loki-trace-smoke.ps1` writes two log entries with the same `trace_id`:

- `platform-gateway`
- `platform-event-outbox`

It then queries Loki for that `trace_id` and fails if fewer than two entries are returned.

Start the observability profile first:

```powershell
docker compose --env-file deploy/docker-compose/platform-infra.env.example -f deploy/docker-compose/platform-infra.yml --profile observability up -d
```

Run the smoke:

```powershell
powershell -ExecutionPolicy Bypass -File .\deploy\observability\loki-trace-smoke.ps1
```

Rollback for the current phase is to stop observability services or leave them idle. The smoke writes only diagnostic log entries.
