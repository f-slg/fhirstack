# Recent exact six-project synthetic integration — observed green

[CI 52023501230](https://github.com/f-slg/fhirstack/actions/runs/52023501230), job 160853069365, exact installed stack `49a8b7bcba9fc26609016301f005fbd18c50af87`. All six actual recorded RemoteSha/RemoteUsername/RemoteRepo verified. First attempt [52023229383](https://github.com/f-slg/fhirstack/actions/runs/52023229383) installed the exact pins and passed both model manifests but refused test-only partition labels with underscores (the API only accepts bounded ASCII letters/digits/dot/hyphen); one harness-only correction used hyphens. No runtime gate weakened.

| Exact runtime | Version | Commit |
|---|---|---|
| fhirviews | 0.6.0.9000 | 8c5f4805699398f66080965fe4de7cf87510d8de |
| fhircore | 0.1.0.9000 | 429a67d2ad7d8d9bf42ba85bcd0937fdb763a607 |
| fhirbuild | 0.3.0.9000 | 7e722bccce608be7ac301051a728b58601576bc0 |
| fhiretl | 0.2.0.9001 | 1fc072e74ddd7363a2f4541864dc68d8540ebb32 |
| fhirstack | 0.1.0.9000 | 49a8b7bcba9fc26609016301f005fbd18c50af87 |
| fhiromopflow | 0.0.3.9000 | 70b9ad548009a273655557c5a59cdcc12c16075d |

Stack runtime lane code identical to `b160a78a52ad41d73eb1a1390af7f4d15ee8e3c4` (harness-only label correction). Original stack phase2 default and v2 LF canonical contract preserved; explicit `engine_lane="public-r4-persistent"` chooses only the exact newer four engine pins. Unknown lane and selecting recent pins in the old default lane refuse. No dynamic pin acceptance.

## Deliberate exact build compatibility gate

fhirbuild 061667b gate admitted core445b but not new core429a; instead of bypassing it, separate [candidate core pin](https://github.com/f-slg/fhirbuild/tree/7e722bccce608be7ac301051a728b58601576bc0) added this one reviewed exact core SHA with new public terminology API export/signature check. Direct [CI52022656023](https://github.com/f-slg/fhirbuild/actions/runs/52022656023) job160850359619 tested actual new429a and previous445b in separate exact libraries: R4/R5 model fingerprints and positive Patient/unknown-field refusal, mismatched installed pin refusal, wrong model fingerprint and stable release default refusal. New core actual selected public memberships passed. Old release mode, old exact pins, generic datatype gates unchanged. No native QA invocation.

## Integrated observed bounded scope

- Official R4 4.0.1 and R5 5.0.0 core archive SHA locked to b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091 and 74b27cd1bfce9e80eaceac431edf230b0945a443564fbf5512f82e5fa50a80d4; exact local model manifests and explicit newer core/build adapter verified. Positive R4 Patient subset and unknown field refusal.
- Canonical partition v2, two explicitly independent partitions: six-resource fictional Patient/Encounter/Observation/Condition/Procedure/MedicationAdministration family and isolated additional Patient. Seven exact identities/nine closed ordinary literal references; strict direct NDJSON parsing matches all canonical fixture objects (integer Observation quantity and fixed-dose count preserved). Serial and explicit two-worker Linux outputs/manifest identical; old lane and global duplicate fail closed. No inferred partitioning or hidden cross-partition refs.
- Actual official **public** R4 selected two complete flat CodeSystems and their two immutable whole-system ValueSets, explicit business version 4.0.1, original/projected provenance ledger: Patient administrative-gender and Encounter status members, invalid-code negative. Toy lab/unit explicit code/version/member/map remains separate. Synthetic-toy OperationOutcome provenance, quarantine and stale-byte tamper gate, no validator execution or clinical certification claimed.
- Read-only local R4 DBI Patient preview exactly matches fixture; separate R5 structural local Patient preview exact model, identical replay and wrong-core-pin refusal. Local mixed NDJSON SQLite Patient projection two rows, exact source IDs, repeated unchanged and malformed duplicate-key replacement preserves prior table/checkpoint.
- Separate lower-case minimal Patient revision identity in same explicit synthetic source scope, not same patient as uppercase OMOP graph fixture. Private Linux owned persistent SQLite ledger API, 2 accepted events/1 key, reopened exact checkpoint, identical replay, stale checkpoint and sequence gap quarantined, staged write fault rolls back exact persisted checkpoint, hardlink refused then exact reopen after alias removal. Metadata hashes only, no raw payload storage, production CDC/multiwriter/power-loss guarantees not established.
- Six synthetic OMOP CDM table shapes, seven rows: two PERSON, one each VISIT_OCCURRENCE, MEASUREMENT, CONDITION_OCCURRENCE, PROCEDURE_OCCURRENCE, DRUG_EXPOSURE. Exact local person/visit foreign keys, same source ID set as ETL Patient projection, reordered canonical identity/tables/manifest, independent tables/normalized ledger/manifest hashes, dangling medication context rejected entire preview. Drug product is synthetic custom concept, quantity exact positive integer fixed-unit count=1, days_supply unknown, no clinical dose/prescription/dispensing inference, real licensed terminology/CDM/DQD or research-ready database.

All execution local synthetic, unprivileged verified no-egress Linux namespace after dependency/model staging. No heavy workload, no native runner, no arbitrary PHI or licensed clinical vocabulary, no institutional certification. The earlier six-project Phase2 pin set, portable LF proof and immutable stable five-source freeze remain separate evidence. No main, release, tag, CRAN submission or actual production changes.
