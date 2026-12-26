# Roadmap: fhirstack as an integration contract

## Current development baseline

- Pinned R4 profile covering fhirviews 0.5.1 and the initial public commits
  of fhirbuild and fhiretl.
- Manifest, version/commit diagnostics and a non-executing installation plan.
- Opt-in synthetic offline integration gate. Deployment, clinical validation
  and FHIR R6 capability are not part of this baseline.
- fhircore is pinned for metadata checks; runtime contract integration remains future work.

## Next release gates

1. Capture exact source archives and digests; establish reproducible dependency
   resolution using a lockfile. Record OS, R and system dependencies.
2. Verify an installed fhircore baseline and migrate shared contracts only
   when consumers have parity tests; avoid reverse imports and cycles.
3. Test table → FHIR construction → version/profile validation →
   transactional local extraction. Add negative controls and explicit loss
   accounting with retry/checkpoint behavior.
4. Evaluate candidate fhirviews 0.7.x in a separately named exact-SHA lane;
   do not replace the pinned baseline with an unmerged branch. Review every
   resource-construction claim by actual validation level.
5. Add adapter matrices for local databases, HAPI and Helios using isolated
   synthetic fixtures and pinned implementations; a server-capability
   report is not authorization for real writes.
6. Release a CRAN metapackage only when required companions are published and
   dependency policies established; no GitHub downloads during installation.

## International quality criteria

- Reproducible correctness before speed: equivalent ViewDefinitions, inputs
  and emitted values against alternative implementations. Measure runtime,
  memory, installation and failure recovery on identical hardware.
- Independent review and transparent test evidence.
- R-first ergonomics, versioned standards, source pins and documented limits.

This is a client, construction and orchestration ecosystem, not a replacement
for a complete FHIR server or clinical certification.
