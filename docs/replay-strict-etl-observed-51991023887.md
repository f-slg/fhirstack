# Independent strict ETL candidate replay: observed success

[CI 51991023887](https://github.com/f-slg/fhirstack/actions/runs/51991023887),
job 160749042753, tested exact SHA `a7c30efdf653d53cd6e3ec876988b1eae779513e`. All source pin metadata,
both parse/isolation gates, both lane exit codes zero. ETL run source
libraries: fhircore 0.1.0 a93e04227ff6086804ff158f37e9ba713858b098;
fhirbuild 0.2.0 5daf912fe55df48e7f20b7c8cda103540d83495c;
fhiretl 0.2.0 28c54a7c30345c650e18927e180d521fd59e1a1d;
fhirviews 0.6.0.9000 candidate 672ada20e29a878cd34ea05a5efcc4d6674c1f09.
Candidate views deliberately unchanged versus the original independent
failed boundary test. Stable CRAN lane is separate.

## Closing original six gaps

| Original gap | Old observation (run 51988951107) | New ETL behavior |
|---|---|---|
| Duplicate id | committed last id | input refusal; no tables/checkpoint |
| Duplicate resourceType | committed 0 rows | input refusal; no tables/checkpoint |
| Duplicate gender | committed female | input refusal; no tables/checkpoint |
| Duplicate nested decimal | committed 99.5 | input refusal; no tables/checkpoint |
| Unknown resourceType | committed 0 rows | input refusal; no tables/checkpoint |
| NUL suffix | committed valid prefix | input refusal; no tables/checkpoint |

The original failed-run evidence is preserved; all six exact synthetic
fixtures now refused before staging/checkpoint. 22 focused observed
results: 21 PASS, one OBSERVED (unchanged generic fhirviews parser accepts
duplicate id, direct view projection refuses, used only as compatibility
observation). No GAP/FAIL.

Additional positive and negative controls:
- Decoded escaped duplicate member, gzip duplicate, gzip NUL and invalid
  UTF-8/malformed/path string refused at input without checkpoint.
- Valid gzip and mixed known concrete resources projected as intended.
- Invalid replacement leaves existing managed table and checkpoint intact.
- Decimal wire fidelity: 12.50 and 9007199254740993.01 remain exact source
  serialization, SQLite REAL stores 12.5 and 9007199254740994.0 respectively,
  declared binary64 contract. Overflow 1e999 refuses transform cleanly.
- Same schema/rowcount tampering is refused at checkpoint; restored
  identical content replays as unchanged.

## Separate strict views lane
Exact new opt-in reader `48e607453a0512864ef0a8245976af014c448962`
installed into independent library and process, not inserted into ETL
candidate lane. Five independent grouped checks passed: three duplicate
forms, raw/gzip/escaped NUL, Unicode/high-precision lexical decimal wire,
generic compatibility/forward-release shape, explicit literal/file policy.
No arbitrary precision or FHIR profile validation claim.

Both processes used distinct new network namespace, only loopback, no
IPv4/IPv6 routes, nonroot and scrubbed environment. No external data after
dependency installation, no HAPI, no real PHI, no uploaded artifacts or
source package edits. No main/merge/release. This is independent targeted
regression evidence for the exact proposed chain, not full institutional
or clinical validation.
