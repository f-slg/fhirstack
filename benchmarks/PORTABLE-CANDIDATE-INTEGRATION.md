# Verified portable exact integrated candidate smoke — 2026-12-26

[CI 51998929043](https://github.com/f-slg/fhirstack/actions/runs/51998929043), exact test code `5021860192e03c0c28db169f8657e746eff9381f`, stack QA source da5d9a733d95c18d5ad5c1103467e1e98f0949ce. Both matrix jobs completed green at the exact recorded package RemoteSha metadata (fhirviews 0.6.0.9000 8c5f4805699398f66080965fe4de7cf87510d8de, fhircore 0.1.0 af19c2e66c9910ada47d05b273dc464cea5b518f, fhirbuild 0.3.0.9000 5d9c4b6a7c03db4170782bd53c7e37a344498c77, fhiretl 0.2.0.9001 b07a3085ea22d09f749ba41f4b1524056eaba839).

| Observed test | Windows x86_64 R4.6.2 UCRT, job160774308849 | macOS Darwin aarch64 R4.6.2, job160774308637 |
|---|---|---|
| Exact candidate pin install, R4/R5 official archive and local shared model manifest fingerprints | PASS | PASS |
| Strict reader positive/duplicate-field refusal, structural positive/unknown refusal | PASS | PASS |
| Exact DuckDB2.0.1 platform binary, local CSV/Parquet four preview resources, precise wire checks and replay | PASS | PASS |
| SQLite two synthetic Patient rows committed/replayed; malformed subsequent snapshot leaves prior table and checkpoint unchanged | PASS | PASS |
| Bounded Patient and Observation R4/R5 wire roundtrips, scope-rebase refusal | PASS | PASS |
| Native ADT/Rust runner | not requested/tested | not requested/tested |

No runtime clinical/external service calls, no patient data. This portable run does not assert Linux no-egress namespace or OS sandbox isolation. No full coverage, all-driver tests, performance benchmark, clinical validation, CRAN release check or publication was performed. The independent Linux integration with explicit native ADT remains [51996304241](https://github.com/f-slg/fhirstack/actions/runs/51996304241); do not extrapolate ADT support to these OSs. Candidate pins distinct from ordinary source release-chain. No artifacts or release/merge/main modification.
