library(fhirstack)
m <- stack_manifest()
stopifnot(identical(m$package, c("fhirviews", "fhirbuild", "fhiretl", "fhircore",
                                 "fhirsafe", "fhircdm")),
          all(grepl("^[0-9a-f]{40}$", m$sha[m$source == "github"])),
          identical(m$required, rep(c(TRUE, FALSE), each = 3L)))
meta <- list(
  fhirviews = list(package = "fhirviews", version = "0.5.1"),
  fhirbuild = list(package = "fhirbuild", version = "0.1.0.9000",
                   owner = "f-slg", repo = "fhirbuild", sha = m$sha[2L]),
  fhiretl = list(package = "fhiretl", version = "0.0.0.9000",
                 owner = "f-slg", repo = "fhiretl", sha = m$sha[3L]))
s <- fhirstack:::.stack_assess(m, meta)
stopifnot(identical(s$status,
                    c("exact_version", "exact_commit", "exact_commit",
                      rep("missing", 3L))),
          identical(s$ready, m$required))
full <- lapply(seq_len(nrow(m)), function(i) {
  list(package = m$package[i], version = m$version[i], owner = "f-slg",
       repo = m$package[i], sha = m$sha[i])
})
names(full) <- m$package
stopifnot(all(fhirstack:::.stack_assess(m, full)$ready))
# A newer fhirviews is accepted but is not called exact.
fhirviews_status <- function(version) {
  meta$fhirviews$version <- version
  fhirstack:::.stack_assess(m, meta)[1L, c("status", "ready")]
}
for (version in c("0.6.0", "0.6.0.9000", "0.10.0")) {
  s <- fhirviews_status(version)
  stopifnot(s$status == "newer_version", s$ready)
}
s <- fhirviews_status("0.5.0")
stopifnot(s$status == "version_mismatch", !s$ready)
s <- fhirviews_status("not a version")
stopifnot(s$status == "invalid_metadata", !s$ready)
# A newer GitHub package does not replace its pinned commit.
bad <- full
bad$fhirbuild$version <- "9.0.0"
stopifnot(fhirstack:::.stack_assess(m, bad)$status[2L] == "version_mismatch")
bad <- meta
bad$fhirviews$version <- "0.5.0"
bad$fhirbuild$sha <- "0000000000000000000000000000000000000000"
bad$fhiretl$owner <- "another"
s <- fhirstack:::.stack_assess(m, bad)
stopifnot(identical(s$status,
                    c("version_mismatch", "commit_mismatch", "commit_mismatch",
                      rep("missing", 3L))))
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
stopifnot(!"command" %in% names(plan), identical(code$package, m$package),
          identical(code$command[1L],
                    'remotes::install_version("fhirviews", version = "0.5.1", upgrade = "never")'),
          identical(code$command[-1L],
                    paste0('remotes::install_github("f-slg/', m$package[-1L], "@",
                           m$sha[-1L], '", upgrade = "never")')),
          identical(plan$action, rep(c("Install exact CRAN version",
                                       "Install pinned GitHub commit"), c(1L, 5L))))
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

# Installed metadata must give plain, unnamed text.
stopifnot(all(vapply(fhirstack:::.stack_metadata("stats", NULL)[c("package", "version")],
                     function(x) is.null(names(x)), logical(1))),
          !identical(fhirstack:::.stack_metadata("stats", NULL)$version, NA_character_))
