\name{stack_demo}
\alias{stack_demo}
\title{Plan or execute a synthetic offline integration example}
\usage{
stack_demo(run = FALSE)
}
\arguments{
  \item{run}{Logical. If \code{FALSE}, return stages and prerequisites without
  creating files or opening a database. If \code{TRUE}, execute the synthetic
  local example under the pinned baseline.}
}
\description{
Connect resource construction and transactional ETL using two fictitious
Patient identifiers. No network request or FHIR server write is made.
}
\details{
Execution requires a matching development R4 baseline from \code{stack_check()},
plus DBI and RSQLite. It creates temporary NDJSON, opens an in-memory database,
projects a typed ViewDefinition, confirms two synthetic rows, and tests an
unchanged result on the repeated run. File and database are cleaned up.
The optional fhircore pin is metadata-only and is not used by this example. This is demonstration,
not certification or a production pipeline.
}
\value{
For dry-run, a list of stages and prerequisites. For successful execution,
synthetic rows, two run statuses and local checkpoint. Errors fail explicitly.
}
\examples{
stack_demo()
}
