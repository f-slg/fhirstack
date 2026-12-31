# fhirstack: technical evidence

[Back to the README](../README.md) · [Español](EVIDENCIA.md)

This document has two parts. The first one records the checks made while writing the current README.
The second keeps, in full, the technical text that the README had until commit `c203025`.

## Checks of version 0.1.0

Made on 31 December 2026 on one computer (Ubuntu Linux, R 4.5.2). The table after this one belongs to 0.0.0.9000.

| Check | Result |
|---|---|
| The six companions installed with `stack_install_plan()` in a new library | `full_stack_exact` is `TRUE` |
| `stack_demo(run = TRUE)` and `stack_verify_local(run = TRUE)` with that library | `verified_synthetic` and `verified_local` |
| `data-raw/verify-r4-snapshots.R` with fhirviews `3a61359b` | 147 rows, 143 tables, all replays unchanged |
| `R CMD check --as-cran` | 1 NOTE: new submission |

## Checks of 31 December 2026

They were made on one computer: Ubuntu Linux with R 4.5.2. They do not replace checks on Windows or macOS.

| Check | Result |
|---|---|
| The seven packages installed with the commands in the README, in a new library | `full_stack_exact` is `TRUE` |
| `stack_demo(run = TRUE)` with that library | `verified_synthetic` |
| `stack_verify_local(run = TRUE)` with that library (fhirviews 0.5.1) | `verified_local` |
| The same seven packages installed from local folders, with fhirviews 0.6.0.9000 (`2772092f`) | `stack_verify_local()` passes. `stack_demo()` stops because there is no recorded commit, as expected |
| `data-raw/verify-r4-snapshots.R` with that second library | 139 normalized examples, 8 synthetic resources, 147 rows, 143 tables, all replays unchanged. About 11 seconds |

Observed limit: when an installed `DESCRIPTION` has no valid version, or names another package,
`stack_status()` reports `missing` and not `invalid_metadata`, because R does not recognise the package.

---

# Previous technical text

The following text is earlier than the current README and is kept without changing its figures or its
conclusions. "This branch", "current" and "today" refer to the date on which it was written. Several
functions that it mentions exist only on other branches.

**One reproducible integration and evidence contract for an R-first health interoperability ecosystem.**

