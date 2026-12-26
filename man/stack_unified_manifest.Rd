\name{stack_unified_manifest}
\alias{stack_unified_manifest}
\alias{stack_unified_check}
\alias{stack_unified_demo}
\title{Opt-in exact four-package integrated candidate gate}
\usage{
stack_unified_manifest()
stack_unified_check(strict = FALSE, capabilities = FALSE, lib.loc = .libPaths())
stack_unified_demo(run = FALSE, directory_r4 = NULL, directory_r5 = NULL)
}
\arguments{
\item{strict}{Stop on failed metadata/capability check.}
\item{capabilities}{Explicitly load candidate namespaces and verify selected available APIs.}
\item{lib.loc}{Library paths for installed metadata.}
\item{run}{Default FALSE returns only a plan. TRUE runs a local synthetic integration.}
\item{directory_r4,directory_r5}{Local extracted exact official model directories, only when run is TRUE.}
}
\value{Exact candidate manifest, status of installed metadata/API gate, or a
synthetic offline integration result.}
\description{Distinct opt-in candidate path. Existing stack_manifest,
stack_status, stack_check, stack_install_plan and stack_demo are unchanged.
Candidate requires all four exact installed GitHub revisions and recorded
metadata; the gate does not attest cryptographic installed binary identity.}
\details{The demo compares exact R4/R5 model metadata and release-specific
Encounter class structures, previews two synthetic Patient resources from a
read-only SQLite query, checks scoped identity and unresolved reference,
then projects an R4 SQL on FHIR view to SQLite with exact source hash and
checkpoint replay. It verifies engine pin, target release and byte-limit
rejection. No network, real source records, remote writes, or clinical
profile validation. Uses optional DBI, RSQLite and jsonlite.}
