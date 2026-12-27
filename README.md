# fhirstack

**One reproducible integration and evidence contract for an R-first health interoperability ecosystem.**

[Español](README.es.md) · [Roadmap](ROADMAP.md) · [Consolidated technical evidence](https://github.com/f-slg/fhirstack/blob/6670ae4179384eff0bbe6337d870f795520a068f/FAMILY-RELEASE-EVIDENCE.md) · [MIT](LICENSE.md)

> **Development repository — not submitted to CRAN, not a FHIR server, and not a certified clinical platform.** The default branch still contains the original 0.0.0.9000 implementation. The separately tested proposed ordinary release is **0.1.0 at [ff680e2](https://github.com/f-slg/fhirstack/tree/ff680e2f21cb4a786686018bcb8afc6644953da2)**. The documentation identifies which exact code and environment were tested; it does not silently promote branches or change runtime behavior.

## Architecture: six independent R projects

| Project | Responsibility | Boundary |
|---|---|---|
| [fhircore](https://github.com/f-slg/fhircore) | Exact release inventories, local model metadata, scoped lexical identities, reference classification and hashes | Not a patient matcher or clinical/profile validator |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Explicit tabular mapping, linked R4 construction, offline graph and bundle previews | Optional later native Rust ADT/ORU and multi-release experiments are separately tested; no automatic server write |
| [fhirviews](https://github.com/f-slg/fhirviews) | FHIR client, FHIRPath and SQL on FHIR analytical projection via V8 or experimental DuckDB | Engine and release capabilities differ; projection does not validate clinical semantics |
| [fhiretl](https://github.com/f-slg/fhiretl) | Transactional local analytics, source contracts, checkpoints, replay and bounded extraction previews | SQLite destination demonstrated; other database routes are separately qualified as source previews |
| **fhirstack** | Local compatibility manifests, diagnostics, explicit installation plans, tiny synthetic integration and versioned evidence | No implicit installs, mandatory GitHub imports, service or production certification |
| [fhircdm](https://github.com/f-slg/fhircdm) | Independent experimental CDM-oriented package; OMOP CDM 5.4 is the first bounded synthetic FHIR R4 adapter (three table shapes on main) | Separate experimental project, no real terminology or complete CDM; **not** part of the five frozen archives |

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
    N -. "independent experimental branch" .-> O["fhircdm: synthetic OMOP preview"]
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

Initial manifest pins fhirviews 0.5.1, fhirbuild `e844fce036fe97e4e27c83409303726e1787db97`, fhiretl `1b133866718fd2360b0523b0f95a341c8f176661` and optional core metadata `566d1e37f53fc86b8ea52c3c55ab63e4edc7099d`. The [corrected institutional baseline PR #1](https://github.com/f-slg/fhirstack/pull/1) used a different exact stack SHA and later verified the two-row demonstration with those pins. Do not infer that a fix tested on a branch is present on main.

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

Original package code: MIT. HL7 and FHIR are registered trademarks of Health Level Seven International. Independent work; name authorization and applicable third-party rights remain release prerequisites. Author: Ronald Fabricio Salas Guerrero · [ORCID](https://orcid.org/0000-0001-5077-1522).
