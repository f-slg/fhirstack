# Canonical fhircdm: observed consolidated six-project R regression

[Actual CI 52031657764](https://github.com/f-slg/fhirstack/actions/runs/52031657764) passed both first-attempt jobs. Exact QA program 061493db0429ab00076b69b75eee38eb88f013ae. This is separate from the earlier successful family integration using the historical fhiromopflow namespace ([52023501230](https://github.com/f-slg/fhirstack/actions/runs/52023501230)); preserve that attribution. No main runtime change, no new package, no release/frozen artifacts/CRAN changes.

Both independent Linux R installations verified exact GitHub source owner/repo/RemoteSha and package namespace; fhiromopflow was not installed. Runtime execution was unprivileged in an isolated network namespace with no routes.

| Package | Exact development source in both lanes |
|---|---|
| fhirviews | 8c5f4805699398f66080965fe4de7cf87510d8de |
| fhircore | 429a67d2ad7d8d9bf42ba85bcd0937fdb763a607 |
| fhirbuild | 7e722bccce608be7ac301051a728b58601576bc0 |
| fhiretl | 1fc072e74ddd7363a2f4541864dc68d8540ebb32 |
| fhirstack | 49a8b7bcba9fc26609016301f005fbd18c50af87 |

Lane A, [job 160879374648](https://github.com/f-slg/fhirstack/actions/runs/52031657764/job/160879374648): fhircdm 0.0.3.9000 exact 26580cdb901b7dd0202eab2d31550e70a3788236. PCORnet export absent by design.

Lane B, [job 160879374389](https://github.com/f-slg/fhirstack/actions/runs/52031657764/job/160879374389): fhircdm 0.0.4.9000 exact 0a66fa65e572ab217c4df029e418a324745a6df1. Independent candidate with optional PCORnet DEMOGRAPHIC.

## Actual results in both lanes

- Shared R4 catalogue 148 entries (146 concrete, 143 ordinary) verified by exact reviewed fhircore/build interface; incorrect core revision refused. No full clinical model validation.
- Explicit canonical serial partition of seven fictional R4 resources, nine known closed references. Strict NDJSON input reproduces exact constructed object content, canonical LF and wire fingerprint; wrong prior lane and global duplicate rejected.
- SQLite snapshot Patient projection two rows committed and unchanged replayed, malformed replacement preserves existing rows/checkpoint.
- Six OMOP-CDM 5.4 table-shape previews, seven rows (two PERSON; one each VISIT_OCCURRENCE, MEASUREMENT, CONDITION_OCCURRENCE, PROCEDURE_OCCURRENCE, DRUG_EXPOSURE). Exact same-fixture Patient projection and explicit FK relationships; independent normalized ledger/table/manifest digests; reordered input stable; missing context refused without tables/manifest. Drug quantity is toy fixed-dose count, not clinical dose or inferred days of supply.
- The new package namespace retains the OMOP bounded contract; no old namespace fallback. No licensed vocabulary, actual OMOP database load, complete CDM DQD or clinical validation.

## Optional separate PCORnet lane

Actual 2-row 24-column DEMOGRAPHIC table preview using the two same fictional Patient objects via a caller-provided exact scope/pseudonym crosswalk and the explicit May 2025 PCORnet v7.0 worksheet SHA-256. Exact full date retained and year-only date remains missing, administrative gender not mapped to sex/gender identity. Reordered snapshot/crosswalk produces identical output. An explicitly supplied independent scope with the same source id yields a different pseudonym; missing scoped crosswalk, wrong schema hash and ambiguous crosswalk refused. No raw Patient id emitted in this preview; no inferred link or target identifier equivalence across OMOP and PCORnet. No actual production de-identification or complete PCORnet data-mart claim.

Observed PCORnet schema fingerprint: sha256:e07f08a48e2b018f01034258f94e9e4b5d61c4293ab53893321e2c3a5f5af218. Output fingerprint: sha256:4c70563518ba979dabb10557d9274dd10dfeb0445273de87ee78068760d685ef.

This small regression intentionally does not rerun prior 100k scale, full R4/R5 model imports, public terminology, persistent ledger, native builds, independent validator or cross-platform gates. Historical baselines and exact pins remain distinct. No package promotion or reliance on unreviewed dynamic SHA.
