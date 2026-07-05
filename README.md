# Enterprise Application Platform

An enterprise-grade application platform that evolves from a real business system (`price-management-system`) used as its first business sample. The goal is not to rewrite an empty platform, nor to migrate the legacy system as-is, but to continuously validate that core business features keep working while the platform foundation is being built.

## Core Approach

A **dual-track** strategy:

> Platform capabilities must be validated against real, accepted features of `price-management-system`; every legacy migration must in turn validate the platform boundaries.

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
| Authorized data & analytics | Target: data-catalog + semantic-layer + dashboard + form-builder + warehouse; first validated with pricing data, analytics served initially via report tables / views / snapshots |
| Authentication | JWT access/refresh tokens + external API-key HMAC |
| Platform events | Target: a transactional `platform_event_outbox` with async consumption and idempotent retries |
| Deployment | Docker + Nginx |

## Target Architecture

| Layer | Unit | Role |
| --- | --- | --- |
| backend | `platform` | Platform capability layer — identity, permissions, menus, audit, notifications, approval center, platform events. Depends on no business module. |
| backend / platform | `data-catalog` | Definitions of authorizable, auditable data resources — the data entry point for personal pages, cockpits, dashboards, and scenario forms. |
| backend / platform | `semantic-layer` | Abstracts tables, views, and snapshots into metrics, dimensions, and data scopes so the frontend never queries business tables directly. |
| backend / platform | `dashboard` | Scenario cockpits, custom dashboards, and metric components — always accessed through the catalog, semantic layer, and data-scope resolver. |
| backend / platform | `form-builder` | Scenario forms, field rules, validation, and permission control. |
| backend / platform | `warehouse` | Report tables, views, and snapshots for metric reuse and business analytics. |
| backend | `modules` | Business capability layer. Modules may depend on `platform` and `shared`, but never directly on another module's Repository or Entity. |
| backend / modules | `pricing` | First business sample — validates permissions, approvals, notifications, catalog, semantic layer, dashboards, and forms against real legacy features. |
| backend / modules | `product` | Product business capabilities. |
| backend / modules | `masterdata` | Master data — customers, organizations, materials, base records. |
| backend | `shared` | Business-agnostic infrastructure — utilities, base types, common exceptions, technical adapters. |
| frontend | `platform` | Frontend platform shell — layout, navigation, permission directives, dictionary display, shared state, component conventions, API client, design tokens. |
| frontend | `modules` | Business page layer — pricing, product, masterdata pages built on platform capabilities. |

The first phase is a modular monolith. Cross-module synchronous queries go through a Facade; cross-module asynchronous collaboration goes through the platform event Outbox. No rollback switches or compatibility windows — legacy core paths are not replaced blindly.

## Getting Started

Create the database:

```sql
CREATE DATABASE IF NOT EXISTS huaxia_zhiyun DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

Backend:

```bash
cd backend
mvnw spring-boot:run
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
