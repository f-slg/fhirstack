# Verified bounded four-candidate offline integration — 2026-12-26

Exact tested stack QA code `da5d9a733d95c18d5ad5c1103467e1e98f0949ce`, [CI 51996304241](https://github.com/f-slg/fhirstack/actions/runs/51996304241) all steps success. Installed candidates via exact Git references and verified DESCRIPTION RemoteSha/RemoteUsername/RemoteRepo. This is a new independent integrated **development** QA combination, not the ordinary release chain or all-coverage workload.

| Package | Actual version | Exact tested SHA |
|---|---|---|
| fhirviews | 0.6.0.9000 | 8c5f4805699398f66080965fe4de7cf87510d8de |
| fhircore | 0.1.0 | af19c2e66c9910ada47d05b273dc464cea5b518f |
| fhirbuild | 0.3.0.9000 | 5d9c4b6a7c03db4170782bd53c7e37a344498c77 |
| fhiretl | 0.2.0.9001 | b07a3085ea22d09f749ba41f4b1524056eaba839 |

Actual test observed:
- Official R4 4.0.1 archive SHA256 b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091 and R5 5.0.0 SHA256 74b27cd1bfce9e80eaceac431edf230b0945a443564fbf5512f82e5fa50a80d4 independently checked, selected model manifest fingerprints 610c62e18e2a4b1fc332da171113c4a1556c9a64e3320711bc09bfb1e91a8245 and f5f9b92e2c9556f82891795bf0d18b870019a4e296ea8b3d456efd440f95b2e1 verified via exact shared core candidate.
- Structural positive plus unknown-field refusal; strict reader positive and duplicate-key refusal.
- Four synthetic local CSV/Parquet R4 preview resources, exact wire checks (including identifier above binary64 precision and decimal lexemes) and unchanged replay/source-byte fingerprint.
- Two synthetic Patient rows persisted to SQLite, identical reread unchanged. Invalid subsequent NDJSON snapshot refused and **already committed rows and checkpoint remained exactly unchanged**.
- Bounded literal Patient/Observation R4/R5 semantic round-trip wire equality and scope-rebase refusal; not broad semantic equivalence.
- Explicit native ADT opt-in: locked executable built from exact build source, checked digest, two accepted, one refused, deterministic replay. No Rust or model retrieval during default tests/CRAN.
- Execution under distinct unprivileged no-egress network namespace; no clinical validation or remote writes. No 776 full structural, HAPI, 100k, all-driver or other heavy repeated tests.

This validates these exact candidate APIs coexist in this limited synthetic case. It does not imply publication, final all-feature integration, clinical validity, institution readiness, or complete supply-chain attestation. The exact earlier staged release gate is unchanged. Final published dependency versions, release freeze and naming/rights and maintainer approvals remain pending. No release/merge/submission was performed.

## Original prepared design (historical)

# Prepared bounded cross-package integration gate — not executed

Separate development QA, based on the existing coexistence harness (b8990f3d9b9031c95da137f721567591aaf9bc17). [Prior evidence](https://github.com/f-slg/fhirstack/blob/cba5d4c84646d0dec26a7f94f13000f5cc66d4e7/FAMILY-RELEASE-EVIDENCE.md). This harness has **not** been run and no candidate pins are asserted here. It requires maintainer-supplied exact four source SHAs, recorded Git installation metadata, exact model fingerprints, and the specific APIs shown in the script. Missing/mismatched API or pin fails closed; do not substitute an older engine, silently relax a gate, or claim all capabilities are present before actual integration.

Workflow draft `.github/workflows/cross-candidate-integration.yaml` has manual-dispatch only, no push trigger. GitHub may require this workflow to exist on default branch for dispatch; do not merge simply to enable it. After maintainer approves exact tested pins, if dispatch is unavailable, activate a single named QA-branch push run with explicit literal pins (not main). No model archive downloads or Rust during package load, default tests, or CRAN checks; public model inputs staged only in explicit QA setup and archive hashes checked. Native ADT compile disabled by default; only explicit `enable_adt` true runs locked existing Rust build from exact candidate source, trusted runner digest, then the bounded one-process tests offline. No paid services, caches or uploads.

Small synthetic scenario: strict reader positive/negative; core model pin checks R4/R5; shallow exact structural inspect/unknown field refusal; CSV/Parquet (2 + 2 rows) local file preview with source and wire identity checks/replay; Patient subset projects through fhirviews strict reading and ETL into SQLite, commits/replays, rejects malformed later snapshot with existing rows/checkpoint unchanged; literal Patient/Observation R4/R5 bounded wire roundtrip and scope refusal; optional ADT 2 accepted, 1 refused, deterministic replay. No production data, no real FHIR services, egress blocked for execution, no clinical validation or universal FHIR conversion. Earlier heavy coverage/benchmarks not repeated. Distinct from the staged release source/version lane.

Current status: **prepared only**, pending exact integrated candidate SHAs and confirmation. Not CRAN submission; do not change default package APIs from this QA harness.
