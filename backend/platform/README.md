# Backend Platform Services

Platform services provide reusable capabilities for all business modules.

Target services:

- `platform-gateway`
- `platform-identity`
- `platform-authorization`
- `platform-organization`
- `platform-dictionary`
- `platform-workflow`
- `platform-notification`
- `platform-audit`
- `platform-integration`
- `platform-scheduler`
- `platform-file`
- `platform-observability`
- `platform-data-catalog`
- `platform-semantic`
- `platform-dashboard`
- `platform-form-builder`
- `platform-warehouse`

Rules:

- Platform services do not depend on business services.
- Platform services expose contracts consumed by business modules.
- Platform services must not import `com.pricemanagement.*`.

## platform-gateway

`platform-gateway` is the first minimal platform entry service. It is intentionally small:

- Spring Cloud Gateway WebFlux static route: `/compat/pricing/**` -> `${PRICING_COMPAT_URI:http://localhost:8080}`.
- Default auth mode is pass-through; set `PLATFORM_GATEWAY_AUTH_REQUIRED=true` to make gateway routes require `Authorization` or `X-API-Key`.
- Gateway route requests receive `X-Huaxia-Trace-Id`, `X-Huaxia-Gateway`, and `X-Huaxia-Auth-Mode` headers.
- Sentinel gateway sample is enabled by default for `pricing-compat-static`; set `PLATFORM_GATEWAY_SENTINEL_QPS` and `PLATFORM_GATEWAY_SENTINEL_INTERVAL_SEC` to tune the local rule.
- Sentinel fallback returns HTTP 429 with code `PLATFORM_GATEWAY_RATE_LIMITED`.
- `/gateway/status` exposes route mode, auth mode, static route IDs, Nacos dynamic route reservation, Sentinel sample rule, and rollback hint.
- Rollback keeps the old direct URL available; stop the gateway, set `PLATFORM_GATEWAY_ENABLED=false`, or set `PLATFORM_GATEWAY_SENTINEL_ENABLED=false`.

Validation:

```bash
cd backend/platform/platform-gateway
mvn test
```

Local run:

```bash
cd backend/platform/platform-gateway
mvn spring-boot:run
```
