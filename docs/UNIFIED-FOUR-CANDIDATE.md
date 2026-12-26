# Unified four-package exact development candidate

A separate opt-in integration branch, not a release. Existing stable fhirstack manifest/demo are unchanged. It complements (does not replace) the previous candidate lanes and independent [Helios](https://helios.fhir.org/) server-focused interoperability experiment. This integration has no FHIR server or production data transport.

## Exact dependency pins

| Package | Version | Tested source SHA |
|---|---|---|
| fhirviews | 0.6.0.9000 | 672ada20e29a878cd34ea05a5efcc4d6674c1f09 |
| fhircore | 0.0.0.9000 | 05c2a73b8d82678a2fbaabf9ca66baee63d4e351 |
| fhirbuild | 0.2.0.9000 | aaf806d2fed32e33661aeb9c75aa7b5ccb1df7a3 |
| fhiretl | 0.1.0.9000 | 9b26861cccd4f8d8022851e7b53f5c5ad8290c42 |

Use an isolated development library. The CI lane verifies exact source checkouts and records installed metadata, checks API exports and upstream R4 row capabilities (19 verified / 124 general), obtains exact official model packages in setup using the pinned core's safe extractor. Neither the manifest nor demo installs anything; no network or real services inside the demo.

```r
library(fhirstack)
stack_unified_manifest()
stack_unified_check()                       # installed metadata only
stack_unified_demo()                        # plan only
stack_unified_check(strict=TRUE, capabilities=TRUE)
stack_unified_demo(run=TRUE, directory_r4="local/r4/package",
                  directory_r5="local/r5/package")
```

The exact pins are recorded DESCRIPTION provenance, not cryptographic proof of an installed binary. Checks use original shared APIs, not a copied schema/identity engine. Actual fixture scope: two synthetic Patients previewed from separate SQLite source and sink, exact IDs and code columns, reference candidate unresolved, no patient matching; R4/R5 Encounter class shapes and Observation.value[x] Attachment difference examined independently, not semantic conversion. Re-encoding id/code-only preview is explicit (no decimal or arbitrary wire-preservation claim); independent SHA of resulting NDJSON matches ETL checkpoint source digest. Replay remains unchanged, not appended. Engine pin mismatch, R5 unimplemented DBI preview and bounded field budget reject. Byte budget after driver fetch is not a driver/heap guarantee. Positive/negative institutional claims beyond this fixture remain unverified. No PHI, clinical/profile conformance, HAPI/network, automatic writes or releases. Rust/XML adapter smoke is separately verified in fhirbuild, not rerun in this small stack lane.
