# Exact R4 cross-package resource coverage agreement

This branch tests the **unified candidate** at fhirstack
`837dfc3b18241357a564b2faa5ee6713e6b00464`, not main, stable baselines or
every candidate branch. The exact pins were verified by
[unified synthetic CI 51981723895](https://github.com/f-slg/fhirstack/actions/runs/51981723895).

- fhirviews `672ada20e29a878cd34ea05a5efcc4d6674c1f09`
- fhircore `05c2a73b8d82678a2fbaabf9ca66baee63d4e351`
- fhirbuild `aaf806d2fed32e33661aeb9c75aa7b5ccb1df7a3`
- fhiretl `9b26861cccd4f8d8022851e7b53f5c5ad8290c42`

The gate compares actual installed fhircore R4 observed catalogue and
fhirbuild shared-model adapter catalogue (including category and abstract
flags), actual fhirviews/fhirbuild row declaration sets and levels, exact
fhiretl frozen common-element registry, and the independent fhirviews QA
matrix from commit `7ce8d49ed74cde99012b323e290e39cee03aa6e0`. The latter is
evidence from a **different tested source commit**
`852da6109691a8675ff011e00dcfef13ccafbfea` and
[CI 51982356761](https://github.com/f-slg/fhirviews/actions/runs/51982356761).
It is consumed as evidence of type/category agreement, not as proof that
the unified fhirviews binary executed those separate fixtures.
The preserved [QA matrix](https://github.com/f-slg/fhirviews/blob/7ce8d49ed74cde99012b323e290e39cee03aa6e0/docs/QA-R4-OBSERVED-51982356761.csv)
contains the independent per-type results.

Required exact sets: 146 concrete definitions = 143 row resources + 3
special payloads (Binary, Bundle, Parameters); 2 abstract definitions
(Resource, DomainResource). Verify 19 verified declaration levels and
124 general, shared exact membership, and 139 normalized HL7 fixture
reconstructions across 135 resource types plus eight synthetic-gap type
fixtures in previously observed QA. Confirm separate special API/row
exclusion and abstract row rejection evidence. Explicit negative checks
for missing declaration, special type in row registry, and differing
declaration levels must fail closed.

fhiretl's previous [common-element registry tests](https://github.com/f-slg/fhiretl/blob/9b26861cccd4f8d8022851e7b53f5c5ad8290c42/tests/testthat/test-r4-registry.R)
and [consolidated regression CI](https://github.com/f-slg/fhiretl/actions/runs/51979694027)
cover id/meta.versionId projection, local SQLite commit/checkpoint/replay
for ordinary types. We consume that registry; special/abstract entries
outside it do **not** establish special-payload ETL accept/reject behavior.
No duplicate per-type fixture generation, no new profile validation, no
HL7 v2/CDA conversion, server call, real data or large benchmark.

Output: bounded machine-readable JSON with every exact resource type,
category, declaration level, registry membership and scope of prior QA,
plus provenance URLs and negative tests. Validation failure aborts before
reporting PASS. No clinical claim; a declared type is not a valid instance.
