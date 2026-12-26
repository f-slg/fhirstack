# Standalone stack-only entrypoints: no optional or five-family packages on path.
stopifnot(identical(Sys.getenv("QA_NO_EGRESS"),"1"))
interfaces <- trimws(sub(":.*$","",readLines("/proc/net/dev")[-c(1,2)]))
stopifnot(identical(interfaces,"lo"),length(readLines("/proc/net/route"))==1L)
cat("NAMESPACE,lo_only,no_ipv4_route\n")
.libPaths(Sys.getenv("QA_STACK_ONLY"), include.site=FALSE)
library(fhirstack)
stopifnot(!requireNamespace("fhirviews",quietly=TRUE),
          !requireNamespace("fhircore",quietly=TRUE),
          !requireNamespace("fhirbuild",quietly=TRUE),
          !requireNamespace("fhiretl",quietly=TRUE))
p <- stack_unified_demo(run=FALSE, directory_r4="https://example.invalid/no-fetch",
                         directory_r5="/nonexistent/no-read")
stopifnot(identical(p$status,"dry_run"),identical(p$remote_writes,FALSE))
check <- stack_unified_check(capabilities=TRUE)
stopifnot(!check$ready, !check$metadata_ready, all(check$status$status=="missing"))
e <- tryCatch(stack_unified_demo(run=TRUE),error=identity)
stopifnot(inherits(e,"error"),grepl("exact metadata/capability gate failed",conditionMessage(e),fixed=TRUE))
cat("MINIMAL,missing_dependencies_and_dry_run,PASS\n")
