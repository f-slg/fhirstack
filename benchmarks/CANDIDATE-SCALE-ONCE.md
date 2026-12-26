# Verified latest integrated development candidate synthetic 10k/100k scale

[CI 52002622687](https://github.com/f-slg/fhirstack/actions/runs/52002622687), exact test code `2817671297dbf2bedfc75b2a58457bb3946ed457`, source stack QA da5d9a733d95c18d5ad5c1103467e1e98f0949ce. R 4.6.2, Ubuntu 26 runner image 20261214.36.1, x86_64, 4 CPU available, 16,365,584 KiB available total memory reported by system. Thread environment OMP/OPENBLAS/MKL limited to one; no CPU affinity pinned. Fresh process per size; unprivileged no-egress network namespace verified.

Exact installed candidate Git SHA metadata: fhirviews 0.6.0.9000 8c5f4805699398f66080965fe4de7cf87510d8de; fhircore 0.1.0 af19c2e66c9910ada47d05b273dc464cea5b518f; fhirbuild 0.3.0.9000 5d9c4b6a7c03db4170782bd53c7e37a344498c77; fhiretl 0.2.0.9001 b07a3085ea22d09f749ba41f4b1524056eaba839.

| Size | Input = graph identities = extracted rows = checkpoint resources/rows | NDJSON bytes | Build sec | Write sec | ETL sec | Unchanged replay sec | In-R total sec | Whole process wall sec | Peak RSS KiB |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 10k | 10,000 | 540,000 | 6.316 | 4.838 | 1.007 | 0.747 | 13.165 | 13.81 | 259,120 |
| 100k | 100,000 | 5,400,000 | 61.783 | 49.184 | 9.644 | 7.674 | 129.083 | 129.74 | 705,452 |

Both PASS with exact set equality and no duplicate identities; initial committed SQLite snapshot and unchanged repeat (same run ID), duplicate same-source and cross-source rejection; malformed replacement and malformed duplicate-member snapshot after otherwise valid row preserve the **entire** checkpoint and table exactly. The 10k resource gate passed; one bounded 100k process executed successfully. Seed 20261226, batch1000. Source data entirely fictional, no remote writes or model/server operations.

The initial smoke [52001903562](https://github.com/f-slg/fhirstack/actions/runs/52001903562) stopped at an inherited language-sensitive duplicate error assertion; it emitted no benchmark measurements. Exact upstream branch code and translation table confirmed the typed duplicate error is fhirviews_error_mapeo, destination id, row 2, and the English message is “Each row must produce a unique, non-empty id.” One narrow retry corrected only this localized predicate while retaining the typed row/field gate; both sizes then observed that exact condition and passed. No identity check weakened.

## Limits

Same seed, Patient id-only local NDJSON/SQLite fixture and batch size as earlier stable baseline [51971094998](https://github.com/f-slg/fhirstack/actions/runs/51971094998), but different exact package versions, separate runner and additional strict rollback assertion. No controlled cross-run speedup or large institutional throughput claim, clinical validation, full profile support, all systems, or production workload. 100k synthetic Patient rows, not 100k clinical records. No million-row run, no repeated large benchmark, no artifact or cache upload, no merge/main/CRAN release modification.

## Original resource gate and design

# Integrated candidate synthetic size gate

Same seeded fictional Patient ID fixture, same 1000-record batches, same local SQLite NDJSON round-trip as earlier [stable baseline 100k](https://github.com/f-slg/fhirstack/actions/runs/51971094998). Here the latest exact integrated development family is installed: fhirviews 8c5f4805699398f66080965fe4de7cf87510d8de, fhircore af19c2e66c9910ada47d05b273dc464cea5b518f, fhirbuild 5d9c4b6a7c03db4170782bd53c7e37a344498c77, fhiretl b07a3085ea22d09f749ba41f4b1524056eaba839, and stack QA code from da5d9a7. Exact recorded Git metadata required; fresh process per size and exact reconciliation. Additional strict duplicate-property rejection after one valid line must preserve committed table/checkpoint exactly; total time includes added negative check unlike old fixture. No comparable speedup claim across separate runners and versions.

One 10k smoke in unprivileged no-egress namespace, peak RSS and wall time measured per process with GNU time. If 10k completes in <=60s, <=700 MiB RSS, attempt 100k once, timeout 600s. Gate exceeded means 100k not attempted; timeout means no claimed completed 100k. No million-row run, model archive, Rust, external FHIR service, real patient data, artifact/caches, or default package test. This is only synthetic local scale QA, not clinical validation or production performance. Original proposed status: pending CI.
