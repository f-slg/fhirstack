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


## Explicit fhircore catalogue candidate (not the baseline)

The approved baseline continues to pin fhircore main `566d1e3`. The
candidate script uses the immutable **draft** fhircore commit
`efab263b806be621404039ac9ac277be4fe634db`; it is not automatically installed
or run. The candidate's [official model inventory R4 CI](https://github.com/f-slg/fhircore/actions/runs/51969831241)
observed archive SHA-256
`b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091`
and selected model manifest
`sha256:610c62e18e2a4b1fc332da171113c4a1556c9a64e3320711bc09bfb1e91a8245`.
Those are observed discovery hashes, not independent publisher attestations.
The candidate's [R-CMD-check](https://github.com/f-slg/fhircore/actions/runs/51969831232) is green; it remains a non-stable draft, not a production dependency.

In a **separate isolated R library** with the exact baseline fhirviews,
fhirbuild and fhiretl installed, deliberately install the candidate:
```r
remotes::install_github("f-slg/fhircore@efab263b806be621404039ac9ac277be4fe634db", upgrade = "never")
```
Supply an independently reviewed extraction of the official R4 package
`hl7.fhir.r4.core#4.0.1` containing flat `package.json` and
`StructureDefinition-*.json` files. Do not download arbitrary unvalidated
archives or extract paths, scripts, or links. The candidate provides a
bounded extraction audit script at that exact commit in
`tools/model_inventory.py`. The following command does not access a network:
```sh
FHIRSTACK_CORE_CANDIDATE=true Rscript benchmarks/core-candidate.R /path/to/reviewed/r4/package sha256:610c62e18e2a4b1fc332da171113c4a1556c9a64e3320711bc09bfb1e91a8245
```
The script explicitly gates R4 identity, verifies selected catalogue
fingerprint and counts (146 concrete, 143 row resources, 3 special),
checks the exact observed inventory set/categories, Patient membership and the two-patient graph's core identities,
and verifies SQLite extraction and replay. It never claims profile
validation or conformance, and it does not support R6. This opt-in integration
script is not executed by the stable baseline gate. The dedicated candidate PR
workflow is limited to the explicitly named institutional candidate branch and
R4 model retrieval with a byte-level observed archive SHA-256 check; no clinical
data or model archives are uploaded.
