# Independent miniature public-health reproduction protocol

This is a **read-only synthetic external-lab protocol**, not an exported feature, installation service, production deployment, epidemiologic inference or security certification. No real data, identifiers, emails, credentials, live FHIR server, national profile assertion or clinical terminology lookup. Use the exact generated local fixture without substituting actual input. An independent team should record all red/skip/blocked results, not alter pins, warning policy or fixture until passing.

## Separate lanes — do not mix libraries

| Package | Development evidence (this fixture) | Ordinary prepared freeze (separate) |
|---|---|---|
| fhirviews | `8c5f4805699398f66080965fe4de7cf87510d8de` (0.6.0.9000 strict candidate, **not** PR49 promotion) | `364106e780db7719f5d8e84be09b21ceddd60be9` (corrective 0.6.0 prepared, not accepted/published on CRAN) |
| fhircore | `429a67d2ad7d8d9bf42ba85bcd0937fdb763a607` | `af19c2e66c9910ada47d05b273dc464cea5b518f` |
| fhirbuild | `7e722bccce608be7ac301051a728b58601576bc0` | `5daf912fe55df48e7f20b7c8cda103540d83495c` |
| fhiretl | `1fc072e74ddd7363a2f4541864dc68d8540ebb32` | `c64693403fb1b0ef24b8477452f0848738b9a37e` |
| fhirstack | `49a8b7bcba9fc26609016301f005fbd18c50af87` | `ff680e2f21cb4a786686018bcb8afc6644953da2` |

