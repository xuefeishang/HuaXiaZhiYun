# Backend Shared Libraries

Shared libraries contain technical infrastructure without business semantics.

Target libraries:

- `shared-core`
- `shared-web`
- `shared-security`
- `shared-persistence`
- `shared-event`
- `shared-file`

Rules:

- Do not put pricing, product, masterdata, workflow, permission, or dashboard business rules here.
- Shared code may be used by platform and business services.
- Shared libraries must not depend on platform services, business services, or legacy compatibility code.
