\name{stack_release_manifest}
\alias{stack_release_manifest}
\alias{stack_release_check}
\alias{stack_release_demo}
\title{Proposed Ordinary Release Compatibility}
\usage{
stack_release_manifest()
stack_release_check(strict = FALSE, capabilities = FALSE, lib.loc = .libPaths())
stack_release_demo(run = FALSE, directory_r4 = NULL)
}
\arguments{
\item{strict}{Stop if the requested version and capability gate fails.}
\item{capabilities}{Explicitly load matching namespaces and check required exports.}
\item{lib.loc}{Installed R library paths.}
\item{run}{Explicit opt-in to a local synthetic demonstration.}
\item{directory_r4}{Already extracted trusted R4 StructureDefinition directory.}
}
\description{Inspects the proposed ordinary-version compatibility matrix separately from the exact development baseline. No installation or network operations are performed. The optional demo checks a pinned model fingerprint and projects two synthetic Patient resources into local SQLite with replay.}
\value{Manifest data frame, compatibility or demo result lists.}
\details{Matching version metadata and APIs do not attest installed binary provenance or establish package publication. The local model fingerprint gate covers only the pinned observed model files, not whole archive provenance or clinical validity. For the demo use an independently verified archive and isolated library. No clinical or production validation.}
\examples{
stack_release_manifest()
stack_release_check()
stack_release_demo()
}
