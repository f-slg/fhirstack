# Complementary ETL and independent HAPI fixture evidence

A static, exact resource-type join of the already green five-package
agreement matrix with two subsequent **separate** green tests. No new
clinical fixture execution or unified stack claim.

- ETL [actual per-type matrix](https://github.com/f-slg/fhiretl/blob/10d612863686b366b1339629f10be89c957b7810/docs/coverage/R4-ETL-OBSERVED-51983119195.csv),
  tested commit `c9cd9dd846fbae7e2110a38d4d47f779f98feb4f`,
  [CI 51983119195](https://github.com/f-slg/fhiretl/actions/runs/51983119195).
  Exactly 143 ordinary type mapping declarations, common id/version
  projection, typed digest and replay passed. Three special payloads
  explicitly passed separate paths and were rejected by general mapping
  and ETL; 0 projected rows. Clinical validation not attempted. Abstract
  and unknown refusal were separate tests, not rows of the concrete CSV.
- HAPI [actual independent base fixture matrix](https://github.com/f-slg/fhirviews/blob/107401528423a260a5747b880e1107b20b1e6a88/docs/QA-R4-OFFLINE-OBSERVED-51983010872.csv),
  tested commit `1983e6d7eb3a9a0f4b6e83d27c541c81f57053d4`,
  [CI 51983010872](https://github.com/f-slg/fhirviews/actions/runs/51983010872).
  Exactly 146 concrete types: 130 fixture outcomes accepted by configured
  base validator, 15 with error, Parameters not validated. Accepted can
  include warnings. This is an independently tested fixture scope, not
  national-profile certification or universal validation, and not the
  exact unified candidate runtime.

Join checks: no duplicate type in either source, exact membership of
all 146 concrete types matches the 148-entry catalogue agreement (two
abstract rows have no concrete fixture record). ETL ordinary/special types
and declaration levels agree, generic/explicit paths, counts and replay
/observed hashes match the recorded scope. HAPI outcome totals are preserved
including errors and not validated; they are not treated as successful
types by fiat. The JSON keeps source links, precise tested commits, separate
evidence and counts; the CSV provides a concise flat per-type view.
