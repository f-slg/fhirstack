# Indexed mixed graph diagnostic and verified 100k rerun

**Observed success** [CI 52013735691](https://github.com/f-slg/fhirstack/actions/runs/52013735691), job 160821864239, exact QA commit `510f300749230756078c5793be89b7d52779396e`. Synthetic-only development quality experiment, not a stable release or clinical validation. Original [10k pass / 100k timeout](MIXED-GRAPH-SCALE-OBSERVED.md) remains unchanged as evidence. The first indexed diagnostic [52013341757](https://github.com/f-slg/fhirstack/actions/runs/52013341757) successfully exercised indexed 10k but lost the old-comparison flag through the privilege-drop helper; it did not run the full diagnostic or second scale. One explicit narrow setup fix preserved the flag and required its presence, after which the following actual tests completed.

## Controlled test of query-plan bottleneck

Same exact package pins, generated data, 2,000 families and 10,000 mixed R4 resources with 16,000 reference edges. Linux R4.6.2 Ubuntu26 image 20261214.36.1, unprivileged separate network namespace. Existing graph/ETL APIs unchanged. All eight old SQL anti-joins explicitly showed `SCAN a | SCAN b LEFT-JOIN` in EXPLAIN QUERY PLAN. New QA-only temporary literal key tables use exact `Type/id` as primary key, verify destination counts, and query equality; all eight showed `SCAN a | SEARCH b USING PRIMARY KEY (full_key=?) LEFT-JOIN`. Both zero-orphan results matched. An isolated deliberate-orphan probe for each unique target Patient, Encounter, Observation yielded exactly 1 for both old and new SQL.

| Same 10k fixture | Observed elapsed |
|---|---:|
| Old eight SQL joins | 1.188 s |
| Indexed literal key table build + eight joins | 0.010 s |
| Full independent integrity phase (both methods + negative probes, R checks) | 1.209 s |

About 119× for this isolated SQL verification step, including indexed-key preparation. Not a benchmark of FHIR runtime engine/general database throughput. The old anti-join was non-sargable; this directly confirms why it scaled poorly. No gate removed or downgraded.

## Full indexed 100k result

The resource gate based on prior measured 100k graph/build/ETL stages and actual 10k indexed integrity/replay estimated 709.63s and conservative RSS 2,610,000 KiB vs available 14,971,516 KiB, allowing one attempt under 900s. No 1M experiment scheduled.

| Metric | 10k controlled diagnostic | 100k indexed rerun |
|---|---:|---:|
| Status | PASS | PASS |
| Independent five-resource families | 2,000 | 20,000 |
| Patient / Encounter / Observation / Immunization / DiagnosticReport | 2,000 each | 20,000 each |
| Graph / projected / checkpoint row total | 10,000 each | 100,000 each |
| Exact closed reference edges | 16,000 | 160,000 |
| NDJSON bytes | 2,202,000 | 22,020,000 |
| Build seconds | 21.637 | 218.695 |
| Write seconds | 18.751 | 190.983 |
| Five ETL views seconds | 5.615 | 58.661 |
| Independent integrity seconds | 1.209 (includes old query and controls) | 0.120 (indexed only) |
| Indexed keys + joins seconds | 0.010 | 0.046 |
| Replay seconds | 4.348 | 46.259 |
| Total in-R seconds | 52.182 | 515.564 |
| Wall time | 52.87 s | 516.23 s |
| /usr/bin/time max RSS KiB | 261,796 | 421,008 |

100k stage cumulative RSS read: graph/write 368,488 KiB; ETL 418,772 KiB; integrity 421,376 KiB (later final process /usr/bin/time value 421,008 KiB; report observed values rather than infer a single exact memory trajectory). All five SQLite projections 20,000 rows each; exact keys and edge targets reconciled. All eight independent SQL key joins zero orphan with indexed plans; first committed tables and checkpoints exact unchanged on replay; duplicate-member malformed replacement refused and prior tables/checkpoints unchanged for all five; dangling graph refused. Not a database with actual clinical constraints, not a full FHIR profile/terminology validator and not production performance.

The prior 100k attempt ended at 720s, despite completing graph and all five ETL projections; no integrity/replay/rollback PASS asserted for that attempt. This indexed rerun is the first fully verified 100k mixed-resource result. Different runner instances and times prevent attributing all end-to-end elapsed differences to this single index strategy. Construction and serialization ~410s are the dominant costs in this completed mixed workload; next performance work should profile those stages without weakening correctness. No claim comparing old Patient-only workload, Helios or competing products. No million run, no changes to package runtime, main, frozen source, CRAN, or release.
