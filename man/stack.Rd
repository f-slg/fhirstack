\name{stack_manifest}
\alias{stack_manifest}
\alias{stack_status}
\alias{stack_check}
\alias{stack_install_plan}
\title{Inspect the pinned development FHIR ecosystem baseline}
\usage{
stack_manifest()
stack_status(lib.loc = .libPaths())
stack_check(lib.loc = .libPaths(), strict = FALSE)
stack_install_plan(commands = FALSE)
}
\arguments{
  \item{lib.loc}{Nonempty character vector of R library directories to inspect, in search order.}
  \item{strict}{If \code{TRUE}, stop when a required baseline package does not match its recorded version and, where applicable, remote commit.}
  \item{commands}{If \code{TRUE}, include installation commands as text. Commands are never executed.}
}
\description{
Return a pinned development manifest, inspect installed DESCRIPTION metadata,
assess compatibility, and produce a reviewable installation plan without
installing or loading companion packages or accessing the network.
}
\details{
The development R4 baseline pins an exact CRAN version of fhirviews and exact
GitHub commits of fhirbuild, fhiretl and optional fhircore. The
full-stack flag reports only matching installed metadata for all four packages. Version and remote commit metadata do not attest
source contents and neither is evidence of clinical conformance.

The compatibility check treats matching recorded GitHub commit, repository
and version as ready. Missing remote metadata is reported as unverified,
not assumed safe. CRAN readiness checks exact version only. A newer release
does not automatically satisfy a pin.
}
\value{
\code{stack_manifest()} and \code{stack_install_plan()} return data frames
describing sources, versions, commit pins and actions. \code{stack_status()}
returns one row per package with status, installed metadata and action.
\code{stack_check()} returns baseline and full-stack readiness flags and the
status table. No returned command is executed.
}
\examples{
stack_manifest()
stack_install_plan()
stack_check()
}
