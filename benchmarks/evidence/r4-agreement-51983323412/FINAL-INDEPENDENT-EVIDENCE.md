# Final independent R4 evidence join (26 December 2026)

This is a **static, source-specific join**, not a new integrated runtime,
benchmark or clinical validation. The original exact unified catalogue
agreement remains [CI 51983323412](https://github.com/f-slg/fhirstack/actions/runs/51983323412),
tested branch commit `b98d3ddfc7ceb9dc44d81d747e1568b9e6a0dd90`, and
148 resource rows. Later separate experiments are attached as evidence,
not merged into that tested runtime.

## Independent results

| Evidence lane | Observed result | Important limitation |
|---|---|---|
| Unified catalogue/declaration registry | 146 concrete = 143 ordinary + 3 special, 2 abstract; 19 verified declaration levels + 124 general | Declaration/catalogue and common-field registry agreement, not all clinical resources |
| HAPI base fixture union | 145/146 concrete types have at least one accepted fixture across four separate runs; Parameters has no accepted fixture | Original 130 accepted, 15 errors and 1 not validated remain visible; later alternative fixtures changed evidence, not universal conformance; accepted may include warnings |
| fhirbuild domain graph | 141/143 ordinary types accepted; 145/147 fixtures accepted; 53 types have at least one closed graph | 55 closed fixtures, 90 accepted with missing/external references; acceptance is not full reference resolution. ServiceRequest and Task rejected at unsupported contained-reference path. |
| fhiretl common-field R4 | 143 ordinary common-element mapping/projection/digest/replay passes; 3 explicit special routes passed and generic ETL/mapping rejected | Limited common elements, separate source commit, not clinical validation |
| fhiretl versioned preview | Patient=2 and Observation=2 per five release lanes (DSTU2, STU3, R4B, R5, R6 snapshot) | Scoped offline structural examples only; R6 snapshot explicitly experimental, not all-resource or conversion support |

HAPI exact [union CSV](https://github.com/f-slg/fhirviews/blob/cd70389c489a4380df4bee5de518f6e54106019f/docs/QA-R4-UNION-145-OF-146.csv)
combines [original run 51983010872](https://github.com/f-slg/fhirviews/actions/runs/51983010872)
(`1983e6d7eb3a9a0f4b6e83d27c541c81f57053d4`),
[alternatives 51983897685](https://github.com/f-slg/fhirviews/actions/runs/51983897685)
(`97f647119e92cc250e07fdf577d0953102d42875`),
[remaining ordinary fixtures 51984408825](https://github.com/f-slg/fhirviews/actions/runs/51984408825)
(`cafeb69e8dc9661808a35addf6a2aa52bd0bb246`) and
[TestScript regression 51984829256](https://github.com/f-slg/fhirviews/actions/runs/51984829256)
(`fc71aff9add956a361fd6721c3c03e2662092c38`).
145 accepted union types comprise 130 original + 4 + 10 + 1 alternative
acceptances; Parameters originally not validated and later error, not accepted.
No correction of fixture errors is treated as proof of universal validity.

fhirbuild [domain graph source CSV](https://github.com/f-slg/fhirbuild/blob/3408604f2dd2aabcb362f03edc247b467fd5d94d/docs/evidence/r4-domain-graph-types.csv),
tested code `69b219edd550fc701ae69f14a1665c571d9f52fe`,
[CI 51985124497](https://github.com/f-slg/fhirbuild/actions/runs/51985124497).
The two rejected ordinary graphs (ServiceRequest/Task) recorded
`contained[0].target[0].reference:unsupported`. This is distinct from the
earlier 776 structural ID-only probe matrix, not all-field/profile validation.

R4 fhiretl [source CSV](https://github.com/f-slg/fhiretl/blob/10d612863686b366b1339629f10be89c957b7810/docs/coverage/R4-ETL-OBSERVED-51983119195.csv),
tested code `c9cd9dd846fbae7e2110a38d4d47f779f98feb4f`; [CI 51983119195](https://github.com/f-slg/fhiretl/actions/runs/51983119195).
Additional release-specific structural previews:
[R4B/R5 CI 51984352544](https://github.com/f-slg/fhiretl/actions/runs/51984352544)
at `679a3a8a7926eb7d6f28bc66baafb3bd082eb6be`;
[DSTU2/STU3/R6 snapshot CI 51984841511](https://github.com/f-slg/fhiretl/actions/runs/51984841511)
at `6955f2da41edd56b2ed0c9def7f6827508d82a21`.
Both were verified successful; each release preview covered two Patient and
two Observation fixtures, field/status contracts, scoped replay, row/byte
bounds and rejection. No claims across all other types of those releases.

## Static validation performed

- Exact 146 unique concrete HAPI type set and exact 143 unique ordinary
  domain graph type set agree with unified catalogue.
- Original HAPI HTTP/outcome/error/warning records equal the prior
  independent matrix, every alternative accepted run corresponds to its
  accepted fixture, and the sole nonaccepted union type is Parameters.
- Each graph type's total equals accepted + rejected and accepted equals
  closed + accepted with missing/external references; all clinical
  validation flags remain not performed. Fixture/type totals verified.
- The 148-row JSON/CSV preserve abstract/special exclusions and
  distinguish all independent runtime source commits. No new tests
  were executed and no earlier negative outcome is erased.

See `final-independent-evidence-join.json` and `final-independent-evidence-join.csv`.
