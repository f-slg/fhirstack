# Candidate environment readiness (separate lane A/B gate)

This experiment observes the installed environments of the exact previously
successful candidate integration lanes, including the same fhirstack matrix
commit. Candidate lane A (scoped core + ETL) and lane B (model adapter +
older pinned core) remain independent and are not merged.

The gate checks exact installed repository/version/RemoteSha and required
API metadata, then records each lane's direct and recursively installed
Depends/Imports/LinkingTo closure, package version/source metadata, R version,
compiler configuration and reported compiler version, BLAS/LAPACK settings,
public runner/image/OS metadata and capability scope. The VM does not use
a container image, so there is no container digest to report. The model
archive and manifest hashes are **observed records from prior verified
public model replay**, not re-downloaded or revalidated by this gate.

An actual renv snapshot is generated from the installed lane roots with
recursive dependencies. Every direct and hard non-base/non-recommended
record must be present and match installed version; GitHub direct records
must match exact RemoteSha. Recommended/base packages remain represented
by environment metadata and R version. The renv Hash field is package
cache metadata, not an independently verified archive hash.

The isolated restore is opt-in and deliberately small: fhircore and its
recursive hard package dependencies are restored from the generated
lock into a new temporary library, validated for exact pin/version and
a synthetic R4 identity check in a fresh R process. This is not a full
lane restore. The CI requests no persisted cache or artifact upload, and
outputs bounded public JSON in logs; the emitted manifests/lockfiles can
be saved verbatim in the experimental branch after validation.

**Still required before promotion:** independently verified source and binary
digests, dependency repository snapshot/archives with immutable retention,
explicit R/system-library/toolchain and OS package manifests, a signed
software bill of materials with native/JS/embedded assets and licensing
coverage, verified runner/container image digests, build verification and
complete restore of both exact candidate lanes in independent environments.
An operational pilot also needs separately reviewed security and clinical
validation, profile/terminology checks, mixed resources and source-qualified
identities, and institutional control of secrets/data retention. No clinical
or production approval and no bit-for-bit reproducibility claim.

Run deliberately after installing the exact Lane A or B pins from the
matrix in a fresh library, plus renv:

```sh
FHIRSTACK_ENV_READINESS=true FHIRSTACK_TEST_RESTORE=true Rscript benchmarks/env-readiness.R A
FHIRSTACK_ENV_READINESS=true FHIRSTACK_TEST_RESTORE=true Rscript benchmarks/env-readiness.R B
```

No large benchmark, HAPI, external FHIR requests, real data, production
credentials or release activities are performed.
