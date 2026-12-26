# Mixed closed FHIR graph — observed development benchmark

Synthetic fixtures only. Exact baseline package pins: views `8c5f4805699398f66080965fe4de7cf87510d8de` (0.6.0.9000), core `af19c2e66c9910ada47d05b273dc464cea5b518f` (0.1.0), build `5d9c4b6a7c03db4170782bd53c7e37a344498c77` (0.3.0.9000), ETL `b07a3085ea22d09f749ba41f4b1524056eaba839` (0.2.0.9001), stack `da5d9a733d95c18d5ad5c1103467e1e98f0949ce` (0.1.0). All exact RemoteSha metadata verified. R 4.6.2 Ubuntu26 image 20261214.36.1. Runtime unprivileged in separate network namespace. No production data or remote services.

Each independent fictional family has Patient, Encounter, Observation, Immunization and DiagnosticReport with eight exact local references. The existing row mapping and graph APIs build chunks of 200 families (1,000 resources) and check identity/reference sets before writing NDJSON. Five independent typed ViewDefinitions read all chunks into five local SQLite tables; each checkpoint row count is the filtered resource count (resource counter is all input resources each time). Expected IDs/targets are checked independently and supplemented by SQL zero-orphan joins. For complete PASS, all five snapshots must replay unchanged, reject malformed replacement while preserving all committed rows/checkpoints, and reject a dangling graph. No clinical/profile/terminology validity inferred from graph closure.

## Observed runs

| Metric | 10k, [52011131736](https://github.com/f-slg/fhirstack/actions/runs/52011131736) | 100k, [52011475062](https://github.com/f-slg/fhirstack/actions/runs/52011475062) |
|---|---:|---:|
| Harness | 56062bccc26c8ef9797f0bbc622ae165b73841f1 | 03a9ceb70bdd3c45fcb9dd37661cabf78d5baaac (workflow-only continuation, same script) |
| Status | **PASS** | **Timed out, exit 124** |
| Resource graph stage | 10,000 | 100,000 (completed) |
| Family / closed reference stage | 2,000 / 16,000 | 20,000 / 160,000 (per-chunk graph checks completed) |
| Graph build seconds | 24.423 | 291.107 |
| Wire write seconds | 21.254 | 250.748 |
| NDJSON bytes | 2,202,000 | Not logged |
| Five ETL views, committed rows | 2,000 each; 10,000 total | 20,000 each; 100,000 total |
| Five ETL views seconds | 6.055 | 87.531 |
| Cumulative process RSS after graph/write (KiB) | 248,244 | 298,896 |
| Cumulative process RSS after ETL (KiB) | 258,736 | 378,952 |
| Independent integrity seconds | 1.441 | Not completed |
| Replay seconds | 4.694 | Not reached |
| Rollback and dangling reject | PASS | Not reached |
| Total measured in-R seconds | 58.497 | Not logged |
| Process wall seconds | 59.13 | 720s cap; not successful total |
| Final measured peak RSS, KiB | 261,216 process / 260,616 R | Not logged |

10k initial gate extrapolated 584.97s and 2,606,160 KiB for 100k. Original 480s limit skipped the larger run; explicit authorized continuation raised only the cap to 720s (12 min), live memory gate passed (14,759,528 KiB available). The 100k run completed graph construction/serialization and all five ETL views (~629.386s measured combined stages), then expired during independent integrity checks. The harness's anti-join expression `a.ref = 'Type/' || b.id` uses no indexed reference key and is a plausible non-sargable scaling bottleneck; query-plan evidence is not available from the timed-out run. Construction/serialization themselves consumed ~542s. Do not call 100k an end-to-end success; no extrapolated million result, no 1M run attempted, no retry. These measurements are not a controlled comparison against the older Patient-only workload or another product.

Future work: before another large run, benchmark indexed literal reference keys and verify query plan without weakening independent target checks; stream comparisons/chunk validation, preserve exact replay and rollback; separately measure immutable serialization and ETL scan phases. Do not modify stable release sources or promote this experiment. 
