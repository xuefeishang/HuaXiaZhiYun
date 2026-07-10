# Frontend Apps

Apps are PC frontend application entry points. They assemble routes, layouts, menus, permissions, and public module entries.

Target apps:

- `pc-admin`
- `pc-workbench`
- `pricing-compat`

Rules:

- Apps consume public entries from `platform`, `modules`, and `shared`.
- Apps must not import module internals, private stores, private API files, or platform internals.
- Apps should not contain reusable platform components or business rules.
