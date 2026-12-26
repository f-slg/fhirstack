# One-shot local SQL-on-FHIR comparative benchmark

This is separate from the [complementary server interoperability experiment](https://github.com/f-slg/fhirstack/pull/2).
It compares same-format native local file-to-file projection, not server
network latency versus an in-process engine.

## Exact provenance and bounds

- [Official Helios release v0.2.14](https://github.com/HeliosSoftware/hfs/releases/tag/v0.2.14),
  exact Linux x86_64 archive hfs-0.2.14-x86_64-unknown-linux-gnu.tar.gz,
  **954,216,824 bytes**, official SHA-256
  0d251b6af276f215e6fd56d83934b178d270d51aa016f22c9f0d52e355fd40d3.
  [Pinned build workflow](https://github.com/HeliosSoftware/hfs/blob/79dc71e5f0a647a252cb4159f97fb073f1f2edce/.github/workflows/ci.yml)
  shows HFS Docker image stages only its own executable and optional data;
  the release archive contains the separate `sof-cli`. Capped one-time
  official package download; check compressed size and SHA, extract only
  exact regular sof-cli with 1 GiB selected-member and bounded expansion limits, log extracted binary
  SHA, then delete archive. No caches/uploads. First run verified the archive but stopped at the initial 512 MiB member cap; one explicitly bounded retry with a 1 GiB cap and member-type/size diagnostic is permitted. No further repeated download attempts if setup is blocked.
- [Pinned CLI contract](https://github.com/HeliosSoftware/hfs/blob/79dc71e5f0a647a252cb4159f97fb073f1f2edce/crates/sof/README.md)
  documents NDJSON input, CSV output, chunk size and one-thread execution.
- fhirviews public 0.6.0 exact source
  [364106e780db7719f5d8e84be09b21ceddd60be9](https://github.com/f-slg/fhirviews/commit/364106e780db7719f5d8e84be09b21ceddd60be9)
  fetched and verified before local R installation.

## Fair workload

One deterministic synthetic mixed input per scale: **1,000 and 10,000
Patient/Observation pairs**, respectively 2,000 and 20,000 NDJSON resources,
1,000 and 10,000 Observation output rows. One exact same ViewDefinition
projects id, subject.reference, and value.ofType(Quantity).value. Both
engines use local NDJSON, 1,000-resource chunks, one CPU/thread, CSV output,
fresh process. No real data, network, terminology service or FHIR server
during processing: both processes run in the same verified no-egress
network namespace after dropping privilege.

Before collecting timing for either scale, parse both complete CSVs and
compare independently expected exact IDs, references, row counts and
finite Decimal values. Record canonical hashes, raw CSV byte equality and
output quantity lexeme differences separately, so quoting or decimal text
format differences are not hidden. Each measured run must repeat the same
canonical hash. Equality failure or engine failure prevents a benchmark
comparison.

Three fresh processes of each engine per scale with alternating order.
GNU time measures wall elapsed and peak RSS (KiB) per native process.
Results include engine startup, package/runtime initialization, file read
and CSV serialization/write; no startup subtraction or engine-only claim.
Log every sample and per-engine median time, median/max RSS. Public standard
CI runner variation, cache and CPU effects remain. No clinical validation,
large-scale throughput guarantee, production readiness or broad superiority
claim; one projection and two sizes only. The comparison remains a draft.