[Español](../README.es.md) · [Roadmap](../ROADMAP.md) · [Consolidated technical evidence](https://github.com/f-slg/fhirstack/blob/6670ae4179384eff0bbe6337d870f795520a068f/FAMILY-RELEASE-EVIDENCE.md) · [MIT](../LICENSE.md)

> **Development repository — not submitted to CRAN, not a FHIR® server, and not a certified clinical platform.** The default branch still contains the original 0.0.0.9000 implementation. The separately tested proposed ordinary release is **0.1.0 at [ff680e2](https://github.com/f-slg/fhirstack/tree/ff680e2f21cb4a786686018bcb8afc6644953da2)**. The documentation identifies which exact code and environment were tested; it does not silently promote branches or change runtime behavior.

## Check all seven installed packages

This branch can exercise the packages in your current R library. First review the plan,
then run the example using fictional records and an in-memory SQLite database.

```r
library(fhirstack)
stack_verify_local()
result <- stack_verify_local(run = TRUE)
result$cdm_rows
result$sqlite
result$metadata$status[, c("package", "installed_version", "status")]
```

The example builds one Patient, one Encounter and one Observation with three references.
It checks the keys in three OMOP table previews and compares the pseudonyms with
`safe_id()`. Repeating a SQLite load must preserve both the row and the checkpoint.
A temporary trigger then blocks the checkpoint write for a change from 12 to 13.
The test checks that 12 survives the rollback, retries successfully, and verifies
that a malformed fourth line leaves 13 intact. Install the six companions listed
below, `fhirstack`, `DBI` and `RSQLite` first. The test runs offline.

`verified_local` covers those operations. A local source build can still report
`unverified_commit` if GitHub metadata is missing. Use `stack_check()$baseline_exact`
and `stack_check()$full_stack_exact` to compare recorded versions and commits with
the manifest. The original `stack_demo()` continues to enforce baseline readiness.

### Reproduce the development checks

`stack_install_plan(commands = TRUE)` lists the five GitHub commits reviewed
with this branch and the oldest tested version of fhirviews (0.5.1). It prints
commands for review. For strict JSON, server-aware keys and the wider R4
catalog, the tested development source is [fhirviews `2772092f`](https://github.com/f-slg/fhirviews/tree/2772092fa8e075ea5b456e88db337bd081710aec).
Several development commits report the same package version. Check the
commit before comparing results.

With that version and the five companion commits installed, run the optional
`data-raw/verify-r4-snapshots.R` from this repository. Supply the example file
from the same fhirviews checkout.

```sh
Rscript --vanilla data-raw/verify-r4-snapshots.R ../fhirviews/tests/testthat/ejemplos-r4.ndjson.gz
```

The script rebuilds 139 normalized examples, adds eight synthetic resources
and checks 147 rows across 143 SQLite tables. Each table has its own
transaction and a second load must preserve both rows and checkpoint.
The test checks identity and version projection. It does not establish
clinical validity or cross-table atomicity.

## Architecture: seven independent R projects

| Project | Responsibility | Boundary |
|---|---|---|
| [fhircore](https://github.com/f-slg/fhircore) | Exact release inventories, local model metadata, scoped lexical identities, reference classification and hashes | Not a patient matcher or clinical/profile validator |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Explicit tabular mapping, linked R4 construction, offline graph and bundle previews | Optional later native Rust ADT/ORU and multi-release experiments are separately tested; no automatic server write |
| [fhirviews](https://github.com/f-slg/fhirviews) | FHIR client, FHIRPath and SQL on FHIR analytical projection via V8 or experimental DuckDB | Engine and release capabilities differ; projection does not validate clinical semantics |
| [fhiretl](https://github.com/f-slg/fhiretl) | Transactional local analytics, source contracts, checkpoints, replay and bounded extraction previews | SQLite destination demonstrated; other database routes are separately qualified as source previews |
| **fhirstack** | Local compatibility manifests, diagnostics, explicit installation plans, tiny synthetic integration and versioned evidence | No implicit installs, mandatory GitHub imports, service or production certification |
| [fhircdm](https://github.com/f-slg/fhircdm) | Independent experimental CDM-oriented package; OMOP CDM 5.4 (three table shapes on main; six-table development preview) and separate PCORnet DEMOGRAPHIC candidate | Separate experimental project, no real terminology or complete CDM; **not** part of the five frozen archives |
| [fhirsafe](https://github.com/f-slg/fhirsafe) | Pseudonymization and re-identification risk before secondary use | Output is not certified as anonymous; not part of the five frozen archives |

```mermaid
flowchart LR
    S["Synthetic data / approved source extracts"] --> B["fhirbuild: construction"]
    B --> N["FHIR NDJSON / graph"]
    N --> E["fhiretl: local transactional ETL"]
    V["fhirviews: FHIRPath / SQL on FHIR"] --> B
    V --> E
    E --> T["Typed analytical tables"]
    C["fhircore: model / scoped identity"] -.-> B
    C -.-> E
    G["fhirstack: version and evidence"] -.-> B
    G -.-> C
    G -.-> V
    G -.-> E
    N -. "independent experimental branch" .-> O["fhircdm: OMOP / PCORnet previews"]
    N -. "external validation / service" .-> H["HAPI FHIR / HL7 Validator"]
    N -. "independent integration / analytics" .-> L["Helios"]
```

Solid links show the local workflow; dotted links are optional coordination or independent experiments. No HAPI, Helios, cloud service, or OMOP vocabulary is required for the stable tiny demo. [Helios FHIR Server](https://github.com/HeliosSoftware/hfs) and [Helios Integration Engine](https://github.com/HeliosSoftware/hie) are complementary Rust server/integration projects, not equivalents of an R compatibility package. [HAPI FHIR](https://hapifhir.io/hapi-fhir/docs/server_jpa/) and the [HL7 Validator](https://hl7.org/fhir/validation.html) offer separate validation/server layers that need proper model/profile/terminology configuration. No claim of superiority, official connector status or certification is made.

## Proposed ordinary release chain — prepared, not published

The five proposed source tarballs were generated, audited, ordinarily installed and exercised together in [CI 52006642444](https://github.com/f-slg/fhircore/actions/runs/52006642444). Exact code and archive SHA256 sums are in the [final source-freeze report](https://github.com/f-slg/fhircore/blob/qa/final-five-source-freeze-no-submission/docs/FINAL-FIVE-SOURCE-FREEZE.md).

| Package | Proposed version | Exact tested source |
|---|---|---|
| fhirviews | 0.6.0 corrective | [364106e780db7719f5d8e84be09b21ceddd60be9](https://github.com/f-slg/fhirviews/tree/364106e780db7719f5d8e84be09b21ceddd60be9) |
| fhircore | 0.1.0 | [af19c2e66c9910ada47d05b273dc464cea5b518f](https://github.com/f-slg/fhircore/tree/af19c2e66c9910ada47d05b273dc464cea5b518f) |
| fhirbuild | 0.2.0 | [5daf912fe55df48e7f20b7c8cda103540d83495c](https://github.com/f-slg/fhirbuild/tree/5daf912fe55df48e7f20b7c8cda103540d83495c) |
| fhiretl | 0.2.0 | [c64693403fb1b0ef24b8477452f0848738b9a37e](https://github.com/f-slg/fhiretl/tree/c64693403fb1b0ef24b8477452f0848738b9a37e) |
| fhirstack | 0.1.0 | [ff680e2f21cb4a786686018bcb8afc6644953da2](https://github.com/f-slg/fhirstack/tree/ff680e2f21cb4a786686018bcb8afc6644953da2) |

[Download exact five-source artifact](https://github.com/f-slg/fhircore/actions/runs/52006642444/artifacts/17935057207) before **2027-01-09 21:03:22 UTC (16:03:22 Ecuador)**. Public repository, signed-in GitHub access. Archive contains only five source tarballs and manifest.csv; preserve locally if exact bytes are needed. The report remains available after artifact expiration. Rebuilding the exact sources may produce different tarball hashes because of timestamps.

### Explicit ordinary install

In a fresh R session, use a dedicated library. For exact frozen bytes, download and unzip the artifact, verify SHA256 against the manifest, and install the local ordinary source tarballs in the order below. This setup step is explicit and may need an internet connection for CRAN dependencies; no network is used by the compatibility check or local demo. Do not use `install_github()` for the ordinary-source test lane (that adds remote installation metadata); for post-expiry reconstruction, checkout the exact source commits above, build with `R CMD build` and install those source archives. A rebuild is source-equivalent, not necessarily byte-identical to the archived build.

```r
lib <- file.path(path.expand("~"), "R", "fhirstack-staged-060")
if (dir.exists(lib)) stop("Use a fresh dedicated library")
dir.create(lib, recursive = TRUE)
.libPaths(c(lib, .libPaths()))
options(repos = c(CRAN = "https://cloud.r-project.org"))
install.packages(c("cli", "httr2", "jsonlite", "rlang", "V8",
                   "digest", "DBI", "RSQLite"))

# Point to the extracted and independently SHA256-checked artifact.
src <- "/path/to/verified/frozen-source"
archives <- c("fhirviews_0.6.0.tar.gz", "fhircore_0.1.0.tar.gz",
              "fhirbuild_0.2.0.tar.gz", "fhiretl_0.2.0.tar.gz",
              "fhirstack_0.1.0.tar.gz")
stopifnot(all(file.exists(file.path(src, archives))))
for (archive in archives)
  install.packages(file.path(src, archive), repos = NULL, type = "source", lib = lib)
```

Compilers/system libraries may be required on each platform. The tested final freeze used Linux R4.6.2, and individual checks on other platforms are separate evidence. CRAN dependency versions may resolve differently over time. The ordinary compatible metadata gate is not a cryptographic installed-binary verification.

### Offline compatibility and tiny synthetic demo

```r
library(fhirstack)
stack_release_manifest(fhirviews_version = "0.6.0")
stack_release_check(strict = TRUE, capabilities = TRUE,
                    fhirviews_version = "0.6.0")
stack_release_demo(fhirviews_version = "0.6.0")   # dry-run only

# Explicit local model directory: independently verify the official R4
# archive and extract its StructureDefinition directory first.
stack_release_demo(run = TRUE, directory_r4 = "/local/verified/r4",
                   fhirviews_version = "0.6.0")
```

These **release-mode** APIs exist only at the separately tested proposed 0.1.0 source, not the original main version. Default `fhirviews_version = "0.5.1"` is the previously reviewed published baseline, and explicit `"0.6.0"` is the corrective candidate only. Other or development versions fail closed. No silent fallback. The final frozen lane verified exact local R4 model fingerprint (146 concrete =143 ordinary and 3 special, 2 abstracts excluded), two synthetic Patient rows first committed and repeated unchanged in SQLite. A separate exact R5 structural ETL preview used two fictional Patients, identical replay and refused an old-version mismatch. These tests establish only these bounded operations, not clinical conformance or actual release acceptance.

### Original default branch: metadata diagnostics

```r
# Initial development package, separate from the staged release:
remotes::install_github("f-slg/fhirstack@e4605f050b3b8576fb812409a288ce7abce3f8ac")
library(fhirstack)
stack_manifest()
stack_status()                     # reads local installed DESCRIPTION
stack_check()
stack_install_plan()               # reviewable data, not execution
stack_install_plan(commands = TRUE)
stack_demo()                        # plan only
```

The manifest on this branch pins one commit for each GitHub package; `stack_manifest()` shows them. fhirbuild and fhiretl are required; fhircore, fhirsafe and fhircdm are optional. fhirviews 0.5.1 is the oldest tested version: a later one is accepted and reported as `newer_version`, not as exact. The [corrected institutional baseline PR #1](https://github.com/f-slg/fhirstack/pull/1) used a different exact stack SHA and later verified the two-row demonstration with those pins. Do not infer that a fix tested on a branch is present on main.

## Current development integration: six packages, exact candidate pins

The former experimental `fhiromopflow` project is now named **fhircdm**. This section covers the six packages tested at that time, without fhirsafe; the older evidence retains its original source/namespace attribution. The canonical package's default branch still exposes the original three-table preview. Six-table OMOP and PCORnet are independently tested development candidates, not additions to the frozen ordinary release family.

Both independent local candidate lanes passed [CI 52031657764](https://github.com/f-slg/fhirstack/actions/runs/52031657764). See the [observed six-project report](https://github.com/f-slg/fhirstack/blob/73822a6be6e7a4b105c7e419ef3f144c3c7cb3c9/benchmarks/SIX-PROJECT-FHIRCDM-CONSOLIDATION-OBSERVED.md), [exact R test entrypoint](https://github.com/f-slg/fhirstack/blob/061493db0429ab00076b69b75eee38eb88f013ae/benchmarks/six-project-fhircdm-consolidation.R) and [cross-package capability matrix](https://github.com/f-slg/fhiretl/blob/acf89d0b50701b246f55e9006196b5647bbcca2d/docs/SIX-PACKAGE-CAPABILITY-MATRIX.md). Install pins only for deliberate experimental reconstruction in a dedicated R library, never on package load or as an automatic dependency update.

| Project | Installed development version | Actual tested commit, lane A |
|---|---|---|
| fhirviews | 0.6.0.9000 | [8c5f4805699398f66080965fe4de7cf87510d8de](https://github.com/f-slg/fhirviews/tree/8c5f4805699398f66080965fe4de7cf87510d8de) |
| fhircore | 0.1.0.9000 | [429a67d2ad7d8d9bf42ba85bcd0937fdb763a607](https://github.com/f-slg/fhircore/tree/429a67d2ad7d8d9bf42ba85bcd0937fdb763a607) |
| fhirbuild | 0.3.0.9000 | [7e722bccce608be7ac301051a728b58601576bc0](https://github.com/f-slg/fhirbuild/tree/7e722bccce608be7ac301051a728b58601576bc0) |
| fhiretl | 0.2.0.9001 | [1fc072e74ddd7363a2f4541864dc68d8540ebb32](https://github.com/f-slg/fhiretl/tree/1fc072e74ddd7363a2f4541864dc68d8540ebb32) |
| fhirstack | 0.1.0.9000 | [49a8b7bcba9fc26609016301f005fbd18c50af87](https://github.com/f-slg/fhirstack/tree/49a8b7bcba9fc26609016301f005fbd18c50af87) |
| fhircdm | 0.0.3.9000 | [26580cdb901b7dd0202eab2d31550e70a3788236](https://github.com/f-slg/fhircdm/tree/26580cdb901b7dd0202eab2d31550e70a3788236) |

Lane B independently replaces only fhircdm with [0.0.4.9000, 0a66fa65e572ab217c4df029e418a324745a6df1](https://github.com/f-slg/fhircdm/tree/0a66fa65e572ab217c4df029e418a324745a6df1). Neither lane installed the old package namespace. Both passed exact strict FHIR reading, seven synthetic resources and nine explicitly closed references, two Patient rows with SQLite committed/unchanged replay and malformed replacement rollback. Scoped identity and exact candidate metadata were checked, including wrong core pin and duplicate refusal.

- **OMOP CDM 5.4**: bounded six-table preview, seven rows: PERSON (2), VISIT_OCCURRENCE, MEASUREMENT, CONDITION_OCCURRENCE, PROCEDURE_OCCURRENCE and DRUG_EXPOSURE (one each). Verified fixture foreign keys, independently calculated table/ledger/manifest digests and reordered replay; missing context refused without partial tables. Drug quantity is a toy count, not an inferred clinical dose.
- **PCORnet CDM 7.0 (lane B only)**: independent 2-row, 24-column DEMOGRAPHIC preview from the same fictional Patient snapshot. Caller-provided pseudonymous scoped crosswalk, exact public specification sheet fingerprint; full date retained, partial date remains missing, administrative gender not inferred as sex or gender identity. Reordered input equal, wrong schema/scope or ambiguous crosswalk refused. Same source id in a distinct explicit scope receives a different supplied pseudonym. No automatic cross-model identity linkage, no full OMOP or PCORnet database/DQD/clinical conformance.

### Broad R4 construction-to-ETL gate

The actual open fhirviews PR #49 head [672ada20](https://github.com/f-slg/fhirviews/pull/49) and its strict-reader descendant 8c5f4805 both declare **0.6.0.9000**; 0.7.0 is planned, not a published version. Both [passed the bounded comparison](https://github.com/f-slg/fhirstack/blob/07004f543eaa2601f9a9c5d40a511cc436b20b32/benchmarks/PR49-HEAD-STRICT-COMPARE-OBSERVED.md): 139 existing normalized example reconstructions across 135 types and eight synthetic gap cases. Only the descendant exposes the strict reader and passes the current stack's exact strict lane; do not substitute the earlier head.

The exact descendant independently passed [CI 52026692069](https://github.com/f-slg/fhirstack/actions/runs/52026692069): **143 ordinary R4 types / 147 literal records / 143 SQLite tables**. Actual construction-to-wire equality, strict parse, projected id/version multiset, source and typed-table SHA, committed and unchanged replay. One nonmissing version, 146 missing versions retained; no duplicate type/id in the fixture. 5.486 seconds observed ETL loop, not a throughput guarantee. [Machine-readable per-type evidence](https://github.com/f-slg/fhirstack/blob/6f762fa297a314dd4c7980f1db2128401cf86b5e/benchmarks/R4-STRICT-ETL-OBSERVED-52026692069.csv). Binary, Bundle and Parameters are three special types with separate API routes; generic row ETL refuses them. These fixture records are not collectively a closed graph. The independent external validation results below remain distinct and include errors.

### Canonical partition preview (development API only)

At the exact reviewed fhirstack candidate, `stack_partition_preview()` accepts explicitly ordered independent source partitions, not inferred matching or a distributed scheduler. Its default is a plan; serial preview must be requested explicitly with the exact reviewed engine SHA vector. Linux-only opt-in two-worker fork, with unsupported platform/interactive refusal; no native threads calling R. Bounded resource/byte limits, no cross-partition dangling or duplicate identity, private staging cleanup. Canonical LF-delimited NDJSON preserves JSON bytes/decimal lexemes; raw Windows CRLF source hashes remain distinct.

[Cross-platform evidence](https://github.com/f-slg/fhirstack/blob/19d539a6ab044a55a0c3e49a5b196bfd9e7d6dfd/benchmarks/PARTITION-CANONICAL-LF-OBSERVED.md) verified canonical wire/manifest equality on Linux, Windows and macOS, serial and Linux fork parity on the tested tiny fixture, with raw CRLF differences recorded. The newer six-package lane above explicitly uses `engine_lane="public-r4-persistent"` with the reviewed exact pins; the default phase2 lane remains older and separate. No caller destination write, clinical validation or production scheduler.

### Public-health Bulk Data handoff (QA only)

The [Helios FHIR Accelerator bulk public-health guide 2.0.0](https://hl7.org/fhir/us/ph-bulk-data/INFORMATIVE2/en/index.html) is US-realm R4 informative material, distinct from the Helios Software HFS server. A separate [hermetic STU4 Bulk Data export-manifest handoff](https://github.com/f-slg/fhirstack/blob/4acda703adadff8fef6534f274e8b2017617324e/benchmarks/BULK-PUBLIC-HEALTH-LOCAL-OBSERVED.md) used the current R4 [Bulk Data Access 4.0.0 spec](https://hl7.org/fhir/uv/bulkdata/4.0.0/en/export.html) single-type-file shape, exact receipt SHA/count/size and a separate expiry clock. Three pre-staged nonpatient resources (Device ×2, Location ×1), two known fixture references, strict local R/SQLite committed replay, malformed replacement rollback and 22 deliberate refusals (including external/file URL, expiry, auth, nonempty outcome/deleted/link). URLs are inert fixture keys, never HTTP requests. No actual export/poll/download, OAuth, patient cohort, official accelerator conformance or Ecuadorian regulatory claim. This remains a QA proof for a possible module, not a new shipped package or API.

### Independent reproduction protocol, tested by maintainer CI

An independently rerunnable [miniature surveillance/immunization laboratory protocol](https://github.com/f-slg/fhirstack/blob/676b9d970b3e81cd25ca57e9ac2e3a2acf2c3d3c/docs/EXTERNAL-SURVEILLANCE-REPRODUCTION.md) passed maintainer [CI 52031947400](https://github.com/f-slg/fhirstack/actions/runs/52031947400) on the five exact development runtime components (no CDM API). Eight synthetic resources, eight closed local edges, five SQLite views, exact source/typed hashes, replay and malformed/dangling-reference rollback. The three fictional eligible patients have one completed vaccination, one explicit not-done and one without a record: this is fixture reconciliation, not actual vaccination coverage or incidence. No external lab has independently executed the protocol yet; the report explains exact pins, no-egress conditions and how to report red/blocked outcomes. The separate ordinary-source dry-run instructions are not a new rerun of the frozen release pipeline.

### Mixed graph scale and R-first design

A separate [indexed 100,000-resource mixed-graph benchmark](https://github.com/f-slg/fhirstack/blob/33983360651566da67ec0902eb131e823abbad01/benchmarks/MIXED-GRAPH-INDEXED-OBSERVED.md) verified 20,000 independent families across five resource types, 160,000 closed references, exact ETL tables/checkpoints, replay and rollback; measured total 515.564 seconds and 421,008 KiB peak RSS. The earlier attempt timed out during integrity checks; a measured indexed equality join fixed that fixture bottleneck. This result uses an older exact development combination, not today's canonical six-package lane. No million-resource test, clinical or production throughput claim.

## Development evidence — not included in the five-source freeze

| Verified scope | Evidence and boundary |
|---|---|
| Exact integrated candidate | [Linux CI 51996304241](https://github.com/f-slg/fhirstack/actions/runs/51996304241), [exact report](https://github.com/f-slg/fhirstack/blob/49e8d992a500bc4a45f6f51c1076feff1ea76d37/benchmarks/CROSS-CANDIDATE-INTEGRATION.md), [Windows/macOS CI 51998929043](https://github.com/f-slg/fhirstack/actions/runs/51998929043): exact R4/R5 model hashes, strict reader, local CSV/Parquet, SQLite replay/rollback, narrow semantic subset; no production traffic. |
| R4 inventory and all-resource agreement | 146 concrete, 143 ordinary + 3 special (Bundle/Binary/Parameters). [Cross-package set gate](https://github.com/f-slg/fhirstack/actions/runs/51983323412). Separate generated six-release structural tests 776 resource-version positives and 776 unknown-field rejections ([51993381163](https://github.com/f-slg/fhirbuild/actions/runs/51993381163)); not exhaustive field/profile/terminology tests or universal resource conversion. |
| Preserved prior validator outcomes | [HAPI replay](https://github.com/f-slg/fhirviews/actions/runs/51998782973) 145/146 no error/fatal; Parameters wrapper error. [Independent official HL7 Validator exact fixture set](https://github.com/f-slg/fhircore/actions/runs/52002118686) 59/146 zero-error and 87/146 with errors, 485 errors/526 warnings/65 information; they are not interchangeable validators. [Closed eight-resource synthetic graph](https://github.com/f-slg/fhircore/actions/runs/52003213281) 0 errors/12 warnings; negative controls fail appropriately. No clinical validation claim. |
| Source adapters | Eight DB preview engines observed on separate development lanes: SQLite, PostgreSQL, MariaDB, MySQL, DuckDB, MongoDB, ClickHouse, H2; separate CSV/Parquet and NDJSON analytics. [Linux source tests](https://github.com/f-slg/fhiretl/actions/runs/52002562398), [additional source tests](https://github.com/f-slg/fhiretl/actions/runs/52003372264). [Firebird](https://github.com/f-slg/fhiretl/blob/docs/firebird-fixture-evidence/docs/FIREBIRD-FIXTURE-ADAPTER-OBSERVED.md) is a **ninth fixture-only experiment**, not promoted registry support; two rows with exact lexical values, eight refusal cases. No arbitrary driver or destination support. |
| Native ADT and ORU | [Windows native whole-family test](https://github.com/f-slg/fhirstack/actions/runs/52003999466) verified R→Rust explicit locked executable, 2 ADT positives/1 refused, exact single/batch parity and replay. [ORU synthetic lab subset](https://github.com/f-slg/fhirbuild/actions/runs/52004236107) tested separately on Linux/Windows, 3 exact lexical values and 24 refusal cases each platform; not general HL7 v2 conversion. |
| Independent OMOP | [Synthetic three-project integration](https://github.com/f-slg/fhircdm/actions/runs/52008085763), historical runtime 39690016 under the former name fhiromopflow, views8c5f and ETLb07a: 1 PERSON/1 VISIT_OCCURRENCE/1 MEASUREMENT preview, synthetic nonstandard concepts, manifest/provenance digest, FK and rollback, same-input replay, Patient identity projection. Local demo tables, not a valid OHDSI database or research-ready CDM. |

### Measured synthetic scale (separate development lane)

[CI 52002622687](https://github.com/f-slg/fhirstack/actions/runs/52002622687), [reproducible instructions and exact pins](https://github.com/f-slg/fhirstack/blob/67b666efff580873a545e5c08e5929280adc24c0/benchmarks/CANDIDATE-SCALE-ONCE.md). R4.6.2 Ubuntu26, seeded minimal synthetic Patient id-only records, batch 1,000, local SQLite, no egress. Exact row/checkpoint reconciliation; duplicate/cross-source refusal, malformed and duplicate-member rollback (previous committed snapshot unchanged), repeat unchanged.

| Input | Graph / extracted / checkpoint | NDJSON | Total measured in-R time | Peak process RSS |
|---:|---:|---:|---:|---:|
| 10,000 | 10,000 each | 540,000 B | 13.165 s | 259,120 KiB |
| 100,000 | 100,000 each | 5,400,000 B | 129.083 s | 705,452 KiB |

One measured sample per size, not deployment throughput or clinical document performance; no 1 million result. Earlier 100k baseline 164.539s used different versions/checks and does not establish controlled speedup. Independent [V8/DuckDB same-view microbenchmark](https://github.com/f-slg/fhirstack/tree/da3637b66c272dd53949940f8e92f6372d43b37f) verified exact canonical/CSV equality, median 1k V8 .59s/DuckDB .89s and 10k V8 1.77s/DuckDB .93s on the same runner, startup + I/O included. These are scoped observations, **not** comparisons proving superiority against Helios or broad performance guarantees.

## Institutional and release readiness

- Use synthetic data and isolated test environments until authorization, privacy controls, approved minimization/retention policies, threat model, audit/replay, rollback and access management are established.
- Confirm official base and applicable jurisdiction-specific profiles, terminology/vocabulary versions, independent clinical validation, schema and semantics. Missing/ambiguous data and reference failures must not be silently downgraded.
- Independently audit supply chain, dependency versions, license/redistribution rights and HL7/FHIR name/trademark permissions. No official HL7, OHDSI or government endorsement.
- Release in dependency order after owner approval: distinct fhirviews corrective 0.6.0 → fhircore → fhirbuild → fhiretl → fhirstack. The reported corrective deadline was 2027-01-14; review on January 7 does not itself authorize transmission. **No CRAN submission yet.** Local tests and Ubuntu clang/libc++ reproduction do not prove CRAN acceptance or an official Fedora check; prior manual evidence predates subsequent ETL/stack corrective patches.
- Keep later development features and fhircdm separate; no automatic merge, install, tag, submission or remote writes. See [complete consolidated evidence and remaining gates](https://github.com/f-slg/fhirstack/blob/6670ae4179384eff0bbe6337d870f795520a068f/FAMILY-RELEASE-EVIDENCE.md).

Original package code: MIT. HL7® and FHIR® are registered trademarks of Health Level Seven International. Independent work; name authorization and applicable third-party rights remain release prerequisites. Author: Ronald Fabricio Salas Guerrero · [ORCID](https://orcid.org/0000-0001-5077-1522).
