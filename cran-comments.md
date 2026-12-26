# Staged ordinary-release compatibility preflight (follow-up)

Verified exact [CI 51990170863](https://github.com/f-slg/fhirstack/actions/runs/51990170863), source `f3a2cb3afd8204b61999b916b98fcfbd6674ae20`, R-devel 2026-12-25 r91158, Ubuntu 26.04.1 x86_64. R CMD build and local `--as-cran --no-manual` with remote incoming checks disabled: **0 errors, 0 warnings, 0 notes**. Installed proposed ordinary source tarballs in dependency order, checked all four companion versions and actual exported API gate, then explicit synthetic R4 local SQLite demo in no-egress network namespace.

| Package | Exact source and version | Observed archive SHA-256 from this run |
|---|---|---|
| fhirviews | Published CRAN 0.5.1 (explicit version install) | Not recorded |
| fhircore | a93e04227ff6086804ff158f37e9ba713858b098, 0.1.0 | 9040ce9b3f400a8ce811d8181d308f12debc5782f01f1b8db471b149ec0417f9 |
| fhirbuild | 93669206fe3fd81553fe9380875f462c0dca56ce, 0.2.0 | aedfdbce83a2143a8955b16fe6f6e0b396d0202f983cb897963a3edb0c90fd06 |
| fhiretl | 1774c8abcad3852a88ecb7f8a9a4c909715db5fe, 0.2.0 | 421860c31184d361a6a43f8a2b742bcfd2f14e58788a08d45f3ba3abbea25e47 |
| fhirstack | f3a2cb3afd8204b61999b916b98fcfbd6674ae20, 0.1.0 | ccef53861b6b099051698bac209b6aac1a25b7e21a6d3738966e1f02e9ffaca6 |

The three directly built companion tarballs were installed with no RemoteSha. Archive hashes are observed for this run only; not bit-for-bit attestation or publication, and artifacts were not uploaded. Source checkout SHAs checked before build. New opt-in `stack_release_manifest/check/demo` retain separate previously pinned dev APIs and require exact ordinary version/selected API compatibility, not Git SHA metadata. Default demo remains a dry run; no automatic installs/network.

R4 source archive exact SHA-256 b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091, selected local model manifest sha256:610c62e18e2a4b1fc332da171113c4a1556c9a64e3320711bc09bfb1e91a8245. Model provider ordinary release, 146 concrete/143 row/3 special/2 abstract. Actual constructed Patient IDs release-demo-p1 and release-demo-p2 both persisted in in-memory SQLite, first committed, second unchanged, no remote writes; not clinical validation. Earlier run [51989467430](https://github.com/f-slg/fhirstack/actions/runs/51989467430) passed CRAN check but explicit gate failed because it asked for English aliases not exported in published 0.5.1. Corrected gate to actual `fhir_desde_tabla` and `vista_ejecutar_lotes`; no substitutions or change to source pins.

Still pending: compatible companion publication; final source freeze and naming/rights, cross-platform/manual/remote incoming checks, published-version restore/integration and maintainer authorization. No submission or release, no merge. Corrective fhirviews 0.6.0 is separate from this verified published-baseline chain. Newer experimental graphs/validators/DB integrations are not implicitly in these pinned source archives.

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
