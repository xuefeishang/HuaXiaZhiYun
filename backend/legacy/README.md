# Backend Legacy Compatibility

Legacy compatibility keeps old paths running during the platform transition.

Current compatibility target:

- `price-management-compat`

Rules:

- `com.pricemanagement` belongs here during the compatibility window.
- Do not add new platform capabilities or new business modules here.
- Touching a legacy feature should produce a plan to move the touched slice into platform, modules, or shared.
