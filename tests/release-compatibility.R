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
