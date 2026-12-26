# Optional Dux handoff for public-health analysts (synthetic only)

Dux, described in the [official DuckDB preview announcement, 2026-12-16](https://duckdb.org/2026/12/16/dux-preview), is an optional desktop interface with SQL tools, DuckDB and an on-device conversational model for macOS and Windows. It is not an ETL connector, a FHIR server or a requirement of any R package. Linux CI cannot exercise that GUI. No Dux app or model was installed/downloaded; no AI query or health data transfer was performed. The accompanying small example's R/DuckDB handoff has now been verified in the independent aggregate step of [CI 51988657080](https://github.com/f-slg/fhirstack/actions/runs/51988657080), exact tested source `b1fc48a219598e3a74668410fb114f7a9e67ae0b`, R 4.6.2, DuckDB 2.0.1, DBI 1.4.0 and fhirviews 0.6.0. Both rows and .60/.75 ratios matched; the step passed before a separate benchmark failure. The Dux GUI remains untested.

## Example contract

Use fhirviews 0.6.0 exact source `364106e780db7719f5d8e84be09b21ceddd60be9` in an isolated R library, DBI, duckdb and jsonlite installed explicitly beforehand. The example constructs entirely fictional Immunization resources and uses a portable ViewDefinition to project only status and fictional site, then creates a CSV of site-level aggregates with independent synthetic cohort denominators. In a fuller approved pipeline fhiretl could map a synthetic source to NDJSON before this projection; this example does not claim execution with fhiretl. No actual person-level rows, reference IDs, dates of birth or resources are exported. Not-done is not administered; absence of a record remains unobserved, not confirmed absence of vaccination. The toy completion ratio is not an official immunization coverage indicator, and not a real geographic report. No PHI or production inputs are accepted.

From the repo root, with an empty local destination:

`Rscript tools/dux-demo/export.R /path/to/new-demo-directory`

The script wrote only `aggregate.csv`, `indicator-manifest.json`; its local DuckDB SQL equality/readback assertion passed. View the checked-in query `tools/dux-demo/inspect.sql` and expected values under the same contract.

## Optional Dux UI

On a supported desktop, open the officially distributed preview. Drag the generated synthetic `aggregate.csv` into the data-file conversation mode, or use the SQL editor / DuckDB terminal and execute the included SELECT after replacing the filename with the local file path. It is unnecessary to use chat or an external AI for the task. If Dux setup requests a local model, choose independently; we do not install/download one. Compare the SQL result to the manifest and expected site counts before using the visualization. The preview and Dux UI are untested here; use R/DuckDB CLI for a reproducible independent readback. Do not drag patient-level files, credentials or production exports into a preview app. Even local processing is not a clinical or legal privacy assurance; deploy governed aggregate-only access, access controls, disclosure review, and an independently reviewed indicator definition before actual use.
