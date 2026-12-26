# Scale gates (synthetic only)

Run from the repository root in a fresh R session after installing the exact
companion versions shown in `fhirstack::stack_install_plan(commands=TRUE)`
and DBI/RSQLite. This is a development gate, not clinical certification.

```sh
Rscript benchmarks/stack-scale.R 1000 10000
FHIRSTACK_ALLOW_LARGE=true Rscript benchmarks/stack-scale.R 100000
```

The script uses a deterministic seed and fictional IDs without demographic
attributes; builds a Patient graph, writes NDJSON to a private temporary
directory, projects through the pinned fhiretl/fhirviews pipeline into a
local temporary SQLite database, reconciles counts and identity sets, rejects
duplicate graph identities, verifies checkpoint replay, and intentionally
fails a malformed replacement to verify previous state remains unchanged.
No server calls or production data. All temporary files are removed on exit.

The 1k and 10k cases run on pull requests. Manual 100k/1m cases require
an explicit flag and may exceed available memory/time: the current builder
materializes its graph. Do not extrapolate throughput or claim support for
these scales without observed successful logs. CI reports elapsed seconds
per stage and GNU time maximum RSS (KiB, process-level, not per-case).
The install step uses the network; benchmark execution itself does not.
Output is aggregate metrics only; no large artifacts or resources uploaded.
