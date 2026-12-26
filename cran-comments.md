# Latest corrected source coexistence regression (2026-12-26)

Both independent lanes passed in [CI 51992869227](https://github.com/f-slg/fhirstack/actions/runs/51992869227), exact stack harness code `b8990f3d9b9031c95da137f721567591aaf9bc17` from proposed stack 0.1.0 release source f3a2cb3afd8204b61999b916b98fcfbd6674ae20, R 4.6.2 Ubuntu hosted runner. Companion exact source checkouts verified before producing ordinary source tarballs: fhircore 0.1.0 a93e04227ff6086804ff158f37e9ba713858b098; fhirbuild 0.2.0 5daf912fe55df48e7f20b7c8cda103540d83495c; fhiretl 0.2.0 28c54a7c30345c650e18927e180d521fd59e1a1d. No RemoteSha on ordinary source installs. No artifact uploads and no egress during synthetic integration.

| Lane | Exact engine and observed verification |
|---|---|
| A ordinary | Published fhirviews 0.5.1, release API gate, local `R CMD check --as-cran --no-manual` remote incoming disabled, Status OK (0/0/0). Seven legacy mapping declarations, not 143 on this old published engine. Official pinned R4 archive sha256 b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091, exact local model gate. Two fictional Patients release-demo-p1/p2 committed, then unchanged. |
| B candidate | Exact fhirviews 0.6.0.9000 at 672ada20e29a878cd34ea05a5efcc4d6674c1f09 (verified Git checkout and source installed), 143 mapping declarations (19 verified /124 general), two fictional Patients coexist-p1/p2 committed, then unchanged. Separate lane, not published combination, no CRAN check claim for this lane. |

Both check exact set membership against core catalogue 146 concrete (143 row, 3 special) plus 2 abstract and ETL registry 143, and generic mapping rejection for three special payloads. Both reject malformed duplicate JSON property following an otherwise valid synthetic row; no table writes or checkpoint. No universal resource construction/clinical validation or full 147 fixture, HAPI, 100k, or modern-version tests repeated.

Observed per-run source archive SHA-256 (not stable/reproducible tarball attestations):

| Package | Ordinary lane | Candidate lane |
|---|---|---|
| fhircore | 417566d2b5cebc9a6e16d06ab59816650f2faaaf962f0df788c279c2c79f68fd | dfa00675f6986d1a361d37b78cbcbfce3ea28912f81f77227272fa6afc5f1119 |
| fhirbuild | 0cff39be92d8876eee76efebc0dd75c02dafdde71c5bd7aca05bd997cb3e7585 | 3cb295c15e287ea859607edf7a93a15ba3602fcb3617a95527bbca0f8d2c58e3 |
| fhiretl | 09bc6de2a7c44b28611681b0c32d88a04d4bfd2f04754b5c994ca96f98299a4a | 905e203813308562f64994ca703f192ccd6bfafdfe652f06511167ab007d8571 |
| fhirstack | 2ceb245e39f5e04406b4d8286064d1cf64785159e39a7fa4c4d5d2cf2c81f357 | source checkout install |

This newest coexistence run strengthens but does not replace the earlier all-ordinary pinned R-devel check [51990170863](https://github.com/f-slg/fhirstack/actions/runs/51990170863) (older fhirbuild and ETL SHAs). No clinical approval, release publication or submission. Final naming/trademark/rights, published dependencies, exact final tarballs, cross-platform, R-devel, manual/PDF, remote incoming and owner authorization remain necessary.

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
