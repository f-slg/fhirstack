# Synthetic public-health Bulk Data intake: observed local handoff

This is an opt-in, QA-only R entrypoint inspired by the [Helios FHIR Accelerator Bulk Retrieval of Public Health Data 2.0.0](https://hl7.org/fhir/us/ph-bulk-data/INFORMATIVE2/en/index.html), a US-realm R4 informative publication (not Ecuadorian regulation or conformance certification). The public-health project emphasizes authorized immunization data access. The similarly named [Helios Software HFS](https://github.com/HeliosSoftware/hfs) is a separate Rust FHIR server implementation; neither service nor code is run here.

The fixture follows a deliberately narrow shape of the [FHIR Bulk Data Access 4.0.0, STU4 export manifest](https://hl7.org/fhir/uv/bulkdata/4.0.0/en/export.html), whose base release is R4. It is not a general Bulk Data client. This exact profile uses one resource type per output file, count and fileSize, no authentication requirement, no extensions or partial-link chain; the current standard's outcome list and legacy error list are both refused when nonempty, as are deleted resources. In production those can be valid responses requiring explicit handling. Expiration is a separately captured synthetic header value, not invented as a manifest field. The exact allowed URLs are inert identifiers for pre-staged synthetic bytes, never network/file requests. A local SHA-256 receipt binds those bytes; it does not prove authenticity or signature and is not a Bulk IG requirement.

## Actual execution

[CI 52030612780, job 160875925109](https://github.com/f-slg/fhirstack/actions/runs/52030612780) GREEN first attempt. Exact QA program 04e28aae82258ac1b9c91f67824a8ce6f51c59b6; Linux unprivileged isolated network namespace with no routes. Exact fhirviews 8c5f4805699398f66080965fe4de7cf87510d8de (0.6.0.9000) and fhiretl 1fc072e74ddd7363a2f4541864dc68d8540ebb32 (0.2.0.9001). fhircore429a67d and fhirbuild7e722bc also staged exact but the actual intake/reader/analytics uses fhirviews and ETL.

- Three output files, 324 bytes, three nonpatient resources: one fictional Location and two Devices, with two known references to that fictional location. No immunization or patient information. The model is a bounded equipment-inventory example, not clinical/device surveillance logic.
- Strict literal NDJSON typed identity and row count, individual file sizes/hash, separate clock/expiry, duplicate members and duplicate identities; two SQLite managed tables with projected id, status, location reference and name; source SHA and typed checkpoint content digest. Actual same-input unchanged replay, plus malformed replacement after commit preserving target and checkpoint. Private in-memory destination and generated temporary staging cleanup, no external publication or cross-table transaction guarantee.
- 22 preflight refusal cases observed: external URL, local file URL, wrong type/count/size/version/auth, expired/future time, nonempty outcome/legacy error/deleted/link, repeated manifest member, source digest mismatch, missing staged file, duplicate member in NDJSON, wrong actual resource type, duplicate resource identity, missing reference, resource array, invalid UTF-8. The receipt is intentionally re-bound for parser negative controls to ensure they fail at the intended layer.

Observed SHA-256:
```
manifest 46ab544fb95980762a0bca4ed22091b5b887e34dad90915a1ff68da7730b1ce1
Location 92 bytes d38006d6f1c73cd5e822d53a5715581ec373aa47abf4397cadcb0af77a326e64
Device 115 bytes 5b0adcfa30d2a56816ad1d2a941adbe8faf8f9b3f818dc2ace54139d0be7d1ea
Device 117 bytes 32de3747f835145433ebd4896bddcecacdc02f2088ddb8b6f97d0a5bf521c80e
Location table f5e8499afef63d19819fd3bd7f50163c71a9e6639640530096eed93500a3943f
Device table 3c651ea92ada8efa7b43304b512e7045d2170570891877d4f509413652984533
```

The next optional module would separate manifest/receipt verification, authorized transport and staged consumer publication, with partner agreements, TLS/SMART OAuth, expiry refresh, continuation/outcome/deletion policy, auditable source scopes and privacy review. These are unimplemented. No real Bulk kick-off/polling/download, OAuth, production data, cohort creation, live FHIR server, official conformance validation, cross-country profile adoption, or accelerator certification is claimed. QA branch only, no main/runtime promotion/frozen source/CRAN changes.
