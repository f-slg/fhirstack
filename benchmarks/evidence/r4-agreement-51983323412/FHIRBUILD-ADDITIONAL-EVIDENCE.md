# Additional independent fhirbuild construction probes

Static agreement join, not a rerun of the unified runtime.

Source: [actual fhirbuild modern resource construction coverage CSV](https://github.com/f-slg/fhirbuild/blob/4c40169016339cd39ced66c27105f6bdee27d4a3/docs/evidence/modern-resource-construction-coverage.csv), blob
`989f96a98b1e12279cae4b1059c045515bca935b`; tested commit
`b4ddedd32782cbaa8079dc42dbba6cf60932db70`,
[CI 51983465448 — SUCCESS](https://github.com/f-slg/fhirbuild/actions/runs/51983465448).
The source contains 776 actual concrete resource/release probes across
DSTU2 (94), STU3 (117), R4 (146), R4B (141), R5 (158), R6 snapshot (120).
It records structural ID-only probes (8 accepted, 12 rejected, 756
unsupported across all versions), explicit richer structural/negative
fixtures separately, and no clinical validation. These are probe outcomes,
not universal constructors.

R4 slice static check: 146 unique exact type names, 143 row + 3 special;
membership, categories and all 19/124 row declaration levels match
the previous unified agreement. Row ID-only graph probes: 32 accepted,
111 rejected graph (required fields; absence of a complete fixture is
not proof that the type is unsupported), 3 special separately. Structural
ID-only R4 probes: 2 accepted, 4 rejected, 140 unsupported. Special
evidence distinct: Binary opaque archive, Bundle offline collection preview,
Parameters no constructor explicit rejection on this tested build branch.

The two abstract types are absent from the concrete matrix and represented
as not-concrete in the joined CSV. Distinguish this independent fhirbuild
QA source from exact unified candidate fhirbuild `aaf806d2fed32e33661aeb9c75aa7b5ccb1df7a3`.
No additional runtime, clinical, or full all-release support claim; no
large test or artifact.
