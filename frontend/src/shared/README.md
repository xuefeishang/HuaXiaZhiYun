# Frontend Shared

Shared frontend code contains business-agnostic utilities, base types, and API client infrastructure.

Target areas:

- `utils`
- `types`
- `api-client`

Rules:

- Do not place business enums, permission rules, page state, or module-specific API logic here.
- Shared code must not import `platform`, `modules`, or `legacy`.
