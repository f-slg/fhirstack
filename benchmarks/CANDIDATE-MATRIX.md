# Experimental candidate integration matrix

**No merged or unified candidate release.** This branch is separate from the
stable 1k, 10k and 100k evidence. Every lane has independent exact package
version and RemoteSha checks, required exported API checks, bounded synthetic
fixtures, and no fallback. The same version string does not mean two feature
branches contain the same implementation.

| Lane | fhirviews | fhirbuild | fhiretl | fhircore | Scope |
|---|---|---|---|---|---|
| A | PR49 `672ada20e29a878cd34ea05a5efcc4d6674c1f09` (0.6.0.9000) | PR1 compat `0b63846e376386d972b1b949d51a46e2ad242637` (0.1.0.9001) | PR7 `182bf872ccfc0873a0d487384e7444d93c758f78` (0.0.0.9000) | scoped `44a44446e4394f3479cfeb49c63d64090505b1aa` (0.0.0.9000) | Scoped lexical identities, mixed R4 graph, offline DBI/NDJSON/SQLite |
| B | PR49 same exact pin | independent model adapter `b9336e8c866d26e28945c5294760065b5d10bef8` (0.1.0.9001) | not installed or tested | model `f6ba4d1fa2f8c6d10eb9d6bae46d33879b669fb8` (0.0.0.9000) | Shared official R4/R5 model metadata only |

Lane B's adapter explicitly rejects other core SHAs (including Lane A's
scoped core); no implicit combined upgrade is permitted. Candidate branch
pins have independently passed the upstream jobs cited by the parent PRs.
Lane A is the first test of their *exact combination*, not inferred from
upstream individual checks. If anything fails, record the actual incompatibility
without substituting stable or later packages.

Lane A checks three scope/release-specific keys for the same fictional local ID,
without patient matching or automatic remapping. Build rejects ambiguous
duplicate graph identity; caller supplies distinct fictional IDs for the
four-resource mixed Patient, MedicationRequest and Flag graph. It tests
bounded local SQLite preview across two tables, exact engine SHA handshake and
wrong-pin rejection, two resolved references, Patient projection from mixed
NDJSON, idempotent replay and malformed replacement rollback. This does not
establish FHIR profile validity, production DB/Mongo integration, patient
equivalence or a shared multisystem identity resolver.

Lane B retrieves only pinned official R4/R5 public model archives for metadata,
checks bytes against previously observed archive SHA-256 and extracts
selected bounded definition files using the exact fhircore model helper.
No server or resource writes. It uses the shared core adapter to compare the
exact observed inventory and category set, inspect Patient/Observation
base element metadata, bound cache entries and reject the wrong core SHA.
R4 and R5 metadata availability is not R5 construction/conversion or profile
validation.

Run deliberately in separate fresh R libraries with the exact candidate
pins installed. The script does not download packages or models.

```sh
FHIRSTACK_CANDIDATE_MATRIX=true Rscript benchmarks/candidate-matrix.R A
FHIRSTACK_CANDIDATE_MATRIX=true Rscript benchmarks/candidate-matrix.R B /path/to/reviewed/r4/package /path/to/reviewed/r5/package
```

CI is a single branch-limited push gate, two isolated standard Ubuntu jobs,
15-minute maximum each, no cached model archives or artifact uploads. No
main changes, merges, CRAN submissions, government systems or real data.
