# Independent adversarial regression QA (exact unified candidate)

Pinned source baseline fhirstack 837dfc3b18241357a564b2faa5ee6713e6b00464;
core 05c2a73b8d82678a2fbaabf9ca66baee63d4e351, build aaf806d2fed32e33661aeb9c75aa7b5ccb1df7a3,
etl 9b26861cccd4f8d8022851e7b53f5c5ad8290c42, views 672ada20e29a878cd34ea05a5efcc4d6674c1f09.
No new code in these packages; Git branch only. Dependencies installed
using same exact pins as original unified workflow, then R runs inside
network namespace with only loopback; no HAPI, real data, remote servers,
model archives, secrets or artifacts. Seed 20261226. Local memory SQLite
and temporary synthetic files only.

Named test categories: source-scope/id/history and contained reference
properties, invalid IDs/references, required/choice/unknown fields,
graph reference and duplicate-identity policy, lexical decimal/Unicode
wire roundtrip (not SQLite decimal precision), malformed/duplicate JSON,
unexpected path/URL interpretation, raw NUL/UTF-8, same-shape drift and
typed multiset replay, exact dependency pins, missing dependencies,
dry-run no SQL, field/document/batch/total UTF-8 byte budgets. Byte
budgets measure delivered payload, not heap. SQLite REAL remains binary64.

PASS = expected behavior or intentional refusal. OBSERVED = intentionally
broader generic parser behavior not claimed as schema validation. GAP =
stronger institutional ingestion boundary expectation violated; may be
scope limitation rather than regression. FAIL = other unmet assertion,
including wrong refusal phase. A red CI result with GAP/FAIL is retained,
never masked. No clinical/FHIR certification or production deployment.
