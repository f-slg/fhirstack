library(fhirstack)
m <- stack_release_manifest()
stopifnot(identical(m$version,c("0.5.1","0.1.0","0.2.0","0.2.0")),
          !anyDuplicated(m$package),!any(m$availability[-1]=="published_baseline"))
before <- loadedNamespaces()
d <- tempfile();dir.create(d)
s <- stack_release_check(lib.loc=d)
stopifnot(!s$ready,!s$capabilities_checked,all(!s$status$version_matches),
          inherits(try(stack_release_check(strict=TRUE,lib.loc=d),silent=TRUE),"try-error"),
          identical(stack_release_demo()$status,"dry_run"),
          !stack_release_demo()$remote_writes,identical(before,loadedNamespaces()))
unlink(d)

# Explicit corrective profile, with previous default unchanged. No other
# version is accepted; validate before any optional package namespace load.
m6 <- stack_release_manifest("0.6.0")
stopifnot(identical(m6$version,c("0.6.0","0.1.0","0.2.0","0.2.0")),
          identical(m6$availability[[1L]],"corrective_proposed"),
          identical(stack_release_manifest()$version,m$version),
          identical(stack_release_demo(fhirviews_version="0.6.0")$selected_versions,m6))
for(bad in list("0.5.2","0.6.1","0.6.0.9000",NA_character_,character(),c("0.5.1","0.6.0"),0.6)) {
  stopifnot(inherits(try(stack_release_manifest(bad),silent=TRUE),"try-error"),
    inherits(try(stack_release_check(fhirviews_version=bad),silent=TRUE),"try-error"),
    inherits(try(stack_release_demo(fhirviews_version=bad),silent=TRUE),"try-error"))
}
d6 <- tempfile();dir.create(d6)
s6 <- stack_release_check(lib.loc=d6,fhirviews_version="0.6.0")
stopifnot(!s6$ready,identical(s6$status$target_version,m6$version),
  identical(before,loadedNamespaces()))
unlink(d6)
