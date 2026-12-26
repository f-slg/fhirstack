# Proposed fhirstack 0.1.0 — local preflight only

**Not submitted. Not a release.** Initial proposed version 0.1.0 is staged
only on this experimental branch. The current exact development baseline
pins remain unchanged, including GitHub development commits. Those pins
are not a promise that the corresponding packages are available from CRAN.

## Local checks planned

- Linux standard public GitHub-hosted Ubuntu runner, R-devel.
- Install DBI/RSQLite and the exact tested fhirviews 0.5.1, fhirbuild,
  fhiretl, and fhircore development pins explicitly *before* checking.
- `R CMD build .` and `R CMD check --as-cran --no-manual`, local incoming
  checks only (`_R_CHECK_CRAN_INCOMING_REMOTE_=false`); no remote submission.
- Verify the built tarball excludes CI/workflows, benches, experimental
  branches/evidence, README, and these notes.
- Standalone tests and examples are offline and synthetic by default.
  Exercise the exact two-resource demo separately, outside the CRAN check,
  after explicitly installing the source tarball and companion pins.

## Dependencies and licensing

The standalone metadata APIs require only R (>= 4.1.0). DBI, RSQLite,
fhirviews, fhirbuild, fhiretl and fhircore are optional Suggests, not
Imports or Depends. No Remotes, automatic GitHub installs, network calls
at load or CRAN-default tests, nor binary assets. Exact installation
instructions are returned as text only. The local fixtures are authored
synthetic identifiers; the MIT license and required LICENSE holder/year
are present.

## Remaining release blockers

Even if a local check succeeds, fhirbuild, fhiretl and fhircore must first
become available as compatible published CRAN packages, with published
versions verified together and a refreshed stable manifest. This staged
package cannot be claimed CRAN-ready for submission until dependency
availability and interoperability are confirmed. Use the
[CRAN checklist](https://cran.r-project.org/web/packages/submission_checklist.html)
and [CRAN repository policy](https://cran.r-project.org/web/packages/policies.html).
Full manual PDF, current R release plus supported platforms, incoming
remote checks as appropriate, dependency availability, exact final
package artifacts, reviewer notes and any unresolved diagnostic findings
must be reviewed before the owner authorizes a submission. No upload,
win-builder or external release is performed here.
