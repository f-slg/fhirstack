# Partial observed adversarial audit, original unified pins

Runs [51987525517](https://github.com/f-slg/fhirstack/actions/runs/51987525517)
and [51987753503](https://github.com/f-slg/fhirstack/actions/runs/51987753503)
failed only at network verification harness before cases. The authorized
final retry [51988562014](https://github.com/f-slg/fhirstack/actions/runs/51988562014),
job 160741225702 tested exact SHA `e3a72a6e424ed3a5eecdae734fbbef5701a432a3`.
The shell proved distinct namespace inode, only loopback, no IPv4/IPv6
routes. R verified the inherited new namespace and nonroot uid in both
processes. Stack-only missing dependency and dry-run test passed.
No source code of any package changed; no real data or network egress.

## Actual executed cases: 212 pass, zero failed among executed cases

| Family | Count |
|---|---:|
| Scope/history properties | 80 |
| Invalid id refusals, core and views | 22 |
| ID length bound | 1 |
| Unknown core resource and duplicate object field | 2 |
| Malformed source scope | 6 |
| Contained references contextual scopes | 20 |
| Malformed reference syntax | 8 |
| Mapping unknown type/field, missing required, choice collision | 4 |
| Graph local and closed missing | 24 |
| Graph duplicate identity, closed external, allowed external unresolved | 3 |
| Lexical decimal and Unicode exact roundtrip/hash | 30 |
| Malformed JSON refusals | 12 |
| **Total** | **212** |

One locale warning from the Unicode parsing path appeared despite exact
serialized byte parity. It is retained as a portability follow-up.

**CI red, incomplete audit:** top-level R script parsed and executed through
the 212 cases then a harness syntax error, `unexpected 'else' in "else"`,
at the duplicate JSON probe (a top-level unbraced if followed by newline
else). This is a test harness error, not proven package regression. No
duplicate raw JSON parser or ETL/NUL probe executed. No new retry after the
authorized final harness attempt. The remaining 19 named tests are NOT RUN:
duplicate JSON parser, five literal input refusals, local-path JSON string,
URL filename, six institutional ingestion gap probes (duplicate id/type/
gender, unknown resource, NUL suffix and invalid UTF-8), typed SQLite drift
and replay, two dry-run cases, wrong engine pin, UTF-8 byte limits. The
separate stack-only preflight was verified. Existing earlier package
evidence is not superseded, but cannot be attributed to these unrun tests.

Read-only concern: fhiretl exact
[`R/etl.R` preflight](https://github.com/f-slg/fhiretl/blob/9b26861cccd4f8d8022851e7b53f5c5ad8290c42/R/etl.R)
uses readLines with warn=FALSE, a resource type lexical regex and
jsonlite parsing without explicit recursive duplicate-key rejection.
fhirviews exact [generic parser](https://github.com/f-slg/fhirviews/blob/672ada20e29a878cd34ea05a5efcc4d6674c1f09/R/recursos.R)
is intentionally not a schema validator. These are static observations
and risks to test; this failed harness does not demonstrate their behavior.
No full institutional or clinical conformance claim.
