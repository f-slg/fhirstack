\name{stack_release_manifest}
\alias{stack_release_manifest}
\alias{stack_release_check}
\alias{stack_release_demo}
\title{Proposed Ordinary Release Compatibility}
\usage{
stack_release_manifest(fhirviews_version = "0.5.1")
stack_release_check(strict = FALSE, capabilities = FALSE, lib.loc = .libPaths(),
                    fhirviews_version = "0.5.1")
stack_release_demo(run = FALSE, directory_r4 = NULL,
                   fhirviews_version = "0.5.1")
}
\arguments{
\item{fhirviews_version}{Explicit reviewed ordinary version, either published baseline 0.5.1 (default) or proposed corrective 0.6.0. No other version and no automatic detection/substitution.}
\item{strict}{Stop if the requested version and capability gate fails.}
\item{capabilities}{Explicitly load matching namespaces and check required exports.}
\item{lib.loc}{Installed R library paths.}
\item{run}{Explicit opt-in to a local synthetic demonstration.}
\item{directory_r4}{Already extracted trusted R4 StructureDefinition directory.}
}
\description{Inspects the proposed ordinary-version compatibility matrix separately from the exact development baseline. No installation or network operations are performed. The optional demo checks a pinned model fingerprint and projects two synthetic Patient resources into local SQLite with replay. Compatibility here is deliberately scoped to this R4 graph and SQLite path; separate optional structural preview release modes may have their own stricter dependency gates.}
\value{Manifest data frame, compatibility or demo result lists.}
\details{Matching version metadata and APIs do not attest installed binary provenance or establish package publication. Corrective 0.6.0 is separately selected and is not asserted published. This gate does not alter fhiretl's separate exact 0.5.1 structural release-preview dependency contract. The local model fingerprint gate covers only the pinned observed model files, not whole archive provenance or clinical validity. For the demo use an independently verified archive and isolated library. No clinical or production validation.}
\examples{
stack_release_manifest()
stack_release_check()
stack_release_demo()
}
