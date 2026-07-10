# Frontend Legacy Compatibility

Legacy compatibility keeps old flat frontend code running during migration.

Current compatibility sources:

- `frontend/src/views`
- `frontend/src/api`
- `frontend/src/components`
- `frontend/src/router`
- `frontend/src/store`
- `frontend/src/constants`
- `frontend/src/composables`

Rules:

- Do not add new platform pages or new business module pages to the flat legacy area.
- When a feature is touched, move only that slice into `apps`, `platform`, `modules`, or `shared` with routing and import updates.
