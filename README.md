# fhirstack

> **Unified opt-in candidate:** [exact four-package integration, APIs and verified evidence](docs/UNIFIED-FOUR-CANDIDATE.md). Stable baseline functions remain unchanged; this is a separate unreleased development lane, not a clinical FHIR server.

**One reproducible integration contract for an R-first FHIR ecosystem.**

[Español](README.es.md) · [Roadmap](ROADMAP.md)

[![R-CMD-check](https://github.com/f-slg/fhirstack/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/f-slg/fhirstack/actions/workflows/R-CMD-check.yaml)
[![MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE.md)

Development preview (0.0.0.9000). Not a CRAN release, FHIR server,
production-ready clinical tool, or one-step installer. The standalone package
does not install or load its companion packages.

## Components

| Component | Role | Current manifest |
|---|---|---|
| [fhirviews](https://github.com/f-slg/fhirviews) | FHIR client and SQL on FHIR projections | CRAN 0.5.1 |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Construction, resources and identity graphs | initial public commit |
| [fhiretl](https://github.com/f-slg/fhiretl) | Transactional analytics ETL | initial public commit |
| [fhircore](https://github.com/f-slg/fhircore) | Shared version and identity contracts | pinned; metadata check |
| fhirstack | Versioned compatibility contract, diagnostics and integration | this package |

```mermaid
flowchart LR
  A[Tabular synthetic data] --> B[fhirbuild]
  B --> C[FHIR R4 NDJSON]
  C --> D[fhiretl]
  E[fhirviews] --> B
  E --> D
  D --> F[Typed analytics table]
  G[fhirstack manifest] -.-> E
  G -.-> B
  G -.-> D
  H[fhircore metadata pin] -.-> G
```

## Inspect and install deliberately

```r
# Development source; run only if you intend to install a new package.
remotes::install_github("f-slg/fhirstack")
library(fhirstack)

stack_manifest()
stack_status()                    # local installed DESCRIPTION only
stack_check()                     # baseline vs full-stack readiness
stack_install_plan()              # data, not execution
stack_install_plan(commands = TRUE) # explicit reviewable commands
```

The three-component development R4 baseline pins these exact artifacts:

- **fhirviews** version 0.5.1 from CRAN.
- **fhirbuild** 0.1.0.9000, commit
  `e844fce036fe97e4e27c83409303726e1787db97`.
- **fhiretl** 0.0.0.9000, commit
  `1b133866718fd2360b0523b0f95a341c8f176661`.

The baseline was selected from the initial public commits; the complete
cross-package gate is not claimed to have run until CI evidence is available.
Optional fhircore 0.0.0.9000 is pinned at `566d1e37f53fc86b8ea52c3c55ab63e4edc7099d` for metadata checks; the synthetic three-package demo does not yet use its contracts.
Future development branches are not part of this pinned profile.

Status checks read metadata without network access. A GitHub package must
have matching version, recorded owner/repository and exact RemoteSha.
A CRAN package matches on version alone. These checks do not establish
cryptographic source integrity or clinical compatibility. Newer releases
require a refreshed manifest and verification. Use a separate R library.

## Synthetic integration example

```r
stack_demo()       # plan only: no writes, database or network
```

After reviewing and installing the pinned companions, install the optional
CRAN packages DBI and RSQLite in that isolated library.

```r
stack_check(strict = TRUE)
stack_demo(run = TRUE)
```

The explicit run creates two synthetic Patient resources using fhirbuild,
writes temporary NDJSON, projects a typed ViewDefinition via fhiretl and
fhirviews into in-memory SQLite, and checks committed/unchanged snapshot
behavior. It cleans temporary output. No real data, credentials or server
writes are involved.

## Evidence and scope

Standalone CI checks the metadata and safety APIs on Linux, macOS and
Windows, plus R 4.1 on Linux. The separately triggered pinned integration
workflow checks four-package metadata and tests the three-package baseline and must pass before a
readiness claim. Results are evidence only once the jobs complete.
The manifest does not turn 143 constructor declarations into 143 fully
validated resources. R6, HL7 v2 mapping, industrial source adapters and
network delivery require separate tested gates in the appropriate companions.

HL7 FHIR is a standard of HL7 International. No official endorsement or
clinical certification is implied. MIT licensed.
Author: Ronald Fabricio Salas Guerrero · [ORCID](https://orcid.org/0000-0001-5077-1522)
