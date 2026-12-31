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
  \item{strict}{If \code{TRUE}, stop when a required package is not ready: fhirviews missing or older than its recorded version, or a GitHub package that does not match its recorded version and remote commit.}
  \item{commands}{If \code{TRUE}, include installation commands as text. Commands are never executed.}
}
\description{
Return a pinned development manifest, inspect installed DESCRIPTION metadata,
assess compatibility, and produce a reviewable installation plan without
installing or loading companion packages or accessing the network.
}
\details{
The development R4 baseline records the oldest tested CRAN version of fhirviews
and exact GitHub commits of fhirbuild and fhiretl, plus the optional fhircore,
fhirsafe and fhircdm. The full-stack flag reports only installed metadata for
the six packages. fhirstack is the seventh package of the family and is not
listed. Version and remote commit metadata do not attest
source contents and neither is evidence of clinical conformance.

The compatibility check treats matching recorded GitHub commit, repository
and version as ready. Missing remote metadata is reported as unverified,
not assumed safe. For fhirviews, the recorded version gives
\code{"exact_version"} and a later one gives \code{"newer_version"}. Both are
ready, but a newer version is not pinned: install the recorded one to reproduce
the baseline. An older one gives \code{"version_mismatch"}. A newer GitHub
package never satisfies its pin.
}
\value{
\code{stack_manifest()} and \code{stack_install_plan()} return data frames
describing sources, versions, commit pins and actions. \code{stack_status()}
returns one row per package with status, installed metadata and action.
\code{stack_check()} returns baseline and full-stack readiness flags and the
status table. The additional \code{baseline_exact} and \code{full_stack_exact}
flags require the recorded version or commit for every required package or
every package respectively. A newer fhirviews satisfies readiness only.
No returned command is executed.
}
\seealso{\code{\link{stack_verify_local}}}
\examples{
stack_manifest()
stack_install_plan()
stack_check()
}
