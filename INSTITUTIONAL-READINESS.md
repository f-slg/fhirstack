# Institutional and governmental deployment readiness

**Development preview — not ready for clinical or government production.**
The synthetic scale gate verifies only R4 Patient identity, local graph
serialization, projection, snapshot reconciliation, replay and rollback in
the pinned SQLite pipeline. Test results must be read from the exact
commit's workflow, not inferred from this document. fhircore metadata is
checked but its runtime contracts are not yet wired into this pipeline.

## Gates before an institutional pilot

| Gate | Required evidence | Current scope / next work |
|---|---|---|
| Source contracts | Versioned schemas, mapping ownership, source-to-target field lineage, duplicate/missing/late records, count reconciliation | Synthetic identities only; add representative synthetic HL7 v2 and SQL/NoSQL connectors, no institution access |
| FHIR validity | R4 official validator plus institution-specific profiles, cardinalities, invariants, terminology binding, invalid fixtures | Graph identity is not profile validation; R6 must be independently version-gated |
| Terminology | Validate SNOMED CT and LOINC codes, versions, bindings and licensing with approved terminology service; test unmapped values | Not implemented or licensed by this repo |
| Isolation and privacy | Synthetic fixtures in segregated environment; data minimization, authorized purpose, access controls, encryption, retention and deletion | No real data; approval and privacy/security review required before private-data pilot |
| Identity and access | Least privilege, RBAC/service identity, credentials from approved secret store, rotation, TLS, authorization denials | Local test only; never use personal credentials or public logs |
| Provenance and audit | Correlation IDs, mapping version, source checksum, append-only restricted audit, no raw clinical content in logs | Snapshot hashes/checkpoint only; end-to-end audit not proven |
| ETL safety | Idempotent identity/replay, late updates, quarantined failures, dead-letter/retry policy, count reconciliation, transactional rollback | Synthetic same-snapshot replay and malformed replacement tests; error queue not validated |
| Test FHIR server | Isolated local server with synthetic resources, capability statement, transactions, conditional writes, response/error handling; no external production endpoint | Pending; SQLite projection is not server delivery |
| Observability | Stage throughput, memory, p95/p99 latency, error counts, saturation, alert ownership and trace correlation; protected logs | CI provides measured elapsed stage times and process-level peak RSS only |
| Reliability | Recovery-point/time objectives agreed; backups encrypted and restore-tested, failover, partial failures, queue recovery, disaster-recovery drills | Not tested in shared/distributed infrastructure |
| Change and rollback | Immutable artifacts, dependency lock, signed review, migration and restore plan, canary/staging; reproducible rollback drills | Git pins and local checkpoints only |
| Governance | Named data steward, clinical owner, engineering owner, security/privacy approval, legal/licensing review, incident response, independent clinical and interoperability validation | Requires institution-specific governance; no endorsement or compliance claims |

## Escalation and rollout

1. Run the reproducible 1k/10k synthetic gates; review evidence and fix failures.
2. Run 100k/1m only in a controlled benchmark environment, collect actual elapsed
   time and memory, locate bottlenecks and set capacity targets.
3. Add independently validated resource/profile fixtures, malformed data,
   connector integration and local FHIR server with fake data.
4. Document threat model, deployment architecture, access and data governance;
   require independent interoperability, security and clinical reviewer signoff.
5. Institutional pilot only after approval: isolated staging, test acceptance,
   rollback rehearsal, monitoring and owner support; production approval is separate.

No real patient records, government servers, production credentials or
externally hosted FHIR endpoints are needed for this branch's tests.
