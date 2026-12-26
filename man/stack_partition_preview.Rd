\name{stack_partition_preview}
\alias{stack_partition_preview}
\title{Experimental bounded independent closed R4 graph partition preview}
\usage{
stack_partition_preview(partitions, source_scope, run = FALSE,
  workers = 1L, expected_engine_shas = NULL,
  max_partition_rows = 1000L, max_total_rows = 4000L,
  max_partition_bytes = 4194304L, max_total_bytes = 16777216L,
  engine_lane = "phase2")
}
\arguments{
\item{partitions}{Ordered, uniquely named list (up to eight) of uniquely
named lists of existing fhirbuild source objects (up to 32 per partition).
Each uses an ordinary data.frame with base atomic columns and explicit
mapping. Partition and source names are bounded ASCII labels.}
\item{source_scope}{An explicit synthetic \code{demo-} scope. No inferred
identity matching or partitioning.}
\item{run}{FALSE by default, returning a bounded plan without loading
companion namespaces, creating files or workers. TRUE enables preview.}
\item{workers}{One by default. Two only in non-interactive Linux with at
least two partitions, using controlled R fork workers. Other environments
refuse that mode; caller can explicitly choose one.}
\item{expected_engine_shas}{Exact named reviewed development fhirviews,
fhircore, fhirbuild and fhiretl source pins from the plan; required for actual
preview. ETL metadata pin is recorded, but ETL is not executed.}
\item{engine_lane}{Exact reviewed development compatibility lane. Default "phase2" is unchanged; explicitly select "public-r4-persistent" for the separately verified new public terminology/persistent fixture combination. Other lane names are refused. No dynamic or automatic pin selection.}
\item{max_partition_rows,max_total_rows}{Input row bounds (maximum 1000 per
partition and 4000 total).}
\item{max_partition_bytes,max_total_bytes}{Bounds on estimated input
object size and both produced raw and canonical wire bytes, maximum 4 MiB per partition and
16 MiB total. Not a heap or CPU sandbox.}
}
\description{Explicit local synthetic-only R4 graph preview using reviewed
development engines. Constructs and checks each independent partition with
closed literal relative references, rejects global duplicate Type/id keys,
and returns ordered canonical LF-delimited raw NDJSON and a manifest only after every partition
succeeds. Never accepts output paths or publishes to a destination.}
\details{The first contract supports ordinary local literal references to
resources in the same partition. Contained, history, cross-partition or
external references are not supported by this preview. Different partitions
do not create new logical identity namespaces: all Type/id keys must be
unique in the single supplied scope. No automatic repartition or resource
matching. Each partition uses a private temporary NDJSON file, parent-owned
directory cleanup on normal R exit/error, and bounded result bytes. Hard
process termination can interrupt cleanup. Do not serialize hostile R objects
or use fork mode in an active interactive, embedded, or multithreaded host.
This is not a cluster scheduler, hostile-input sandbox, clinical validator,
resource store, or production transport. Native threads do not call R APIs.
No network or dependency installation performed. Installed metadata pins
are not cryptographic binary attestations.

The v2 wire contract changes only CRLF record delimiters to LF at the stack
boundary, rejects stray raw CR and malformed/non-direct records, validates
strict parsed identity order and never reserializes JSON content. Raw source
byte counts, CRLF counts and per-partition hashes remain in a separate
raw_source table (not part of the portable manifest); raw caps are checked
before normalization and both aggregate raw and canonical caps are checked.
The v1 experimental raw-wire manifest is distinct and not silently reused.

Manifest fingerprint binds contract, wire contract, scope, reviewed engine SHA pins, ordered
per-partition counts, wire hashes and full ordered global identity registry
and aggregate wire hash. Execution PID, worker count and timings are
excluded so serial and parallel previews of identical wire agree. This
fingerprint is not original database source attestation.}
\value{For plan: bounds, source scope, expected engine SHAs, requested
worker count and estimated sizes. For execution: complete canonical LF-delimited raw NDJSON,
ordered identity registry, manifest with per-partition checks and SHA-256
fingerprints and separate source raw-byte audit metadata. On failure, a redacted fhirstack_partition_error with fixed
reason code and ordinal, no partial result.}
