# Corrective 0.6.0 proposed ordinary release compatibility (prepare only; no submission)

The first five-source staging archive [52004707913](https://github.com/f-slg/fhircore/actions/runs/52004707913) installed all packages and passed direct R4 smoke but was **not** ready for strict stack release mode: old stack explicitly expected fhirviews0.5.1. Do not use that pre-freeze candidate as final. The separate ETL structural release gate also initially required 0.5.1; it was addressed independently and tested with both ordinary versions.

Updated fhirstack runtime source `ff680e2f21cb4a786686018bcb8afc6644953da2` remains version 0.1.0. Explicit selector `stack_release_manifest(fhirviews_version="0.6.0")`, `stack_release_check(...,fhirviews_version="0.6.0")` and `stack_release_demo(...,fhirviews_version="0.6.0")` permit only the exact reviewed corrective version. Default remains previous published baseline 0.5.1; no auto-selection or broad acceptance, dev/unreviewed versions refused. This gate scopes R4 graph→SQLite demo; separate ETL structural preview retains explicit exact version/model gates. Not installed binary cryptographic attestation, published status, clinical validation or certification.

[CI 52005301314](https://github.com/f-slg/fhirstack/actions/runs/52005301314) at exact stack updated runtime `ff680e2f21cb4a786686018bcb8afc6644953da2`: R-devel local `--as-cran --no-manual`, remote incoming disabled, 0 errors/0 warnings/0 notes. All ordinary installed source versions matched API checks, no RemoteSha, 2 synthetic Patient rows and unchanged replay, exact pinned R4 model. In that run ETL still older 28c54; check does not prove final source archive bytes or all optional ETL routes. Observed stack tarball checksum b7fa4d2dc774a67508f76b12b116ef206420c3c2fad30d9db4decf880a14ef71, 9098 bytes (test build, not final artifact).

ETL explicit corrective selector patch `c64693403fb1b0ef24b8477452f0848738b9a37e` separately passed old published 0.5.1 and ordinary 0.6.0 structural + R4 lanes [52005368896](https://github.com/f-slg/fhiretl/actions/runs/52005368896).

## Final bounded ordinary source coexistence

[CI 52006110891](https://github.com/f-slg/fhirstack/actions/runs/52006110891), tested harness `0ea03953e86dd107ab1a08c32c9c30184395dae9` (workflow + benchmark only, unchanged runtime ff680 above), R 4.6.2. Exact checkout source SHAs:

| Package | Version | Exact proposed final runtime source | Observed test archive SHA-256 (not final freeze) |
|---|---|---|---|
| fhirviews | 0.6.0 | 364106e780db7719f5d8e84be09b21ceddd60be9 | 00baef0677afaf55945afd10470e461d2ac5a7d30eee305a6827113e663b55f7 |
| fhircore | 0.1.0 | af19c2e66c9910ada47d05b273dc464cea5b518f | 0da3d62cf353cecd2c8ba6e2965bf803da811ab21d50aad9fc292b26f23e6972 |
| fhirbuild | 0.2.0 | 5daf912fe55df48e7f20b7c8cda103540d83495c | 4e4e7cc61283c2a32d167f3ebaa48f9e4b5f889fc746fbc4f687683135113ad3 |
| fhiretl | 0.2.0 | c64693403fb1b0ef24b8477452f0848738b9a37e | 676ea7f1634a59255f7140867fbdf3bc27f50681629c20563b4226cf114cd06b |
| fhirstack | 0.1.0 | ff680e2f21cb4a786686018bcb8afc6644953da2 | 98aae04bb61026291daf0af95ad596de689dfbfdff4b742fe28ff27f3cd94760 |

All exact source packages installed ordinary with no RemoteSha/GithubSHA1, explicit corrective R4 gate actual version/API matches, two fictional Patients persisted and unchanged replay. R5 separate structural preview explicitly selected 0.6.0, verified exact local R5 model manifest pin, two Patients with selected active values and unchanged replay, expected old-version mismatch refusal (no source query). Both R4 and R5 official archive bytes verified; runtime no egress. No repeated --as-cran check in this final smoke; earlier ff680 runtime preflight above retained separately. No real records, no clinical or regulatory claims, no release/merge/tag or CRAN upload. Final coordinated archive bytes/checks pending independent freeze run; these local smoke archive hashes are observed for this run only and not claims of bit reproducibility or final public artifact.

---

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
