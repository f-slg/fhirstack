# Helios complementary interoperability gate (experimental)

This test uses only the MIT-licensed Rust [Helios FHIR Server](https://github.com/HeliosSoftware/hfs),
not the similarly named commercial Cassandra/Karaf product.

Pinned upstream source revision
[79dc71e5f0a647a252cb4159f97fb073f1f2edce](https://github.com/HeliosSoftware/hfs/commit/79dc71e5f0a647a252cb4159f97fb073f1f2edce),
package release 0.2.14, Linux amd64 image
`ghcr.io/heliossoftware/hfs@sha256:be1ffac94f9ff5aa185f195df7e1098ceb904371fc6e362ee54b13a49e654e4c`
from the [official GHCR package listing](https://github.com/HeliosSoftware/hfs/pkgs/container/hfs).
Exact pinned [server configuration](https://github.com/HeliosSoftware/hfs/blob/79dc71e5f0a647a252cb4159f97fb073f1f2edce/README.md),
[REST and transaction semantics](https://github.com/HeliosSoftware/hfs/blob/79dc71e5f0a647a252cb4159f97fb073f1f2edce/crates/rest/README.md)
and [SQL-on-FHIR format and subjectResource contract](https://github.com/HeliosSoftware/hfs/blob/79dc71e5f0a647a252cb4159f97fb073f1f2edce/crates/sof/README.md)
were examined. No proprietary edition or public demo endpoint is used.

The branch is based on fhirstack main e4605f050b3b8576fb812409a288ce7abce3f8ac.
This is an isolated compatibility experiment, not a change to its original
full-stack manifest: fhirviews 0.6.0 exact GitHub source
364106e780db7719f5d8e84be09b21ceddd60be9 and fhiretl baseline
1b133866718fd2360b0523b0f95a341c8f176661 are fetched by exact commit, verified,
and installed locally.

## Gates

- GitHub-hosted standard Ubuntu runner, no paid service, credentials or large
  artifact upload. Verify source commit, image digest, engine image ID,
  exact container ID, PID and distinct Linux network namespace with only
  loopback, no default route or published ports, unique test marker and runtime capability/name/version. The client enters that exact namespace and drops to the runner user before reading/writing. Use in-memory SQLite.
  No host bind mounts, no privileged container. Cleanup only exact resources
  created by this workflow. Synthetic ids must be absent before writes.
- Send one transaction Bundle of four explicit PUTs: two synthetic
  Patients and two Observations with exact local references and numeric
  decimal lexemes 12.50 and 0.125. Check transaction response count/status,
  exact identities, exact references and actual numeric readback values.
  Raw wire decimal spelling is separately measured; never infer exact
  arbitrary precision from the R numeric result.
- Run identical compact SQL-on-FHIR ViewDefinitions in the pinned
  fhirviews engine and HFS system-level `$sql-run` over live stored data,
  using JSON output and no external data source. Compare typed canonical
  sorted rows for string projections; compare decimal numeric and typed
  parity separately and report any output representation difference.
- Load raw Observation readback into fhiretl's local NDJSON → in-memory
  SQLite pipeline. Verify two resources/two rows, exact id/ref/value
  reconciliation and unchanged repeat snapshot. It is not a FHIR server
  write adapter, concurrency, rollback/recovery or clinical validation test.

If the package or endpoint is unavailable, the test fails closed; no public
FHIR server, alternate protocol, or HAPI fallback is allowed. Any measured
differences and runtime blockers are to be reported. This tiny fixture
cannot establish performance superiority, broad conformance, production
readiness or government endorsement: independent endpoint, profile,
security, authorization, larger workloads and reproducibility gates remain.

Pinned HFS REST [run handler](https://github.com/HeliosSoftware/hfs/blob/79dc71e5f0a647a252cb4159f97fb073f1f2edce/crates/rest/src/handlers/sof/run.rs)
and [FHIR response formatter](https://github.com/HeliosSoftware/hfs/blob/79dc71e5f0a647a252cb4159f97fb073f1f2edce/crates/sof/src/fhir_format.rs)
specify a FHIR Binary envelope when Accept is application/fhir+json and the
explicit format is flat JSON. This experiment verifies the exact Binary shape,
bare contentType=application/json and bounded base64 payload, then decodes
the JSON array without coercing row values. No generic alternative envelope
or output-shape guessing is permitted.