Development pins are the five R runtime components of [broad R4 strict ETL CI 52026692069](https://github.com/f-slg/fhirstack/actions/runs/52026692069), 143 tables/147 fixtures, not one clinical graph. That original six-project run also installed the former fhiromopflow package; the current miniature uses no CDM API, so it does not install or claim fhircdm coverage. [Six-project prior integration 52023501230](https://github.com/f-slg/fhirstack/actions/runs/52023501230) was separate. The stack's existing baseline gate retains its own old dev pin contract; do not change it to make this newer lane appear ready.

The ordinary lane is exactly the [separate immutable five-source freeze manifest](https://github.com/f-slg/fhircore/blob/qa/final-five-source-freeze-no-submission/docs/FINAL-FIVE-SOURCE-FREEZE.md), [CI 52006642444](https://github.com/f-slg/fhircore/actions/runs/52006642444), prepared but not released/submitted. Published fhirviews 0.5.1 is distinct; do not silently substitute it for corrective 0.6.0 or strict development. This script's `ordinary-check` uses the actual ordinary stack version/API gate and dry-run plan only, not the development surveillance graph. For the ordinary two-row local model demo see freeze CI and `fhirstack::stack_release_demo(run=TRUE, directory_r4=... , fhirviews_version="0.6.0")` using the verified official R4 StructureDefinition directory (manifest SHA256 `610c62e18e2a4b1fc332da171113c4a1556c9a64e3320711bc09bfb1e91a8245`); staging source and verification is in the linked freeze manifest. Neither branch nor this protocol is a CRAN submission.

## Reproduce with fresh libraries

Clone/check out this QA documentation branch/commit; from its root, use Linux with R, Git and `ip`/unshare tools. The recorded test runner uses OS network namespaces. No Windows/macOS portability claim for this harness. In an independent lab stage dependencies over an authorized connection **before** disconnecting; choose a new empty library for each lane.

```sh
export R_LIBS_USER="$(mktemp -d)"
export R_LIBS_SITE=""
Rscript --vanilla -e 'install.packages(c("remotes","DBI","RSQLite","digest","jsonlite","cli","httr2","rlang","V8","xml2"), dependencies=NA)'
```

Then in the same staged library (development lane):

```r
pins <- c(fhirviews="8c5f4805699398f66080965fe4de7cf87510d8de",
 fhircore="429a67d2ad7d8d9bf42ba85bcd0937fdb763a607",
 fhirbuild="7e722bccce608be7ac301051a728b58601576bc0",
 fhiretl="1fc072e74ddd7363a2f4541864dc68d8540ebb32",
 fhirstack="49a8b7bcba9fc26609016301f005fbd18c50af87")
for(p in names(pins)){
  remotes::install_github(paste0("f-slg/",p),ref=unname(pins[p]),
                          dependencies=NA,upgrade="never",build_vignettes=FALSE)
  stopifnot(identical(packageDescription(p)$RemoteSha,pins[[p]]))
}
```

Do not reuse an existing production library. The ordinary lane uses the exact ordinary column pins instead, in a different fresh library. Package dependencies are staged from the lab's approved R repository; record their exact installed versions and platform, not assume third-party dependencies are globally immutable.

Then run in a disconnected **unprivileged** namespace. This changes only the process namespace, not the computer's networking; never disable the host firewall, use a production account or run R as root.

```sh
host="$(readlink /proc/self/ns/net)"
uid="$(id -u)"; test "$uid" != 0
sudo unshare --net --fork -- runuser -u "$(id -un)" -- env -i \
 PATH="$PATH" HOME="$HOME" R_LIBS_USER="$R_LIBS_USER" R_LIBS_SITE="" \
 LANG=C.UTF-8 TZ=UTC QA_HOST_NS="$host" QA_UID="$uid" \
 Rscript --vanilla docs/reproduce-surveillance.R dev
```

For the ordinary metadata/API/dry-run check, replace `dev` with `ordinary-check` only after separate ordinary package installation. Do not relax the script's exact identity/namespace/source-hash gates on failure. If an isolated environment is unavailable, report not tested.

## Expected actual development checks and fixture origin

Source generator section copied verbatim from [fhiretl exact source 174c41f8](https://github.com/f-slg/fhiretl/blob/174c41f8fc84d1d39f9936d41e4bf85c83853313/tests/integration/hapi-surveillance.R), Git blob `923c131bd11a0eadb3d31e8fcb85ecd97bdef142`, section SHA256 `a75ee81c08251be2031006d2345da4ea91eff57569db5f875d1aeb7643dacb0a`. Exact fixed marker and source generator used in [official offline R4 closed graph run 52003213281](https://github.com/f-slg/fhircore/actions/runs/52003213281) under older engine pins. This protocol replays **only the generator**, no HAPI setup/transaction/API code.

Expected NDJSON raw SHA256 `66336e050b945eb366fc3ada5d85b349d1a6afffca1e664bef8f2164cf47ba2c`; 8 resources, 5 types, 8 exact local edges and unique identity keys, five managed SQLite projections, strict readback. Expected rows: 3 Patient, 1 Encounter, 1 Observation, 1 DiagnosticReport, 2 Immunization. First transaction committed; replay unchanged; source/content hash and exact checkpoint/run ID recorded. Cross-check local reference strings and date/status. Dangling graph target must explicitly refuse. Duplicate JSON member must refuse strict read and managed replacement; all five previous tables/checkpoints remain unchanged. No external server or database used.

One observation, encounter and report for one synthetic person: **not** confirmed cases, sensitivity or incidence. Three explicitly eligible fictional patients, one recorded completed vaccination, one explicit not-done/deferred, one no record. The illustrative fraction completed/eligible=1/3 is a fixture check, not population vaccination coverage, actual eligibility rule, absence of vaccination, schedule/series validity or vaccine effectiveness. Do not collapse explicit deferment and absence of record; no assumed clinical facts. CVX code 141 remains a literal fixture code, no vocabulary download or clinical classification.

The earlier official closed graph base validator observed 0 error/fatal, 12 warnings; missing code and dangling-reference negative controls each produced errors. Standalone resources with local references had unresolved-reference errors. Those are historical prior-engine outcomes, **not validation of the new runtime or national profiles**; this local reproduction does not execute a clinical validator. Do not hide prior warnings or failed attempts.

## Evidence to return to the maintainer

Record exact checkout commit and package RemoteSha/version rows, platform/R version, staging dependency versions, whether network namespace gate passed, source/fixture hash, table content hashes/row counts/run statuses, exact negative refusal and unchanged checkpoint checks, and logs/errors/exceptions. Save console output locally if desired. Never send real resource payloads, PHI, credentials, tokens, signed URLs, database handles or device details. Independent lab execution is voluntary; no contact/report sent on user behalf. Report the scope and any reproducible mismatch. Zero errors in this miniature are not a production or clinical readiness claim.

## Observed miniature reproduction

**PASS** [CI 52031947400](https://github.com/f-slg/fhirstack/actions/runs/52031947400), job160880282643, exact executable QA commit `d897700266816bdb199d968eea99b9c4aa662d9a`; the five development package pins and version metadata matched. Ubuntu runner Linux x86_64, R4.6.2 (2026-10-29), DBI1.4.0, RSQLite3.54.1, digest0.6.39, jsonlite2.1.0, cli3.6.6, V8 8.3.0. Exact original generator and NDJSON SHA256 matched; real graph/strict reader/SQLite APIs executed in verified nonroot distinct namespace with lo only and no routes. Actual 8 unique resources / 8 exact closed edges / 5 managed views.

Expected reference SHA256 for all five input sources (same original NDJSON):
`66336e050b945eb366fc3ada5d85b349d1a6afffca1e664bef8f2164cf47ba2c`.

| Managed projection | Rows | Observed content SHA256 | Observed run ID |
|---|---:|---|---|
| patient |3|`fefb1fdbef2ecc3ced3867e05c562eed06aa694e8a67a59ddb750cd020c83794`|`d2abef84d75edd76bd939c84c43d8f2183d640d69860db135fedd256a19aa496`|
| encounter |1|`d5ffb9f3b9df163eb76ff9e56125929b4a90a7e223926d8ed4fa55e8ba116c6e`|`cccce6e4dd1672fc4da47519c3592e1546ebcee4fa4edb2cc5b7cf91232030a0`|
| notification |1|`a6c6bedf0a01166594882e9d43aaa37ebded94103e20c19440845ec69033ae7a`|`96a8307d8527aa7a821f47cf083c1a822e2bb0c2af4a0bbef892d43d9758e9ad`|
| report |1|`0e6f97c47db81ae234e12eba80137f7066ff78e5b9d58007d0cf689362b41162`|`6dfdb8dc3f26e3c33a5ccf326ee54a8a14ce6575a4ac161618fc76831d482b94`|
| vaccination |2|`e1bee84362d389eca790872b9b45392b0c431be3173b96e4e8f10e8bbf8e0029`|`5404a8efd45ce438a02f21382170456392b3c9370dc70cd681162e4257cea204`|

All first results committed and repeat unchanged. Input and expected rows/reference equality are enforced by script. Compare content hashes to this known platform/version witness; record any differing external result for review. Run IDs are observed identifiers, not assumed universal across future platform/library/engine releases; the script demands exact same run ID and checkpoint on same-input replay in its own environment. Missing local graph reference refused, duplicate JSON member refused via strict reader and managed replacement rollback, all prior five checkpoints and table snapshots unchanged. No server transport, real health data or full clinical validation. Ordinary lane not rerun in this miniature; separate prior freeze evidence and `ordinary-check` instructions above remain distinct. No main change, tag, built bundle distribution or CRAN submission.
