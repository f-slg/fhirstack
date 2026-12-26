# fhirviews PR #49 exact head vs strict descendant — observed R4 matrix

[CI 52025738599](https://github.com/f-slg/fhirstack/actions/runs/52025738599), QA-only commit `50b14198222a10a1b63c23d138904a11684563ce`, both installed exact R lanes green first attempt. PR #49 remains open; no merge or package release. Both source DESCRIPTION and installed R package metadata report **0.6.0.9000**, not an already published or declared 0.7.0. The expansion planned for 0.7.0 is distinct from the tested development version and immutable ordinary 0.6.0 corrective package source.

Exact GitHub [compare](https://github.com/f-slg/fhirviews/compare/672ada20e29a878cd34ea05a5efcc4d6674c1f09...8c5f4805699398f66080965fe4de7cf87510d8de) shows 8c5f is four commits ahead of 672ada, zero behind. Changes add strict JSON input reader/public aliases, tests, coverage QA and docs; no resource mapping core differences. No silent substitution or broadened gate.

| Actual installed lane | fhirviews SHA | Version | Strict reader export |
|---|---|---|---|
| Real PR49 head | 672ada20e29a878cd34ea05a5efcc4d6674c1f09 | 0.6.0.9000 | Absent |
| Separate strict descendant | 8c5f4805699398f66080965fe4de7cf87510d8de | 0.6.0.9000 | Present |

Exact recorded companion pins identical across lanes: core429a67d2ad7d8d9bf42ba85bcd0937fdb763a607, build7e722bccce608be7ac301051a728b58601576bc0, ETL1fc072e74ddd7363a2f4541864dc68d8540ebb32, stack49a8b7bcba9fc26609016301f005fbd18c50af87, OMOP70b9ad548009a273655557c5a59cdcc12c16075d. Actual local Linux R execution no-egress after staging, no data upload.

## Actual same bounded matrix on each exact lane

Jobs 160860169432 (672ada) and 160860169747 (8c5f). Each installed six exact packages, verified RemoteSha, RemoteUsername and RemoteRepo, and compared the actual installed declarations against core observed official R4 catalogue metadata (not a rerun of full validation/model/terminology suite).

- 148 catalogue entries: 146 concrete (143 ordinary row types + Binary/Bundle/Parameters special payloads) and two abstract (Resource/DomainResource).
- Actual 143 mapping declarations, top-level required id metadata, 143 unknown field and malformed-id negatives. All 3 special +2 abstract refused ordinary row constructor. Exact sorted type/level digest identical on both: `sha256:6dfe1eaecf001ebcdaf230edde88a0acf726b0ea86a1e799ea531dfe63b61274`. Existing declared levels 19 upstream “verified” and 124 “general”; labels are not clinical certification.
- Actual 139/139 exact normalized upstream HL7 JSON fixture reconstructions covering 135 distinct types, plus 8/8 bounded original synthetic domain-field gaps constructed and read back; combined **143/143 ordinary resource types with bounded positive assembly evidence in each execution**. Source fixture gzip SHA identical `3e95e0a5f84da0aa820be0cb79b21a8ffcfbea59b47aad5025c0e39e41817cc3`. Extra required field, wrong reference and simultaneous choice negative controls.
- Separate special paths: Binary/Parameters generic read/write/view payloads (not specialized constructor, base64 or operation validation); Bundle explicit collection and local transaction preview, duplicate/missing ID negatives, generic parser flattening semantics as documented. No transaction submission.
- Both lanes used the existing exact [8c5f reference QA](https://github.com/f-slg/fhirviews/blob/8c5f4805699398f66080965fe4de7cf87510d8de/data-raw/qa-r4-coverage.R) and fixture from the actual selected source. These are normalized bounded examples, not full field/profile/terminology/server/clinical validation. No external protected vocab or real health data.

## Actual recent component compatibility

Both versions independently constructed a two-resource closed graph (Patient/Observation). Both explicitly pinned isolated one-row local ETL construction preview succeeded and independent OMOP six synthetic table API succeeded.

**672ada PR49 head:** no strict reader export. The reviewed recent stack lane still requires exact8c5f. Explicitly passing 672 in the expected vector refused unreviewed engine pins; using reviewed vector with 672 installed refused exact installed SHA mismatch; no fallback. ETL strict expected8c5f engine handshake refused 672. Separate isolated one-row preview with the actual 672 SHA succeeded, but does not promote it to strict integrated lane. OMOP only used independent provided original R toy list, not a legacy-wire fallback. Do not claim full strict stack compatibility.

**8c5f strict descendant:** strict direct reader accepts canonical two-resource graph, rejects duplicate object key, exact reviewed partition vector passes. Strict local typed SQLite Patient snapshot first committed, repeat unchanged, malformed duplicate-key replacement refused with exact prior table/checkpoint preserved. OMOP six table toy preview also exercised strict wire-to-plain-resource path. The previous wider recent six-project synthetic integration remains exact, separately verified [52023501230](https://github.com/f-slg/fhirstack/actions/runs/52023501230).

**Decision:** retain strict descendant 8c5f for reviewed development integration. The actual open PR head has the same tested broad R4 resource mapping scope but lacks strict reader required by the current gate. It is not an already published “0.7.0” release. Neither version constitutes universal clinical validation, actual server conformance or production readiness. No change to runtime source, main, PR49 merge, ordinary freeze or CRAN submission.
