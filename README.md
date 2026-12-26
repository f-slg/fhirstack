# fhirstack

**A reproducible integration and evidence layer for an R-first HL7 FHIR ecosystem.**

[Resumen en español](README.es.md) · [Roadmap](ROADMAP.md) ·
[Institutional readiness checklist](INSTITUTIONAL-READINESS.md) ·
[Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [MIT license](LICENSE.md)

> **Development preview — not a CRAN release or a production clinical platform.**
> This repository provides compatibility manifests, local package diagnostics,
> explicit installation plans and synthetic integration gates. It does not
> install companions automatically, act as a FHIR server, establish clinical
> validity, or claim institutional/government certification.

## Start here: what is available?

- The original default branch contains the initial standalone package
  (0.0.0.9000), with its original [four-platform check](https://github.com/f-slg/fhirstack/actions/runs/51967340262).
- The [draft institutional integration PR #1](https://github.com/f-slg/fhirstack/pull/1)
  fixes installed metadata scalar handling and adds the reproducible scale
  gates. Use the exact tested commit below when reproducing the benchmark;
  these fixes and gates have **not** been merged into main.
- Independent candidate lanes, an isolated 100k run and environment lockfile
  evidence live on experimental branches. Green tests at one set of pins
  do not validate every other feature branch or establish a unified release.

## 1. Architecture and boundaries

The five projects divide integration work into explicit, testable contracts.

| Package | Responsibility | Development baseline / boundary |
|---|---|---|
| [fhircore](https://github.com/f-slg/fhircore) | Version, resource identity and model metadata contracts | Stable pin is checked as metadata; advanced catalogue/scoped identity are separate candidate tests |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Construct FHIR resources from tabular data, validate logical graph identities/references, serialize offline | Initial R4 constructor in scale baseline; expanded resource/schema APIs are candidate-only |
| [fhirviews](https://github.com/f-slg/fhirviews) | R FHIR client and SQL on FHIR analytical projection | CRAN 0.5.1 in scale baseline; PR49 expanded declarations are tested separately |
| [fhiretl](https://github.com/f-slg/fhiretl) | Bounded ETL and transactional analytical snapshots | Local NDJSON to SQLite in scale baseline; other connectors and destination gates remain separately qualified |
| **fhirstack** | Exact version contract, diagnostics, reproducibility and end-to-end evidence | This development integration layer; no mandatory GitHub dependencies at package load |

```mermaid
flowchart LR
    S["Synthetic source tables / approved extracts"] --> B["fhirbuild<br/>R4 construction + graph"]
    B --> N["FHIR NDJSON / offline collection"]
    N --> E["fhiretl<br/>ETL + snapshots"]
    V["fhirviews<br/>FHIRPath + SQL on FHIR"] --> B
    V --> E
    E --> T["Typed local analytical tables"]
    C["fhircore<br/>version + model + identity"] -. "candidate contract" .-> B
    C -. "metadata and scoped identity" .-> E
    G["fhirstack<br/>pins, compatibility, test evidence"] -.-> C
    G -.-> B
    G -.-> V
    G -.-> E
    N -. "external, isolated future gate" .-> H["HAPI FHIR<br/>server + independent validator"]
    N -. "optional independent analytics" .-> L["Helios FHIR Server / Integration Engine"]
```

Solid arrows are the local construction/projection workflow; dotted arrows
represent coordination, candidate-only contracts or optional external gates.
No Helios or HAPI server is required to run the baseline.

[Helios FHIR Server](https://github.com/HeliosSoftware/hfs) is an independent
Rust FHIR server with analytics-oriented components; the
[Helios Integration Engine](https://github.com/HeliosSoftware/hie) offers a
separate data-ingestion workflow. [HAPI FHIR](https://hapifhir.io/hapi-fhir/docs/server_jpa/)
provides FHIR server components and an
[instance validator](https://hapifhir.io/hapi-fhir/docs/validation/instance_validator.html)
for profile/terminology checks when appropriately configured. They can
complement an R analytics pipeline as server, validation or independent
comparison layers, but fhirstack is neither their replacement nor a claimed
certified connector. No comparative performance claim is made.

## 2. Reproduce the tested development baseline

**Tested fhirstack commit:** `457c032c2cf376617d1541661a28fa9b4ff2e3b2`
([source](https://github.com/f-slg/fhirstack/tree/457c032c2cf376617d1541661a28fa9b4ff2e3b2)).
It is the corrected baseline used by the successful 1k/10k gate, also the
parent of the isolated 100k branch. It is not a released stable package.

| Package | Version | Source pin | Required for baseline demo? |
|---|---|---|---|
| fhirviews | 0.5.1 | [CRAN archive/source](https://cran.r-project.org/package=fhirviews) (exact version) | Yes |
| fhirbuild | 0.1.0.9000 | [e844fce036fe97e4e27c83409303726e1787db97](https://github.com/f-slg/fhirbuild/tree/e844fce036fe97e4e27c83409303726e1787db97) | Yes |
| fhiretl | 0.0.0.9000 | [1b133866718fd2360b0523b0f95a341c8f176661](https://github.com/f-slg/fhiretl/tree/1b133866718fd2360b0523b0f95a341c8f176661) | Yes |
| fhircore | 0.0.0.9000 | [566d1e37f53fc86b8ea52c3c55ab63e4edc7099d](https://github.com/f-slg/fhircore/tree/566d1e37f53fc86b8ea52c3c55ab63e4edc7099d) | Optional metadata pin |
| fhirstack | 0.0.0.9000 | [457c032c2cf376617d1541661a28fa9b4ff2e3b2](https://github.com/f-slg/fhirstack/tree/457c032c2cf376617d1541661a28fa9b4ff2e3b2) | Integration contract |

The installation below is an explicit, online setup step, not a package-load
side effect. Start in a fresh R session with R >= 4.1 and suitable compiler/
system libraries for the CRAN dependencies. Use an isolated library so that
development packages do not overwrite another project.

```r
lib <- file.path(path.expand("~"), "R", "fhirstack-baseline-example")
if (dir.exists(lib)) stop("Choose a fresh library directory before installing.")
dir.create(lib, recursive = TRUE)
.libPaths(c(lib, .libPaths()))

options(repos = c(CRAN = "https://cloud.r-project.org"))
install.packages(c("remotes", "DBI", "RSQLite"))

remotes::install_version("fhirviews", version = "0.5.1", upgrade = "never")
remotes::install_github(
  "f-slg/fhirbuild@e844fce036fe97e4e27c83409303726e1787db97",
  upgrade = "never"
)
remotes::install_github(
  "f-slg/fhiretl@1b133866718fd2360b0523b0f95a341c8f176661",
  upgrade = "never"
)
remotes::install_github(
  "f-slg/fhircore@566d1e37f53fc86b8ea52c3c55ab63e4edc7099d",
  upgrade = "never"
)
remotes::install_github(
  "f-slg/fhirstack@457c032c2cf376617d1541661a28fa9b4ff2e3b2",
  upgrade = "never"
)
```

The R core and direct repository pins are exact. CRAN transitive versions
can resolve differently from the original benchmark environment; this
installation is not a bit-for-bit dependency lock. The [candidate environment
evidence](#6-reproducibility-and-supply-chain) is a separate, observed
snapshot, not a baseline lock.

### Offline diagnostics and a tiny demo

```r
library(fhirstack)
stack_manifest()
stack_status()
check <- stack_check(strict = TRUE)
stopifnot(check$baseline_ready, check$full_stack_ready)

# Print reviewable installation instructions, never execute them.
stack_install_plan(commands = TRUE)

# Safe default: returns only a plan, no database or writes.
stack_demo()

# Explicit synthetic two-Patient demo, using temporary NDJSON and SQLite.
# Run only in the isolated pinned environment.
demo <- stack_demo(run = TRUE)
stopifnot(demo$status == "verified_synthetic",
          demo$first == "committed", demo$repeated == "unchanged",
          nrow(demo$rows) == 2L, !demo$remote_writes)
```

The diagnostics and dry-run are verified by the standalone tests; the
[staged 0.1.0 CRAN preflight](https://github.com/f-slg/fhirstack/actions/runs/51984245528)
also executed the explicit two-row demo under the same exact companion
pins with committed/unchanged replay. The measured performance evidence
below comes from the dedicated benchmark script (not from the demo wrapper). A strict check refers to the three required baseline
companions; the full-stack flag additionally checks the optional fhircore
installed metadata. Neither flag attests to clinical readiness or binary
integrity.

| Function | What it returns | Network / write behavior |
|---|---|---|
| `stack_manifest()` | Exact package versions, sources, repository/commit and role | No network or writes |
| `stack_status(lib.loc)` | Installed DESCRIPTION versions and remote metadata plus actions | Read-only local metadata |
| `stack_check(lib.loc, strict)` | Baseline and full-stack metadata flags; strict throws for a required mismatch | No network or writes |
| `stack_install_plan(commands)` | Tabular plan, optionally commands as **text** | Never installs |
| `stack_demo(run = FALSE)` | Synthetic integration plan | No writes/network by default |
| `stack_demo(run = TRUE)` | Two fictional Patient rows, snapshot checkpoint and unchanged replay | Only temporary local file and SQLite; no FHIR request |

## 3. Performance and reconciliation: measured, not extrapolated

The [1k/10k stable baseline CI](https://github.com/f-slg/fhirstack/actions/runs/51968754346)
and [isolated one-time 100k run](https://github.com/f-slg/fhirstack/actions/runs/51971094998)
used the exact pinned baseline above. R 4.6.2, Ubuntu 26.04 GitHub-hosted
VM image 20261214.36.1, seed 20261226, batch size 1,000, temporary on-disk
SQLite. Fixtures contain only minimal synthetic Patient IDs.

| Input rows | Unique graph IDs | NDJSON bytes | SQLite rows | Build (s) | Write (s) | ETL (s) | Replay (s) | Total (s) |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1,000 | 1,000 | 54,000 | 1,000 | 1.843 | 0.480 | 0.202 | 0.009 | 2.683 |
| 10,000 | 10,000 | 540,000 | 10,000 | 16.249 | 4.823 | 1.345 | 0.017 | 22.576 |
| 100,000 | 100,000 | 5,400,000 | 100,000 | 122.916 | 32.184 | 8.868 | 0.060 | 164.539 |

For all three cases: exact identities and row/checkpoint counts reconciled,
within-source and cross-source duplicate identities rejected, malformed
replacement preserved the prior table/checkpoint, and repeat returned
unchanged. Peak process RSS was **237,540 KiB (~232 MiB)** for the combined
1k/10k process (not per-case memory) and **623,832 KiB (~609 MiB)** for the
isolated 100k process. No 1m run has been claimed.

These are single observations for a small resource shape and local storage;
not service throughput, concurrent-user capacity, p99 latency, validation
cost, production benchmarks or a promise for full clinical documents.
Construction and serialization were the largest measured stage costs.
Do not extrapolate to complex resources or institutional volumes.

Reproduce the exact tested script in a shell with the installed pinned
R library available to the new R session:

```sh
git clone https://github.com/f-slg/fhirstack.git
cd fhirstack
git checkout --detach 457c032c2cf376617d1541661a28fa9b4ff2e3b2
export R_LIBS_USER="$HOME/R/fhirstack-baseline-example"
Rscript benchmarks/stack-scale.R 1000 10000

# Optional controlled capacity test; not part of the default PR gate.
FHIRSTACK_ALLOW_LARGE=true /usr/bin/time -v Rscript benchmarks/stack-scale.R 100000
```

Use the [benchmark instructions](benchmarks/README.md). The experiment cleans
its data and produces only aggregate results. Package installation may
require network access; the benchmark itself sends no remote FHIR requests.

## 4. Capability is not a single boolean

FHIR release support must name an operation and its evidence. Model
catalogue or field metadata availability is not equivalent to resource
construction, parser round-trip semantics, FHIRPath evaluation, profile
validation, terminology binding, REST capability or version conversion.

| Scope | Observed result | Not established |
|---|---|---|
| Stable profile, local R4 | Minimal Patient construction, identity reconciliation, NDJSON/SQLite snapshot and replay | Complete resource/profile coverage, clinical validation, server delivery |
| Candidate R4 catalogue | 146 concrete definitions: 143 row-oriented, 3 special (Bundle/Parameters/Binary); 2 abstract | All concrete definitions are clinically valid constructors |
| Candidate R4 mapping declarations | 143 declarations; 19 targeted verified and 124 general levels reported by fhirviews PR49 | 143 certified resource profiles; exhaustive field/terminology invariants |
| Candidate R5 catalogue | 158 concrete, 155 row-oriented, 3 special and 4 abstract | R5 construction/conversion or ETL |
| R4B, DSTU2/STU3, R6 and other families | Consult exact fhircore candidate model capability/evidence matrix | Uniform runtime support on fhirstack |
| HL7 v2/CDA, JDBC/NoSQL engines and native paths | Separate component experiments and design work | Combined stable stack support or production connectors |

## 5. Candidate lanes and unified integration

The [small R4 core-only candidate gate](https://github.com/f-slg/fhirstack/actions/runs/51970498486)
pinned fhircore `efab263b806be621404039ac9ac277be4fe634db` while the other
dependencies remained the tested baseline. It verified the official R4
archive/model catalogue and two fictional Patient identities, SQLite rows
and unchanged replay. It is not the 100k baseline.

The [independent exact candidate matrix](https://github.com/f-slg/fhirstack/actions/runs/51973099457)
tested **two different, compatible lanes**. Its [reproducible plan and
fixtures](https://github.com/f-slg/fhirstack/blob/2a16ac6f7ae01949405e7d096249ab2d73db635e/benchmarks/CANDIDATE-MATRIX.md)
list all exact versions and capability checks. No lane silently falls back
to another package version.

| Component | Lane A: scoped R4/ETL | Lane B: shared model metadata |
|---|---|---|
| fhirviews | [672ada20e29a878cd34ea05a5efcc4d6674c1f09](https://github.com/f-slg/fhirviews/tree/672ada20e29a878cd34ea05a5efcc4d6674c1f09) | Same PR49 pin |
| fhirbuild | [0b63846e376386d972b1b949d51a46e2ad242637](https://github.com/f-slg/fhirbuild/tree/0b63846e376386d972b1b949d51a46e2ad242637) | [b9336e8c866d26e28945c5294760065b5d10bef8](https://github.com/f-slg/fhirbuild/tree/b9336e8c866d26e28945c5294760065b5d10bef8) |
| fhiretl | [182bf872ccfc0873a0d487384e7444d93c758f78](https://github.com/f-slg/fhiretl/tree/182bf872ccfc0873a0d487384e7444d93c758f78) | Not included |
| fhircore | [44a44446e4394f3479cfeb49c63d64090505b1aa](https://github.com/f-slg/fhircore/tree/44a44446e4394f3479cfeb49c63d64090505b1aa) | [f6ba4d1fa2f8c6d10eb9d6bae46d33879b669fb8](https://github.com/f-slg/fhircore/tree/f6ba4d1fa2f8c6d10eb9d6bae46d33879b669fb8) |

- **A passed:** three independent source/release-scoped lexical identities,
  cross-source duplicate graph rejection, four mixed R4 resources and two
  resolved references, two DBI preview rows and two Patient projection
  rows, exact engine SHA test/rejection, replay and rollback.
- **B passed:** official R4/R5 archive hashes and exact observed catalogue
  type/category sets, Patient and Observation base element metadata through
  the shared core adapter, wrong core SHA rejected. Lane B is metadata-only;
  the adapter requires a different core SHA from Lane A.

Neither independent lane is a combined release or proof that the newer
database, native, CDA, model and delivery experiments are mutually
compatible.

A separately pinned **unified development candidate** is now verified in
[draft PR #5](https://github.com/f-slg/fhirstack/pull/5), exact tested fhirstack
commit `837dfc3b18241357a564b2faa5ee6713e6b00464`:
[CI 51981723895](https://github.com/f-slg/fhirstack/actions/runs/51981723895).
The four exact companion pins are fhirviews `672ada20e29a878cd34ea05a5efcc4d6674c1f09`,
fhircore `05c2a73b8d82678a2fbaabf9ca66baee63d4e351`,
fhirbuild `aaf806d2fed32e33661aeb9c75aa7b5ccb1df7a3`,
and fhiretl `9b26861cccd4f8d8022851e7b53f5c5ad8290c42`.
The small gate exercised official R4/R5 shared model metadata, an explicit
release-specific structure difference, two fictional Patient rows from
query-only SQLite, typed projection, checkpoint/replay and negative
engine/version/byte gates. It has separate opt-in APIs
`stack_unified_manifest()`, `stack_unified_check()` and
`stack_unified_demo()` on PR #5 only; they are not APIs of the baseline
used above. No merged release, larger-scale result or server certification.

### All-resource cross-package agreement (R4)

The [cross-package agreement run](https://github.com/f-slg/fhirstack/actions/runs/51983323412)
at separately tested exact unified candidate code verified **148 catalogue
entries**: 146 concrete definitions (143 ordinary row resources plus
Binary, Bundle and Parameters special payloads) and two abstract
definitions (Resource and DomainResource). The shared fhircore/fhirbuild
catalogue, fhirviews/fhirbuild type/level declarations, and fhiretl's frozen
common-element registry agree on the exact type sets. The gate also
consumed a [separate fhirviews QA matrix](https://github.com/f-slg/fhirviews/blob/7ce8d49ed74cde99012b323e290e39cee03aa6e0/docs/QA-R4-OBSERVED-51982356761.csv):
139 normalized reconstructions across 135 ordinary types, eight synthetic
gap types, special APIs and abstract row rejection. Missing declarations,
a special type in the row registry and level mismatches all fail closed.

[Machine-readable exact types and evidence (JSON + CSV)](https://github.com/f-slg/fhirstack/tree/d3d1a2fe8ba74d643a853377e4be76c464b2e80f/benchmarks/evidence/r4-agreement-51983323412).
This agreement is **not** generation or independent clinical validation
of every resource. The fhirviews QA matrix was tested at a different
commit, `852da6109691a8675ff011e00dcfef13ccafbfea`; its results are not
silently attributed to the unified binary. The ETL registry evidence is
common id/meta.versionId projection and replay, not special-payload
acceptance/rejection or full field validation.

A [separate evidence join](https://github.com/f-slg/fhirstack/tree/2acaa8a24ba1f5173d00f3e8c12f271dc360f250/benchmarks/evidence/r4-agreement-51983323412)
adds two later independent per-type matrices with exact 146-concrete-type
membership: [fhiretl all-R4 common-element and special-route CI](https://github.com/f-slg/fhiretl/actions/runs/51983119195)
(143 ordinary projection/digest/replay passes and 3 separate payload path
passes with generic mapping/ETL rejected), and [HAPI base fixture CI](https://github.com/f-slg/fhirviews/actions/runs/51983010872)
(130 fixture outcomes accepted, potentially with warnings; 15 with error;
Parameters not validated). Those are different tested commits, joined
as evidence rather than represented as one runtime. All errors/nonvalidated
cases remain visible; acceptance at configured base validation is not
national-profile or clinical certification.

The later [final HAPI fixture union](https://github.com/f-slg/fhirviews/blob/cd70389c489a4380df4bee5de518f6e54106019f/docs/QA-R4-UNION-145-OF-146.csv) reached **145/146 concrete types with at least one accepted base fixture** across four separate exact test commits (130 original acceptances plus 4, 10 and 1 alternative acceptances). Parameters still has no accepted fixture. The original 15 errors and one not-validated case remain in the record; alternative fixtures do not establish universal validity of the original or other instances. All four runs and their source SHAs are listed in the [final independent evidence join](https://github.com/f-slg/fhirstack/tree/cd0716c5c342c41cc0b8c86b6683b1d60096aa9b/benchmarks/evidence/r4-agreement-51983323412).

The independent [fhirbuild modern model probe matrix](https://github.com/f-slg/fhirbuild/actions/runs/51983465448) contains 776 concrete type/release probes across six modern releases; its R4 slice matches all 146 concrete types and 19/124 declaration levels. The observed R4 row ID-only probes were 32 accepted and 111 rejected for graph/required-field reasons, plus three separate special cases. Structural ID-only results were 2 accepted, 4 rejected and 140 unsupported. This is intentional fail-closed evidence, not evidence that 111 resource types cannot be constructed with required fields. See the [supplementary per-type join](https://github.com/f-slg/fhirstack/tree/205c351dab066d08123f44375b8b63d1b616aa44/benchmarks/evidence/r4-agreement-51983323412).

An independent [full-domain R4 graph coverage test](https://github.com/f-slg/fhirbuild/actions/runs/51985124497) at code `69b219edd550fc701ae69f14a1665c571d9f52fe` used richer fixtures: **141/143 ordinary resource types** accepted, 145/147 fixtures accepted, 53 types with at least one closed graph (55 closed fixtures). Another 90 accepted fixtures had missing/external references; they are not closed graphs. ServiceRequest and Task failed at an unsupported contained-reference path. The [exact per-type source CSV](https://github.com/f-slg/fhirbuild/blob/3408604f2dd2aabcb362f03edc247b467fd5d94d/docs/evidence/r4-domain-graph-types.csv) is distinct from the ID-only probes and from the earlier unified candidate package.

A later independent [historical-reference regression](https://github.com/f-slg/fhirbuild/actions/runs/51986269889) at `a3ac3b0311922ff3301fd0f444bc62e077e35b02` accepted **143/143 ordinary types and 147/147 fixtures**; 53 types still have at least one closed graph (55 closed fixtures; 92 accepted with missing/external references). ServiceRequest and Task retain history_missing and pass only explicit allow_external, not closed policy. The [static follow-up matrix](https://github.com/f-slg/fhirstack/blob/238c65138dd206a1dd29c33c982257a1218d17d7/benchmarks/evidence/r4-agreement-51983323412/HISTORY-GRAPH-FOLLOWUP.md) preserves the earlier results and exact provenance. This was not a new unified candidate run; HAPI remains 145/146 and Parameters has no accepted fixture.

Separate ETL [R4B/R5 structural preview](https://github.com/f-slg/fhiretl/actions/runs/51984352544) and [DSTU2/STU3/R6-snapshot structural preview](https://github.com/f-slg/fhiretl/actions/runs/51984841511) gates each passed release-specific two-Patient/two-Observation examples, scoped replay, bounds and rejection. They do not establish all-resource support or conversion across these releases; R6 is explicitly a snapshot experiment.

For source-engine experiments, see the separate
[fhiretl repository](https://github.com/f-slg/fhiretl). For example the
[embedded H2/RJDBC experiment](https://github.com/f-slg/fhiretl/blob/9859b52447c2cbb5bd4fa76531a0b30f26d662fd/H2-RJDBC-EXPERIMENT.md)
tests an explicitly guarded prepared-at-send strategy on exact H2/JDBC
versions; it does not establish general JDBC support or change the
fhirstack baseline.

## 6. Reproducibility and supply chain

The [environment readiness CI](https://github.com/f-slg/fhirstack/actions/runs/51974589409)
generated and verified **actual** lane-specific environment manifests and
renv locks from installed packages. The
[emitted JSON manifests and real lockfiles](https://github.com/f-slg/fhirstack/tree/9d5635eeaf63837a1410521084a5c1781f710254/benchmarks/evidence/readiness-51974589409)
are immutable evidence, not estimated dependency resolutions.

| Lane | Installed hard-dependency closure | renv records checked | Small fresh-library restore |
|---|---:|---:|---|
| A | 37 | 31 | Exact fhircore, digest and jsonlite — PASS |
| B | 27 | 21 | Its different exact fhircore, digest and jsonlite — PASS |

The environment files record R, direct/transitive package metadata, GitHub
RemoteSha, runner/OS image, compiler versions and observed model hashes.
The restore was **partial**, not a full-lane restore. R package record
hashes are not verified source/binary artifact digests. No full SBOM, signed
supply-chain provenance, immutable OS/container image or bit-for-bit build
claim is made.

Before promotion: full independently replayed lane restores, a reviewed
transitive/R/system/native/JS dependency lock, immutable repository and
binary/source digests, licensing inventory and SBOM, signed release
provenance, threat model and recovery drills.

## 7. Country profiles, interoperability and governance

A base-FHIR graph is not a national implementation guide (IG). An operation
must specify the release and package version; select the jurisdiction's
applicable canonical profiles, extensions, ValueSets and ConceptMaps;
pin accepted terminology versions and credentials; and validate with
independent tooling. Resolve unknown or incompatible codes rather than
silently replacing them.

| Context | Proposed profile workflow — not asserted support |
|---|---|
| Ecuador, Colombia, Peru and other countries | Obtain the authoritative current national/institutional IG from the competent organization; confirm package id, canonical URL, version and authorization. Bind local identifiers, administrative geography and report rules in explicit, reviewed mappings. |
| Chile | Use the applicable [HL7 Chile guides](https://hl7chile.cl/guias/) (e.g. Core-CL) only after selecting and pinning the accepted release and dependencies. |
| United States | Select the applicable [US Core](https://hl7.org/fhir/us/core/) release and required derivative guides; no US Core compliance claimed. |
| Cross-border patient summary | Select the applicable [International Patient Summary](https://www.hl7.org/fhir/uv/ips/en/index.html) package, language, terminology and receiving-system rules; not an automatic cross-border transfer mechanism. |

Institutional approval must address the data purpose and legal/ethical
basis, privacy/security authorization, data minimization, de-identification
or synthetic testing, source-of-truth ownership, role-based and least-privilege
access, encryption/secret management, licensed SNOMED CT/LOINC or other
terminology where applicable, retention/deletion, immutable access/audit
events and traceability, reliable idempotency, rollback/backup/restore,
failure isolation, monitoring and DR objectives. Country-specific legal
and clinical review belongs to the responsible institution; this software
does not make regulatory determinations.

See the [institutional-readiness checklist](INSTITUTIONAL-READINESS.md).
Do not send real patient data, institutional credentials, or identifiable
resource payloads to public CI, issues, test fixtures or external servers.

## 8. Testing and contributions

The [standalone R package check](https://github.com/f-slg/fhirstack/actions/runs/51968754345)
ran on Linux release/R 4.1, macOS release and Windows release. The
[development workflow files](.github/workflows/) specify which gates run
and their environments. Run small tests in an isolated clone:

```sh
R CMD build .
R CMD check --no-manual fhirstack_0.0.0.9000.tar.gz
```

The standalone tests exercise version/commit metadata, failure diagnostics,
dry-run behavior and no unintended namespace loading. Optional companion
tests use separately installed exact dependencies. CI uses fictional data;
benchmark and candidate scripts are excluded from the R package tarball.

- Follow [CONTRIBUTING.md](CONTRIBUTING.md) and report security concerns via
  [SECURITY.md](SECURITY.md).
- Open an issue describing the precise FHIR release, package version/commit,
  platform, capability and a **synthetic** minimal reproduction; never include
  live source credentials or patient records.
- Keep mapping/schema, model version, transport, terminology and profile
  validation separate. Report unsupported cases and data loss explicitly.
- Provide tests, exact source pins, bounded fixtures, observed outcomes,
  failure paths, and licensing provenance for any new driver or dependency.
- Use draft PRs for experimental changes. Require independent review before
  promoting them, and do not make production or national-profile claims
  merely because their CI is green.

## 9. CRAN preparation and roadmap

### Latest evidence and publication gates (December 26, 2026)

The [consolidated evidence and CRAN family sequence](FAMILY-RELEASE-EVIDENCE.md) records the new exact, independently verified R4-complete graph preflight (143 ordinary types / 147 fixtures), strict ingestion gates, six-release datatype metadata and the R5 bounded structural probe for 158/158 types. These are **different candidate combinations**, not a new unified runtime or clinical validation. The [ordinary source release-chain check](https://github.com/f-slg/fhirstack/actions/runs/51990170863) passed 0/0/0 and two synthetic Patient rows using **earlier exact** proposed core/build/ETL archives and published fhirviews 0.5.1. Newer candidate fixes still need final published-version integration. The [local V8/DuckDB comparison](https://github.com/f-slg/fhirstack/actions/runs/51989127418) had identical CSV output: 1k V8 .59s vs DuckDB .89s; 10k V8 1.77s vs DuckDB .93s, higher DuckDB memory, three fresh processes, one CPU, startup/I/O included. [Dux synthetic aggregate handoff](https://github.com/f-slg/fhirstack/tree/1936bab547792b05eb5a34f5abd0e2ede0c1f4b6) tested in R/DuckDB only, not the GUI or AI. Trademark/branding authorization, final published dependencies and submission authorization remain pending.


ETL [unified draft PR #18](https://github.com/f-slg/fhiretl/pull/18) and [proposed 0.2.0 preflight](https://github.com/f-slg/fhiretl/tree/preflight/cran-fhiretl-0.2.0) are later candidates, not published releases. The dependency order remains fhirviews correction, fhircore, compatible fhirbuild, compatible fhiretl, then fhirstack after final integration and release checks.

A separate [proposed 0.1.0 preflight](https://github.com/f-slg/fhirstack/blob/699cf023ba1786daedeb73d8ea27b34297455ed5/cran-comments.md)
passed `R CMD build` and local R-devel `R CMD check --as-cran --no-manual`
with **0 errors, 0 warnings, 0 notes** at exact code
`5013268ae3bfcd1ac1ea2e885ef06b862ee6e1ee`
([CI 51984245528](https://github.com/f-slg/fhirstack/actions/runs/51984245528)).
All companion packages were installed explicitly before the check; they
are optional Suggests, not load-time installs or hard dependencies. The
source archive excluded workflows/benchmarks and the explicit local demo
was verified separately. This is not a submitted or accepted package:
fhirbuild, fhiretl and fhircore still need compatible published CRAN releases,
a refreshed manifest, final platform/manual/remote checks and owner approval. The [dependency-ordered CRAN family checklist](https://github.com/f-slg/fhirstack/blob/cd0716c5c342c41cc0b8c86b6683b1d60096aa9b/benchmarks/evidence/r4-agreement-51983323412/CRAN-FAMILY-SEQUENCE.md) links each separate package preflight, prioritizes the fhirviews correction, and records the remaining name/rights, package-version and final-archive gates without claiming submission approval.

1. **Complete release hygiene:** standalone package tests and CRAN checks,
   correct dependency metadata and documentation; publish compatible
   companion releases before declaring a stable integrated metapackage.
2. **Unify verified capabilities:** align shared fhircore APIs and exact
   dependency pins, reconcile multisystem identities without inferring patient
   equivalence, validate mixed graphs and offline/loopback transport.
3. **Expand standards and connectors deliberately:** test individual
   resource profiles, terminology/version policies, source connectors and
   reversible conversion/diagnostic contracts with independent evidence.
4. **Institutional pilot gates:** approved environments, reusable
   country-profile fixtures, independent validation, security/privacy and
   code reviews, capacity/failure injection and operational recovery drills.
5. **Publish only what is verified:** versioned CRAN packages, pinned
   compatibility matrix and release evidence, measured performance on
   representative synthetic workloads and documented known limitations.

[Full roadmap](ROADMAP.md) · [Draft institutional integration PR #1](https://github.com/f-slg/fhirstack/pull/1)

## Resumen en español

**fhirstack** articula cinco paquetes R para interoperabilidad FHIR reproducible:
fhircore (contratos), fhirbuild (construcción), fhirviews (cliente/vistas),
fhiretl (ETL) y fhirstack (compatibilidad/evidencia). La base experimental
verificada procesó 100.000 pacientes ficticios en 164,539 s, con 609 MiB de
memoria máxima del proceso; no es una medición de cargas clínicas reales.
Los carriles candidatos A/B y sus restauraciones renv parciales son
independientes, no una suite unificada. HAPI y Helios son complementos
externos, no dependencias ni integraciones certificadas.

Antes de una implementación en Ecuador u otro país se requiere seleccionar
el perfil IG oficial y su versión, validar recursos/terminologías con
herramientas independientes, y cumplir los controles institucionales de
seguridad, privacidad, trazabilidad, recuperación y gobierno.

[Documentación en español](README.es.md) ·
[Pruebas sintéticas](benchmarks/README.md) ·
[Lista de preparación institucional](INSTITUTIONAL-READINESS.md)

HL7 FHIR is a standard of HL7 International. No official endorsement,
clinical certification or governmental authorization is implied.
Author: Ronald Fabricio Salas Guerrero · [ORCID](https://orcid.org/0000-0001-5077-1522).
Licensed under [MIT](LICENSE.md).
