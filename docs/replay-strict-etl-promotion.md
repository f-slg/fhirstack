# Independent replay before strict ETL promotion
This is a separate CI-only branch, no edits to runtime packages or main.
Replays the original focus fixtures from [51988951107](https://github.com/f-slg/fhirstack/actions/runs/51988951107) against exact proposed core 0.1.0 a93e042, build 0.2.0 5daf912, ETL 0.2.0 28c54a7c30345c650e18927e180d521fd59e1a1d,
and unchanged PR49 fhirviews 672ada20e29a878cd34ea05a5efcc4d6674c1f09.
Candidate views is selected for apples-to-apples English API/lexical
comparison; stable release CI is separate, not claimed here.

All previous six gap probes must fail phase input with no destination or
checkpoint: duplicate id, resourceType, gender, nested decimal; unknown
resourceType; raw NUL suffix. Also countertests invalid UTF8, malformed
literal, gzip duplicate/NUL, escaped duplicate member, valid mixed known
resource, valid gzip, pre-existing checkpoint unchanged on invalid
replacement, exact wire decimal controls and explicitly inexact SQLite REAL,
overflow refusal and same-shape drift. No 212-case or HAPI re-run.

A different process/library loads fhirviews strict opt-in exact
48e607453a0512864ef0a8245976af014c448962, verifying duplicate/NUL/UTF-8 source,
escape handling, explicit input modes, wire lexical decimal and generic
compatibility. This strict API is not silently inserted in the ETL lane.
Both source pins asserted at execution. Packages installed first; the test
phases run in proven isolated network namespaces, only lo and no routes,
nonroot, minimal environment. No artifacts, real records, remote servers,
clinical certification, source changes, merge or release.
