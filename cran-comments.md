# Proposed fhirstack 0.1.0 — local preflight only

**Not submitted. Not a release.** Initial proposed version 0.1.0 is staged
only on this experimental branch. The current exact development baseline
pins remain unchanged, including GitHub development commits. Those pins
are not a promise that the corresponding packages are available from CRAN.

## Local checks executed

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

## Observed check evidence

Final exact tested source/workflow commit
`5013268ae3bfcd1ac1ea2e885ef06b862ee6e1ee`:
[CI 51984245528 — SUCCESS](https://github.com/f-slg/fhirstack/actions/runs/51984245528),
job 160727538784, December 26, 2026. R Under development (unstable)
2026-12-24 r91153, x86_64-pc-linux-gnu, standard Ubuntu runner.

- `R CMD build` succeeded, source archive size <1 MiB and excluded
  development benchmark/workflow/README/CRAN notes as intended.
- `R CMD check --as-cran --no-manual` with local incoming checks:
  **0 ERRORS / 0 WARNINGS / 0 NOTES (Status: OK)**. Examples, tests,
  dependency/code/Rd checks and top-level documents passed.
- All exact companion pins were explicitly installed before checking.
  The separate post-check explicit synthetic example returned two
  Patient rows, committed then unchanged replay, and no remote writes.

Earlier run 51982323478 stopped before package build because system
libcurl development headers were absent. After staging system headers,
run 51983555697 built/check succeeded with one NOTE for missing Pandoc.
The final run above added Pandoc and resolved that NOTE. This is a local
preflight, not CRAN acceptance: no manual PDF, remote incoming checks,
publication, winbuilder or submission was performed.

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
