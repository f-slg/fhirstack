library(fhirstack)
m <- stack_manifest()
stopifnot(nrow(m) == 4L, !anyDuplicated(m$package),
          identical(m$package, c("fhirviews", "fhirbuild", "fhiretl", "fhircore")),
          all(grepl("^[0-9a-f]{40}$", m$sha[m$source == "github"])),
          sum(m$required) == 3L, identical(m$sha[4L], "566d1e37f53fc86b8ea52c3c55ab63e4edc7099d"))
meta <- list(
  fhirviews = list(package = "fhirviews", version = "0.5.1"),
  fhirbuild = list(package = "fhirbuild", version = "0.1.0.9000",
                   owner = "f-slg", repo = "fhirbuild", sha = m$sha[2L]),
  fhiretl = list(package = "fhiretl", version = "0.0.0.9000",
                 owner = "f-slg", repo = "fhiretl", sha = m$sha[3L]))
s <- fhirstack:::.stack_assess(m, meta)
stopifnot(identical(s$status,
                    c("exact_version", "exact_commit", "exact_commit", "missing")),
          all(s$ready[1:3]), !s$ready[4L])
full <- meta
full$fhircore <- list(package = "fhircore", version = "0.0.0.9000", owner = "f-slg", repo = "fhircore", sha = m$sha[4L])
stopifnot(all(fhirstack:::.stack_assess(m, full)$ready))
bad <- meta
bad$fhirviews$version <- "0.6.0"
bad$fhirbuild$sha <- "0000000000000000000000000000000000000000"
bad$fhiretl$owner <- "another"
s <- fhirstack:::.stack_assess(m, bad)
stopifnot(identical(s$status,
                    c("version_mismatch", "commit_mismatch", "commit_mismatch", "missing")))
bad <- meta
bad$fhirbuild$sha <- NA_character_
bad$fhiretl <- list(invalid = TRUE)
s <- fhirstack:::.stack_assess(m, bad)
stopifnot(s$status[2L] == "unverified_commit", s$status[3L] == "invalid_metadata")
before <- loadedNamespaces()
blank_library <- tempfile("fhirstack-empty-")
dir.create(blank_library)
s <- stack_status(blank_library)
check <- stack_check(blank_library)
stopifnot(all(s$status[1:3] == "missing"), !check$baseline_ready,
          !check$full_stack_ready, identical(check$status, s),
          inherits(try(stack_check(blank_library, strict = TRUE), silent = TRUE),
                   "try-error"))
unlink(blank_library)
plan <- stack_install_plan()
code <- stack_install_plan(commands = TRUE)
stopifnot(!"command" %in% names(plan), nrow(code) == 4L,
          grepl(m$sha[4L], code$command[4L], fixed = TRUE), all(grepl("upgrade", code$command[1:3])))
stopifnot(!any(setdiff(loadedNamespaces(), before) %in% m$package))
demo <- stack_demo()
stopifnot(identical(demo$status, "dry_run"), !demo$remote_writes)
stopifnot(inherits(try(stack_demo(NA), silent = TRUE), "try-error"),
          inherits(try(stack_install_plan("yes"), silent = TRUE), "try-error"))
if (identical(Sys.getenv("FHIRSTACK_RUN_INTEGRATION"), "true")) {
  result <- stack_demo(run = TRUE)
  stopifnot(result$status == "verified_synthetic", result$first == "committed",
            result$repeated == "unchanged", nrow(result$rows) == 2L,
            !result$remote_writes)
}

# Exercise installed DESCRIPTION parsing as well as simulated metadata.
self <- fhirstack:::.stack_metadata("fhirstack", .libPaths())
stopifnot(identical(self$package, "fhirstack"), identical(self$version, as.character(utils::packageVersion("fhirstack"))))

# DCF matrix indexing and callers may preserve scalar names. Compare values.
named <- meta
named$fhirviews$package <- c(Package = "fhirviews")
named$fhirviews$version <- c(Version = "0.5.1")
stopifnot(fhirstack:::.stack_assess(m, named)$ready[[1L]])
