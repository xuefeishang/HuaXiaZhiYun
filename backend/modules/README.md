# Backend Business Module Services

Business modules contain concrete domain rules and business state transitions.

Target services:

- `pricing-service`
- `product-service`
- `masterdata-service`

Rules:

- Business services may depend on shared libraries and platform public contracts.
- Business services must not directly depend on another business service's Repository, Entity, or internal Service.
- Cross-module synchronous access uses Facade DTOs; asynchronous collaboration uses platform Outbox events.
