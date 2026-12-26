# Phase 2 six-project exact synthetic integration — observed green

[CI 52016386078](https://github.com/f-slg/fhirstack/actions/runs/52016386078), job 160830299640, exact QA commit `d10c849744ff37bdb020b77719415910ccf7aeb3`, **success first attempt**. Linux R release runner, package/official model staging before isolation; execution as unprivileged user in separate network namespace, loopback only/no IPv4 or IPv6 routes. No real health data, no service writes, no clinical claims.

| Exact runtime package | Version | Commit |
|---|---|---|
| fhirviews | 0.6.0.9000 | 8c5f4805699398f66080965fe4de7cf87510d8de |
| fhircore | 0.1.0.9000 | 445b4055b0412a659acb28b5ea611d4a5f8111d2 |
| fhirbuild | 0.3.0.9000 | 061667b193224362cc84d54461fe465e9e81d385 |
| fhiretl | 0.2.0.9001 | 578397be5cc9244f49a06e347573ab5b06a74740 |
| fhirstack | 0.1.0 | da5d9a733d95c18d5ad5c1103467e1e98f0949ce |
| fhiromopflow | 0.0.2.9000 | 67a122f9753efb798089138c65e3c6e3570b196f |

All installed RemoteSha/RemoteUsername/RemoteRepo checked before use; required exports explicit. fhirstack existing baseline diagnostics/dry-run remain baseline-specific; independent QA-only exact pin gate, not an automatic new default manifest.

## Actual bounded gates

- Exact official R4 4.0.1 archive SHA `b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091`, R5 5.0.0 archive SHA `74b27cd1bfce9e80eaceac431edf230b0945a443564fbf5512f82e5fa50a80d4`. Extracted model manifest hashes independently checked and explicit new core adapter accepted; R4 Patient structural positive, unknown field refused.
- One fictional closed five-resource graph from explicit table mappings (Patient, Encounter, Observation, Condition and Procedure): five unique resource keys, seven local edges. Exact direct NDJSON strict reader recovered canonical objects identical to fhiromopflow event fixture including integer quantity; no field removal or case normalization.
- Six local toy terminology artifacts: versioned code/unit membership and explicit target mapping, nonmember refusal; external unit version supplied explicitly, never inferred from Quantity. Locally authored **synthetic-toy** raw outcome/manifest binds actual input/model/config/outcome. Positive no reported errors/closed graph, nonmember quarantine, stale-byte tamper refusal. Execution_verified and clinical_validation remain FALSE. The independently verified actual official Validator workflow [52011907950](https://github.com/f-slg/fhircore/actions/runs/52011907950) remains separate, not reenacted here.
- Same fictional uppercase Patient identity through read-only DBI R4 strict exact preview, independent R5 structural one-row preview and identical replay/manifest model fingerprint, incorrect core SHA refusal. R4 snapshot from strict NDJSON yielded one matching local SQLite Patient row, committed and replay unchanged; malformed duplicate-member input refused preserving prior row/checkpoint.
- Separate minimal Patient revision ledger requires lowercase `demo-` while OMOP fixture IDs require uppercase `DEMO-`. Same explicitly synthetic source scope `demo-phase2`, distinct resource identities with no case-folding or inferred link. Two accepted revisions/one head, exact unchanged replay, gap quarantine, stale expected checkpoint refused; deliberately staged checkpoint write fault caused prior complete ledger tables/checkpoint to remain exact. Metadata-only in-memory ledger, no resource payload persisted, no production CDC.
- OMOP event preview consumes the exact parsed five-resource fixture. Five table shapes (PERSON, VISIT_OCCURRENCE, MEASUREMENT, CONDITION_OCCURRENCE, PROCEDURE_OCCURRENCE), one row each, exact person/visit foreign keys, explicit nonstandard synthetic event vocabulary and provenance. Patient source ID agrees with ETL projection. Reordered fixture produces identical tables, identities and manifest; independently recomputed target/normalized ledger/manifest digests; dangling visit refuses entire preview. No claim to full CDM, standard concept mapping, actual DQD or research-ready database.

The full phase2 exact combination is a **separately verified bounded candidate**, not the immutable five ordinary source archives ([final freeze evidence](https://github.com/f-slg/fhircore/blob/qa/final-five-source-freeze-no-submission/docs/FINAL-FIVE-SOURCE-FREEZE.md)) and not the previous 100k workload ([mixed benchmark](https://github.com/f-slg/fhirstack/blob/33983360651566da67ec0902eb131e823abbad01/benchmarks/MIXED-GRAPH-INDEXED-OBSERVED.md)). No scale rerun, no new CI package matrix, no release/main/CRAN change. No official HL7/OHDSI endorsement or government certification.
