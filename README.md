# Enterprise Application Platform

An enterprise-grade application platform. The current priority is to build the platform foundation and platform rules first. The legacy `price-management-system` remains as a compatibility source and later real-business validation sample, but it is not migrated as-is and does not define the target architecture.

## Core Approach

A **platform-first** strategy:

> Platform capabilities are built first, then validated against real business flows. Legacy pricing capabilities are kept compatible and later reconstructed according to platform rules instead of being moved wholesale.

First-principles questions driving the design:

- **Identity & boundaries** — who can see what and operate on what.
- **Business extensibility** — new modules never re-invent users, permissions, menus, approvals, notifications, or audit.
- **Configurable rules** — dictionaries, approvals, notifications, styling, and field rules can evolve.
- **Consistent experience** — PC, multi-end, and back-office entries stay consistent.
- **Data as an asset** — authorized business data can flow into personal pages, scenario cockpits, custom dashboards, scenario forms, and the analytics layer.

## Tech Stack

| Layer | Technology |
| --- | --- |
| Backend | Spring Boot 4 + Java 25 + Spring Security + JPA + Flyway |
| PC frontend | Vue 3 + TypeScript + Vant + UnoCSS + Pinia + ECharts (Vuetify introduced in the platform phase) |
| Multi-end frontend | uni-app Vue 3 + TypeScript + Pinia — H5 / App / WeChat Mini Program |
| Workflow / approvals | Currently inherits the legacy `approval_*` tables and `ApprovalService`; target is an approval center + Flowable execution core + per-module adapters |
| Database | MySQL 8 + Redis 7 (degrades to in-memory cache) |
| Authorized data & analytics | Target: data-catalog + semantic-layer + dashboard + form-builder + warehouse; validated with controlled business datasets, analytics served initially via report tables / views / snapshots |
| Authentication | JWT access/refresh tokens + external API-key HMAC |
| Platform events | Target: a transactional `platform_event_outbox` with async consumption and idempotent retries |
| Deployment | Docker + Nginx |

## Target Architecture

| Layer | Unit | Role |
| --- | --- | --- |
| backend | `shared/*` | Business-agnostic shared libraries: core, web, security, persistence, event. |
| backend | `platform/*` | Platform capability services: gateway, identity, authorization, dictionary, workflow, notification, audit, scheduler, file, observability, data catalog, semantic layer, dashboard, form builder, warehouse. Platform services do not depend on business services. |
| backend | `modules/*-service` | Business services. Services may depend on platform public contracts and shared libraries, but never directly on another business service's Repository, Entity, or internal Service. |
| backend / modules | `pricing-service` | Pricing business module. It is reconstructed later according to platform rules and can validate permissions, approvals, notifications, catalog, semantic layer, dashboards, and forms against real legacy features. |
| backend / modules | `product-service` | Product business capabilities. |
| backend / modules | `masterdata-service` | Master data — customers, organizations, materials, base records. |
| backend | `legacy/price-management-compat` | Compatibility service for the old `com.pricemanagement` code. It keeps legacy paths running while later thin slices are reconstructed into platform and business services. |
| backend | `deploy/*` | docker-compose, Kubernetes, and Jenkins deployment assets. |
| frontend | `apps/*` | PC frontend application entries such as `pc-admin`, `pc-workbench`, and `pricing-compat`; apps assemble routes, layouts, menus, and module public entries. |
| frontend | `platform/*` | Frontend platform capabilities: shell, navigation, permission directives, dictionary display, shared state, component conventions, API client, and design tokens. |
| frontend | `modules/*` | Business frontend modules such as pricing, product, and masterdata. Modules expose public entries and are assembled by apps. |
| frontend | `legacy/*` | Compatibility area for old flat `views/api/components`; touched features move into apps, platform, modules, or shared. |

The platform is supported by a microservice foundation from the start: service discovery, centralized configuration, gateway routing, rate limiting, messaging, observability, scheduling, file storage, and CI/CD are part of the target baseline. Business boundaries are governed by platform services, business services, shared libraries, legacy compatibility services, Facade, Adapter, Provider, and Outbox contracts. Without rollback switches or compatibility windows, legacy core paths are not replaced blindly.

## Getting Started

Create the database:

```sql
CREATE DATABASE IF NOT EXISTS huaxia_zhiyun DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

Backend:

```bash
cd backend
mvn spring-boot:run
```

PC frontend:

```bash
cd frontend
npm install
npm run dev
```

Multi-end frontend:

```bash
cd frontend-uniapp
npm install
npm run dev:h5
```

Default endpoints:

- PC frontend: http://localhost:5173
- Backend: http://localhost:8080
- uni-app H5: http://localhost:5174

## Configuration

Application configuration is injected through environment variables (see `application.yml`). Provide `DB_PASSWORD`, `REDIS_PASSWORD`, `JWT_SECRET`, `DEFAULT_USER_PASSWORD`, and `API_KEY_ENCRYPTION_KEY` at deploy time — no real credentials are committed to this repository.

## License

Proprietary. All rights reserved.
