# fhirstack 0.1.0 (proposed; not released)

- Stage standalone release-readiness diagnostics with optional companion package dependencies only.
- Validate actual installed package metadata and retain the explicit development baseline pins.
- Keep integration workflows outside package builds and disabled by default in package tests.

# fhirstack 0.0.0.9000 (development)

- Introduce an explicit development R4 baseline with version and commit pins.
- Inspect metadata without loading companions.
- Produce a reviewable, non-executing installation plan.
- Offer an opt-in synthetic offline integration example; no server writes.
