# fhirstack 0.1.0 (proposed, unreleased)

- Pin fhircore 0.1.0, fhirbuild 0.2.0 and fhiretl 0.2.0, and the current
  commits of fhirsafe and fhircdm.
- Pin the fhirsafe commit that removes or marks what it cannot check.
  `stack_verify_local()` no longer supposes the order of its lines, which is
  now random.
- `stack_verify_local()` accepts the extra columns that fhirbuild 0.2.0 adds to
  its reference table. It still checks the same four.

# fhirstack 0.0.0.9000 (development)

- Pin the fhirsafe commit with the fixes of the privacy audit of 31 December
  2026. The commit pinned before had five serious leaks.
- Pin the five reviewed GitHub companions for the development example.
  Keep fhirviews 0.5.1 as the oldest tested version. Document the separate
  development revision and the optional 143-table offline regression.
- New `stack_verify_local()` exercises all seven installed packages on three
  linked synthetic resources. It checks OMOP preview keys, pseudonyms and
  references, SQLite replay, rollback after a failed checkpoint write, and
  rejection of malformed input. It reports installed metadata separately.
- `stack_check()` reports `baseline_exact` and `full_stack_exact` in addition
  to readiness. Out-of-range version components give `invalid_metadata`.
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
