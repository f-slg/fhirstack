# Verified R4 resource coverage agreement

[Exact CI run 51983323412 — SUCCESS](https://github.com/f-slg/fhirstack/actions/runs/51983323412),
job 160724608700, exact tested head `b98d3ddfc7ceb9dc44d81d747e1568b9e6a0dd90`,
December 26 2026. The JSON is the exact emitted public evidence from the
job (final newline added); the CSV is a direct machine-readable projection
of its 148 resource records.

- Unified fhirstack `837dfc3b18241357a564b2faa5ee6713e6b00464` and four
  exact companion versions/SHAs verified in the live process.
- 148 base model entries: 146 concrete (143 row types plus 3 special
  payloads Binary/Bundle/Parameters), 2 abstract (Resource/DomainResource).
- Exact shared core/fhirbuild catalogue and fhirviews/fhirbuild declaration
  type/level sets, and fhiretl common-element registry agree.
- 19 verified declaration levels + 124 general, not 143 clinically
  validated types.
- Independently observed fhirviews QA matrix from a different tested
  source commit: 139 normalized reconstructions across 135 ordinary types,
  8 synthetic gaps, special API evidence and abstract row rejection.
  Its exact source and CI links are in the JSON; not runtime evidence
  for the unified binary.
- Negative membership/level checks fail closed as expected.
- fhiretl registry evidence concerns common id/meta.versionId projection,
  local SQLite commit/checkpoint/replay; special/abstract treatment is
  explicitly outside that row registry, not a new claim about ETL acceptance.

No new clinical profile validation, per-type rich construction tests,
real data, server writes or large benchmark. No main merge or release.
