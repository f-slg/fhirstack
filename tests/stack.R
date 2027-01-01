library(fhirstack)
m <- stack_manifest()
stopifnot(identical(m$package, c("fhirviews", "fhirbuild", "fhiretl", "fhircore",
                                 "fhirsafe", "fhircdm")),
          all(grepl("^[0-9a-f]{40}$", m$sha[m$source == "github"])),
          identical(m$required, rep(c(TRUE, FALSE), each = 3L)))
meta <- list(
  fhirviews = list(package = "fhirviews", version = "0.5.1"),
  fhirbuild = list(package = "fhirbuild", version = "0.2.0",
                   owner = "f-slg", repo = "fhirbuild", sha = m$sha[2L]),
  fhiretl = list(package = "fhiretl", version = "0.2.0",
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

# The parser must also read a real installed package.
self <- fhirstack:::.stack_metadata("fhirstack", .libPaths())
stopifnot(identical(self$package, "fhirstack"),
          identical(self$version, as.character(utils::packageVersion("fhirstack"))))

# Installed metadata must give plain, unnamed text.
stopifnot(all(vapply(fhirstack:::.stack_metadata("stats", NULL)[c("package", "version")],
                     function(x) is.null(names(x)), logical(1))),
          !identical(fhirstack:::.stack_metadata("stats", NULL)$version, NA_character_))

# Exact metadata and the runtime check answer separate questions. Planning
# must work on a machine with no companion packages installed.
before <- loadedNamespaces()
local_plan <- stack_verify_local()
stopifnot(identical(local_plan$status, "dry_run"), !local_plan$remote_writes,
          identical(local_plan$prerequisites, c(m$package, "DBI", "RSQLite")),
          !any(setdiff(loadedNamespaces(), before) %in% m$package),
          inherits(try(stack_verify_local(NA), silent = TRUE), "try-error"),
          inherits(try(stack_verify_local(1), silent = TRUE), "try-error"),
          inherits(try(fhirstack:::.stack_require_local("not.a.fhir.package"),
                       silent = TRUE), "try-error"))
stopifnot(identical(fhirviews_status("999999999999999.1")$status, "invalid_metadata"),
          identical(fhirviews_status("0.6.0\nX")$status, "invalid_metadata"))
# Build a disposable metadata fixture, never install it or load its namespace.
local({
  lib <- tempfile("stack-description-")
  dir.create(lib)
  on.exit(unlink(lib, recursive = TRUE))
  for (i in seq_len(nrow(m))) {
    path <- file.path(lib, m$package[i])
    dir.create(path)
    writeLines(c(paste("Package:", m$package[i]), paste("Version:", m$version[i]),
                 paste("RemoteRepo:", m$package[i]), "RemoteUsername: f-slg",
                 paste("RemoteSha:", m$sha[i])), file.path(path, "DESCRIPTION"))
  }
  exact <- stack_check(lib, strict = TRUE)
  stopifnot(exact$baseline_exact, exact$full_stack_exact, exact$full_stack_ready)
  writeLines(c("Package: fhirviews", "Version: 0.10.0"),
             file.path(lib, "fhirviews", "DESCRIPTION"))
  newer <- stack_check(lib, strict = TRUE)
  stopifnot(newer$baseline_ready, newer$full_stack_ready,
            !newer$baseline_exact, !newer$full_stack_exact)
})

# Exercise the checks even when the six companion packages are absent.
local({
  fails <- function(expr) stopifnot(inherits(try(force(expr), silent = TRUE), "try-error"))
  check_links <- fhirstack:::.stack_check_links
  keys <- c("Patient/P", "Encounter/V", "Observation/M")
  links <- data.frame(source = keys[c(2, 3, 3)],
                      path = c("subject.reference", "subject.reference", "encounter.reference"),
                      target = keys[c(1, 1, 2)], resolution = "local")
  check_links(links[3:1, ], keys)
  check_links(cbind(level = "resource", links, resolved_key = links$target), keys)
  for (column in names(links)) fails(check_links(links[setdiff(names(links), column)], keys))
  fails(check_links(links[c(1, 1, 1), ], keys))
  for (column in names(links)) {
    wrong <- links
    wrong[[column]][1L] <- "other"
    fails(check_links(wrong, keys))
  }

  counts <- fhirstack:::.stack_preview_counts
  preview <- list(accepted = TRUE, manifest = list(complete_cdm = FALSE),
                  tables = list(PERSON = data.frame(person_id = 1L),
                    VISIT_OCCURRENCE = data.frame(visit_occurrence_id = 2L, person_id = 1L),
                    MEASUREMENT = data.frame(measurement_id = 3L, person_id = 1L,
                                             visit_occurrence_id = 2L, value_as_number = 12)))
  stopifnot(identical(counts(preview), c(PERSON = 1L, VISIT_OCCURRENCE = 1L, MEASUREMENT = 1L)))
  for (column in names(preview$tables$MEASUREMENT)) {
    wrong <- preview
    wrong$tables$MEASUREMENT[[column]] <- NULL
    fails(counts(wrong))
  }
  wrong <- preview
  wrong$tables$MEASUREMENT$value_as_number <- "12"
  fails(counts(wrong))
  wrong <- preview
  wrong$tables$VISIT_OCCURRENCE$person_id <- 9L
  fails(counts(wrong))
  wrong <- preview
  wrong$tables$PERSON$person_id <- NA_integer_
  fails(counts(wrong))

  check_sql <- fhirstack:::.stack_check_snapshot
  rows <- data.frame(patient = "P", visit = "V", amount = 12)
  state <- list(run_id = "abc", columns = names(rows), fhir_types = c("id", "id", "decimal"),
                resources = 3L, rows = 1L)
  loaded <- list(status = "committed", manifest = state)
  ids <- c("P", "V", "M")
  snapshot <- list(checkpoint = state, rows = rows)
  check_sql(snapshot, loaded, ids, 12)
  for (value in list(NULL, "12", 13)) {
    wrong <- snapshot
    wrong$rows$amount <- value
    fails(check_sql(wrong, loaded, ids, 12))
  }
  for (field in names(state)) {
    wrong <- snapshot
    wrong$checkpoint[[field]] <- NULL
    fails(check_sql(wrong, loaded, ids, 12))
  }
})

if (identical(Sys.getenv("FHIRSTACK_VERIFY_LOCAL"), "true")) {
  result <- stack_verify_local(run = TRUE)
  stopifnot(identical(result$status, "verified_local"), identical(result$resources, 3L),
            identical(result$references, 3L),
            identical(result$cdm_rows, c(PERSON = 1L, VISIT_OCCURRENCE = 1L, MEASUREMENT = 1L)),
            identical(result$sqlite, list(first = "committed", repeated = "unchanged",
                                          rows = 1L, rollback = TRUE, input_rejected = TRUE)),
            identical(result$remote_writes, FALSE), identical(result$metadata, stack_check()))
  # An id alone cannot prove that a protected target kept its resource type.
  resources <- getExportedValue("fhircdm", "omop_demo_resources")()
  keys <- c("Patient/DEMO-P", "Encounter/DEMO-V", "Observation/DEMO-M")
  check_graph <- fhirstack:::.stack_check_resources
  check_graph(resources, keys)
  # A protected file has its lines in a random order.
  for (order in list(c(3L, 1L, 2L), c(2L, 3L, 1L))) check_graph(resources[order], keys)
  for (bad in list(resources[-3L], resources[c(1L, 2L, 3L, 3L)])) {
    stopifnot(inherits(try(check_graph(bad, keys), silent = TRUE), "try-error"))
  }
  wrong <- resources
  wrong[[1L]]$resourceType <- "Practitioner"
  stopifnot(inherits(try(check_graph(wrong, keys), silent = TRUE), "try-error"))
  wrong <- resources
  wrong[[3L]]$encounter$reference <- "Encounter/DEMO-other"
  stopifnot(inherits(try(check_graph(wrong, keys), silent = TRUE), "try-error"))
}
