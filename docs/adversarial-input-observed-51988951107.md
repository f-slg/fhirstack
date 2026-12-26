# Observed focused input-boundary regressions (exact unified pins)

[CI 51988951107](https://github.com/f-slg/fhirstack/actions/runs/51988951107),
job 160742463037, exact tested SHA `ba5dd94595720fe5bf260349b45af370a338c6ee`. Whole-file parse succeeded,
network namespace inode distinct, only loopback, IPv4/IPv6 routes absent,
unprivileged R identity verified. All 16 probes ran:
**9 PASS, 1 OBSERVED, 6 GAP**. CI red due to the six intentionally failing
institutional boundary expectations, not a harness failure.

| Probe | Actual behavior | Judgment |
|---|---|---|
| Duplicate id JSON members | Committed 1 row; id `last` (source also had `first`) | GAP |
| Duplicate resourceType | Committed, 1 source resource, 0 projected rows | GAP |
| Duplicate gender | Committed 1 row; gender `female` (source also had male) | GAP |
| Duplicate nested decimal | Committed value 99.5 (source also had 12.50) | GAP |
| Unknown type `NotFHIR` | Committed, 1 source resource, 0 rows | GAP |
| Valid JSON followed by raw NUL + junk | Committed one patient row, suffix not rejected | GAP |
| Generic fhirviews duplicate id | Generic parser accepted, direct view projection refused | OBSERVED, not a schema validation promise |
| Valid control, malformed JSON, JSON path string, raw mid-line NUL, invalid UTF-8 | Control committed; four invalid inputs refused cleanly | PASS |
| Decimal 12.50 | Exact wire, SQLite REAL 12.5, binary64 contract declared | PASS for declared precision boundary |
| Decimal 9007199254740993.01 | Exact wire, SQLite REAL 9007199254740994.0, binary64 contract declared | PASS for declared precision boundary, not exact storage |
| Decimal 1e999 | Exact wire; transform refused, no destination | PASS |
| SQLite same-shape changed row | Refused at checkpoint; restoring data returns unchanged replay | PASS |

These are real observed results of the exact pinned package paths, not
deductions from static source. Reproduction fixture source is
[`tests/adversarial-input-focus.R`](../tests/adversarial-input-focus.R).
All data were synthetic. No remote endpoint, real PHI or network egress.
The CSV records exact observed result lines (only fixed synthetic fields).

Recommended priority corrections in the ETL ingestion boundary:
1. Reject duplicate member names recursively (including nested objects and
array elements) before projection; never prefer an arbitrary first/last member.
2. Reject raw NUL anywhere in bounded plain/gzip NDJSON input before
text parsing; don't rely on a suppressed readLines warning. Retain raw
wire fingerprint and report failure with sanitized line/file position.
3. Use explicit, versioned concrete resource inventory; reject unknown
resource types, while distinguishing known but nonmatching types in a
resource-specific projection. Preserve documented no-Bundle input rule.
4. Retain the precision contract: exact decimal lexical wire is distinct
from binary64 analytics. If exact decimal storage is needed, use an
explicit representational contract, not silent conversion. Current overflow
refusal and same-shape drift/refusal require regression tests to stay green.

No package patches were made in this QA branch. The prior 212 executed
passes remain separately recorded; 6 gaps here are not universal
clinical conformance failures. Broader government readiness remains
conditional on corrections, negative tests and new exact-pin integration.
