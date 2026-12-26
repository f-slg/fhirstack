# Closed-family parallel graph QA — observed 52015461736

Status: **PASS**, one bounded Linux execution; not a released scheduler or a clinical-validation benchmark.

- [Exact QA run](https://github.com/f-slg/fhirstack/actions/runs/52015461736), job 160827361059, QA commit `b28a7947d0fa5883aca11907edacf9a2f4122bc7`.
- Original five-resource generator and build_chunk unchanged from [510f3007](https://github.com/f-slg/fhirstack/blob/510f300749230756078c5793be89b7d52779396e/benchmarks/mixed-graph-scale.R). This is graph construction, manifest, NDJSON write, and a small independent decimal-wire check per chunk, **not** the full mixed benchmark's ETL or SQL phase.
- Exact actual package metadata: fhirbuild 0.3.0.9000 `11549bb78e30a63043346b0c3baf1e825527ef5d`, fhircore 0.1.0 `af19c2e66c9910ada47d05b273dc464cea5b518f`, fhirviews 0.6.0.9000 `8c5f4805699398f66080965fe4de7cf87510d8de`. No runtime package edits.
- Ubuntu26 20261214.36.1, R4.6.2, four visible CPUs (allowed 0–3; cpu.max unavailable), single-threaded BLAS environment; deps staged before distinct unprivileged network namespace (UID1001, only lo, zero IPv4/6 routes). No real clinical data.
- Input is *explicitly* generated as 5 resources per synthetic family (Patient, Encounter, Observation, Immunization, DiagnosticReport), 8 local references. Every family is within one chunk of 200 rows (=1,000 resources). No inferred family join. Serial and parallel process identical partition membership/ordering, output files in distinct directories, same exact graph API and checks. One 1,000-resource serial warmup, then serial-first 10k and parallel-first 20k. Two fork workers only; no arbitrary unpartitioned graph, task scheduler or Windows support claim.

| Resources | Partitions | References | Byte count | Serial seconds | Parallel seconds | Speedup |
|---:|---:|---:|---:|---:|---:|---:|
|10,000|10|16,000|2,202,000|27.835|15.334|1.815×|
|20,000|20|32,000|4,404,000|60.434|29.483|2.050×|

Task CPU seconds (sum of measured own user+system across per-task code, not all scheduling work): serial 27.598 vs parallel 29.560 at 10k; serial 60.495 vs parallel 58.061 at 20k. Parent-only CPU in parallel 0.025/0.040 s. Cumulative process HWM (KiB): 10k serial parent 214384, parallel workers 174100/174244, parent 214384; 20k serial parent 228920, parallel workers 181804/181892, parent 214384 at that phase. These are individual process high-water values, **not** simultaneous aggregate RSS or proof of memory savings. Parent HWM carries over earlier phases. Do not extrapolate speedup (2.05x at 20k is single-run measurement, not proof of super-linear scaling), CPU, memory or uptime. No 100k/1M run, no external services. Timing includes graph+write+manifest+verification and per-chunk decimal probe online only in local process, excludes input generation and output directory setup; no ETL/transport.

## Exact parity evidence

Each graph manifest verifies exactly all intended local keys, eight edges per family, and target/resolved key equivalence, not merely row counts. Combined ordered keys and edges exactly equal, no duplicate resource key/edge. Per-partition NDJSON SHA256 and manifest SHA256 equal across modes; digest of ordered vector of these per-partition digests recorded (R serialized-vector hash, not raw concatenated stream checksum). Each chunk adds a tiny two-resource graph separately using decimal input string `72.00` and verifies lexical JSON `"value":72.00` with matching bundle digest. Original main fixture remains integer-valued; this is an independent supplemental precision control, not arbitrary decimal arithmetic proof.

| Resources | Ordered wire-digest vector SHA256 | Ordered manifest-digest vector SHA256 | Ordered decimal-control digest vector SHA256 |
|---:|---|---|---|
|10,000|b3517dd2d2429c78e051a75d70a84bbef3f53969c792fae27c487e436abe66bc|89bf6194d899c81dca3c048aa7040169b9e5b039283995c4ec63f029f9d66f59|1154c5d1c561d05019044eea6972900504d040e301ec65a5e43745eab8c4e5e3|
|20,000|aa74d451611b7b70f490fb2ce271324d6d60b18a763b332d6dafe60c57888579|a3b46b69d27b788922ea9ddebe19dabd9fd0932305d05d1d4914c8b8e1e2547f|3648f6fe939a148545ba5911433a959a5d06230487e464d5532c55ac55e36288|

Two actual negative controls: global duplicate Patient key across partitions refused before processing; Observation reference to existing Patient in another partition rejected by build_graph with fhirbuild_reference_error. It is not silently repaired or allowed as an external reference. Scope here is one generated dataset per plan; no across-job identity registry, general graph partitioner, inter-host scheduling, failure recovery, transactions, or government-scale production claim. For actual mixed graph deployment, define explicit reference closure and immutable identity namespace, define deterministic manifest checkpoints and an all-or-nothing publication barrier, test skew/worker failure and cross-partition references, and measure aggregate memory/IO under separate controlled benchmark. No clinical validity or release certification.
