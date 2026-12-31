# First-release preflight (proposed 0.1.0; NOT a submission)

Do not upload to CRAN before the maintainer approves the release and the
gates below are closed.

## Package

Pure R, with no Imports. Suggests: DBI and RSQLite. The companion packages are
looked up only when the user calls an example with `run = TRUE`. Nothing is
downloaded, installed or sent during installation, examples or tests.

## Test environments

- Local Linux, R release, `R CMD check --as-cran`: 1 NOTE (New submission).
- Local Linux, R-devel (2026-12-29 r91195), `R CMD check --as-cran --no-manual`
  without network access: Status OK. The CRAN incoming checks were disabled.
- GitHub Actions run 53017441359, R release on Ubuntu, Windows and macOS, and
  R 4.1 on Ubuntu: OK.
- `stack_verify_local(run = TRUE)` with the six companions installed: passed
  locally with R release and R-devel, and in GitHub Actions run 53017445449.
- Not covered: R-devel on Windows and macOS.

R-devel changes daily: repeat the checks on the final source package just before
submission.

## Outstanding gates

- The manifest pins fhirbuild, fhiretl, fhircore, fhirsafe and fhircdm to GitHub
  commits. Replace the pins by CRAN versions as those packages are accepted.
- fhirsafe and fhircdm are not ready for CRAN; the manifest lists them as
  optional.
- Written HL7 permission for the use of "FHIR" in the package name.
- Maintainer approval of the final source package and repeated checks.
