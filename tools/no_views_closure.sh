#!/usr/bin/env bash
set -euo pipefail
root="$1"
mkdir "$root/closure-output" "$root/closure-library" "$root/closure-check"
export R_LIBS_USER="$root/closure-library:$R_LIBS_USER"
cd "$root/closure-output"
R --version
Rscript --vanilla -e 'stopifnot(as.character(packageVersion("fhirviews"))=="0.5.1",is.null(packageDescription("fhirviews")$RemoteSha),is.null(packageDescription("fhirviews")$RemoteType)); cat("PUBLISHED_DEPENDENCY",as.character(packageVersion("fhirviews")),find.package("fhirviews"),"\n")'
for row in "fhircore:0.1.0:af19c2e66c9910ada47d05b273dc464cea5b518f" "fhirbuild:0.2.0:5daf912fe55df48e7f20b7c8cda103540d83495c" "fhiretl:0.2.0:c64693403fb1b0ef24b8477452f0848738b9a37e" "fhirstack:0.1.0:ff680e2f21cb4a786686018bcb8afc6644953da2" "fhircdm:0.1.0:a3f0baef216bf36b6a7c3b0fe7fce508536330e0"; do
  IFS=: read -r pkg ver sha <<< "$row"
  test "$(git -C "$root/sources/$pkg" rev-parse HEAD)" = "$sha"
  Rscript --vanilla -e 'a<-commandArgs(TRUE); d<-read.dcf(file.path(a[1],"DESCRIPTION")); stopifnot(d[1,"Package"]==a[2],d[1,"Version"]==a[3],!"RemoteSha"%in%colnames(d),!"Remotes"%in%colnames(d))' "$root/sources/$pkg" "$pkg" "$ver"
  R CMD build "$root/sources/$pkg"
  tarball="${pkg}_${ver}.tar.gz"
  python3 "$root/tools/audit_no_views_closure.py" "$tarball" "$pkg" "$ver" "$sha"
  R CMD INSTALL --library="$root/closure-library" "$tarball"
  Rscript --vanilla -e 'a<-commandArgs(TRUE);d<-packageDescription(a[1],lib.loc=a[3]);stopifnot(identical(d$Version,a[2]),is.null(d$RemoteSha),is.null(d$RemoteType));cat("ORDINARY_INSTALL",a[1],d$Version,"no RemoteSha/RemoteType\n")' "$pkg" "$ver" "$root/closure-library"
done
Rscript --vanilla "$root/tools/no_views_closure_smoke.R"
python3 "$root/tools/audit_no_views_closure.py" --verify-all
# Stack as-cran check of exact generated source with dependency closure.
# Other components have separate package-level checks by their owners.
cd "$root/closure-check"
_R_CHECK_CRAN_INCOMING_REMOTE_=false R CMD check --as-cran --no-manual "$root/closure-output/fhirstack_0.1.0.tar.gz"
echo "STACK_CHECK_STATUS"
grep '^Status:' fhirstack.Rcheck/00check.log
! grep -E '^Status:.*(ERROR|WARNING)' fhirstack.Rcheck/00check.log
