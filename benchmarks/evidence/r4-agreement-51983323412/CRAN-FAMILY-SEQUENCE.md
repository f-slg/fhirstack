# Proposed CRAN family release sequence — no submission authorized

A compact dependency-ordered release checklist, based on the separate
preflights observed December 26, 2026. These are candidate checks, not
acceptance, a release commitment or authorization to upload to CRAN.

| Order | Separate release candidate and evidence | Remaining gate |
|---|---|---|
| 1 | **fhirviews:** published 0.5.1, corrective 0.6.0 at `364106e780db7719f5d8e84be09b21ceddd60be9`. [Readiness audit](https://github.com/f-slg/fhirviews/blob/docs/ecosystem-readme-cran-readiness/docs/CRAN-READINESS-0.6.0.md), [corrective CI 51649719971](https://github.com/f-slg/fhirviews/actions/runs/51649719971). Four checks OK, R 4.1 had one optional duckdb-availability NOTE. | Prioritize CRAN correction request before **2027-01-14**; confirm exact correction archive, full checks and authorization. Keep PR49 expansion separate, no forced binary extensions. Any later expanded release needed by companions requires its own accepted, compatible version. |
| 2 | **fhircore:** proposed 0.1.0, [preflight notes](https://github.com/f-slg/fhircore/blob/preflight/cran-fhircore-0.1.0/cran-comments.md), [CI 51982520510](https://github.com/f-slg/fhircore/actions/runs/51982520510), tested `a93e04227ff6086804ff158f37e9ba713858b098). Four package checks 0 errors/0 warnings/1 expected New submission NOTE; separate name screen and 447 isolated fixtures. | Resolve independent manual/PDF tooling check (environment/setup blocker), final naming/trademark and rights clearance, exact final tarball and maintainer approval. Can prepare in parallel with fhirviews correction. |
| 3 | **fhirbuild:** proposed 0.2.0, [preflight notes](https://github.com/f-slg/fhirbuild/blob/release-preflight/0.2.0/CRAN-PREFLIGHT.md), [CI 51983836247](https://github.com/f-slg/fhirbuild/actions/runs/51983836247), tested `bccb2f098a7373959830ec9c2142cf2ea0dac35b). Linux R-release and R-devel offline --as-cran 0/0/0. | Requires published compatible fhircore and fhirviews APIs, final candidate selection, name/rights checks, remote incoming/final platform/manual checks. Later graph fixes are not in this preflight. |
| 4 | **fhiretl:** staged development 0.1.0.9000, [draft preflight PR #14](https://github.com/f-slg/fhiretl/pull/14), [CI 51982243122](https://github.com/f-slg/fhiretl/actions/runs/51982243122), tested `0c0c47d5cdce7e9d1dfbe0292087627bea5c737b`. Staged and CRAN fallback both 0 errors, 0 warnings, 1 development-version NOTE; fallback INFO fhirbuild unavailable. | Choose final ordinary release version; publish compatible dependencies, rerun final archive and checks, validate optional connectors and fallback, no GitHub-only mandatory dependencies. Later integration candidates require separate new preflight. |
| 5 | **fhirstack:** proposed 0.1.0, [preflight notes](https://github.com/f-slg/fhirstack/blob/699cf023ba1786daedeb73d8ea27b34297455ed5/cran-comments.md), [CI 51984245528](https://github.com/f-slg/fhirstack/actions/runs/51984245528), tested `5013268ae3bfcd1ac1ea2e885ef06b862ee6e1ee`. R-devel local --as-cran --no-manual 0/0/0; explicit two-Patient demo passed. | Wait for compatible published companions; replace development pins with verified release compatibility matrix, full-lane restore and final platform/manual/remote checks. No automatic GitHub install on load or CRAN tests. |

## Shared final checklist

1. Owner approves package name/branding/rights as applicable, maintainer
   details, authorship, version, exact source commit and archive SHA-256.
   Preserve complete dependency and license inventory. Do not imply HL7
   endorsement; confirm naming permission where applicable.
2. Dependencies are available from CRAN/Bioconductor or other specifically
   permitted repositories; no GitHub-only mandatory packages, no implicit
   downloads/installs at package load or examples/default tests. Test
   optional features with and without optional dependencies.
3. Freeze final exact package tarballs and compatible matrix, rerun
   `R CMD build` and `R CMD check --as-cran` on R-devel/release and
   relevant operating systems, manual/PDF and incoming checks, explain
   legitimate NOTES and resolve defects. No patient data, credentials,
   external clinical services or development artifacts in the tarballs.
4. Verify the exact **published** family versions together in an isolated
   environment with a reproducible dependency lock and separate synthetic
   integration/coverage tests. Do not equate prior candidate evidence with
   final release validation. Preserve individual clinical limitations.
5. Only after maintainer authorization and final checklist review, submit
   via the official CRAN process. No submission, winbuilder upload,
   release publication or merge was performed by this evidence.

Official sources: [CRAN repository policy](https://cran.r-project.org/web/packages/policies.html),
[submission checklist](https://cran.r-project.org/web/packages/submission_checklist.html),
[HL7 FHIR specification license](https://hl7.org/fhir/R4B/license.html).
