# First-release preflight (proposed 0.1.0; NOT a submission)

Do not upload to CRAN before the maintainer approves the release and the
gates below are closed.

## Package

Pure R, with no Imports. Suggests: DBI and RSQLite. The companion packages are
looked up only when the user calls an example with `run = TRUE`. Nothing is
downloaded, installed or sent during installation, examples or tests.

## Outstanding gates

- The manifest pins fhirbuild, fhiretl, fhircore, fhirsafe and fhircdm to GitHub
  commits. Replace the pins by CRAN versions as those packages are accepted.
- fhirsafe and fhircdm are not ready for CRAN; the manifest lists them as
  optional.
- Written HL7 permission for the use of "FHIR" in the package name.
- Maintainer approval of the final source package and repeated checks.
