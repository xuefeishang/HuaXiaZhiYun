# RabbitMQ Platform Event Topology

This directory contains local, non-secret topology assets for the platform event outbox.

## Topology

- Exchange: `platform.event.topic`
- Dead-letter exchange: `platform.event.dlx`
- Sample queue: `platform.event.audit.sample`
- Dead-letter queue: `platform.event.dead-letter`
- Sample binding: `platform.#`
- Dead-letter binding: `#`

The application writes events to `platform_event_outbox` in the same database transaction as the business state change. A dispatcher may later publish rows to `platform.event.topic`. The dispatcher remains disabled by default in Nacos config until the relevant platform service is ready.

## Apply Locally

```powershell
powershell -ExecutionPolicy Bypass -File .\deploy\rabbitmq\apply-platform-event-topology.ps1 `
  -Username <rabbit-user> `
  -Password <rabbit-password>
```

Rollback for the current phase is to keep `huaxia.platform-event.outbox.dispatcher-enabled=false`; queues and exchanges can remain idle.
