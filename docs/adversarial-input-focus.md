# Focused input-boundary follow-up

This QA-only branch continues exact unified pins, no HAPI and no source
package edits. The prior 212 executed passes in run 51988562014 remain valid.
Do not rerun those tests. Focus only on unexecuted raw input ambiguity,
duplicates, NUL, invalid UTF-8, unknown resource type, known decimal control,
finite high precision and overflow, and same-shape drift checkpoint.
Every fixture is synthetic, no external services. The proven isolated
network namespace shell verifies no IPv4/IPv6 routes, loopback only and
distinct netns; unprivileged R rechecks identity. Parse whole script before
actual tests. No uploaded artifacts.

Generic parser behavior is not schema validation. A successful ETL commit
for duplicate JSON members, arbitrary unknown resource type or raw NUL
is an institutional input-policy GAP even if current contract is narrower.
An exact finite wire roundtrip and binary64 SQLite storage is expected,
not arbitrary precision: the manifest declares loss of lexical precision.
An overflow value should refuse rather than silently produce non-finite
or missing analytics values. The control verifies normal input and exact
raw lexical wire serialization. CI intentionally remains red if any
unresolved GAP/FAIL; do not report green or clinical conformance.
