\name{stack_verify_local}
\alias{stack_verify_local}
\title{Exercise the seven installed packages with three synthetic R4 resources}
\usage{
stack_verify_local(run = FALSE)
}
\arguments{
\item{run}{With \code{FALSE}, return a plan without loading companion packages.
With \code{TRUE}, exercise the installed packages in the current R library order.}
}
\description{
Build a fictional Patient, Encounter and Observation and check three linked
references through an NDJSON round trip. The test requires fhirviews,
fhirbuild, fhiretl, fhircore, fhirsafe, fhircdm, DBI and RSQLite. It does
not install software, contact a server or accept user data.
}
\details{
The synthetic records follow two paths. The first uses the toy vocabulary
from fhircdm and checks one related row in each of three OMOP table previews.
The second compares each pseudonym with \code{fhirsafe::safe_id()} using an
ephemeral key and checks all three links. A typed view projects the observation
into in-memory SQLite. A repeated load must preserve the row and checkpoint.

A temporary SQLite trigger blocks the checkpoint insert after replacing the
measurement of 12 with 13. The test verifies that rollback restores the original
row and checkpoint. Removing the trigger must let the same input commit 13.
A malformed fourth line must then be rejected without changing that row or
checkpoint. The test uses the current fhiretl checkpoint table
\code{_fhiretl_state}. The files and database are temporary. The summary
excludes the key and pseudonyms.

The test reports the installed metadata from \code{\link{stack_check}} separately.
Local source builds can pass this example while still lacking recorded GitHub
commits. Use \code{\link{stack_demo}} to enforce the pinned development baseline.
The example does not establish anonymity, clinical validity, full OMOP coverage
or compatibility beyond these operations.
}
\value{
With \code{run = FALSE}, a list of prerequisites and stages. Successful execution
returns \code{status = "verified_local"}, resource and reference counts, CDM
row counts, SQLite results, metadata and \code{remote_writes = FALSE}.
The \code{sqlite} results include \code{rollback} for the forced checkpoint
failure and \code{input_rejected} for the malformed line. Missing dependencies
and failed checks raise errors.
}
\examples{
stack_verify_local()
\dontrun{
# Only after installing the six companion packages, DBI and RSQLite.
stack_verify_local(run = TRUE)
}
}
