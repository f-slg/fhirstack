# fhirstack 0.0.0.9000 (development)

- Add fhirsafe and fhircdm to the manifest as optional packages, and pin the
  current fhircore.
- Accept fhirviews versions newer than the tested one. `stack_status()` reports
  them as `newer_version`, not as `exact_version`.
- Build the installation plan from the manifest, not from row positions.
- Read installed versions correctly: `stack_status()` reported
  `invalid_metadata` for packages with the right version.
- Pin the fhirbuild and fhiretl versions that work in any country.

- Introduce an explicit development R4 baseline with version and commit pins.
- Inspect metadata without loading companions.
- Produce a reviewable, non-executing installation plan.
- Offer an opt-in synthetic offline integration example; no server writes.
