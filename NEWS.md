# fhirstack 0.0.0.9000 (development)

- Read installed versions correctly: `stack_status()` reported
  `invalid_metadata` for packages with the right version.
- Pin the fhirbuild and fhiretl versions that work in any country.

- Introduce an explicit development R4 baseline with version and commit pins.
- Inspect metadata without loading companions.
- Produce a reviewable, non-executing installation plan.
- Offer an opt-in synthetic offline integration example; no server writes.
