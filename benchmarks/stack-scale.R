# Reproducible synthetic end-to-end gate; no external data or FHIR requests.
library(fhirstack)
args <- commandArgs(trailingOnly = TRUE)
if (!length(args)) args <- c("1000", "10000")
if (!all(args %in% c("1000", "10000", "100000", "1000000"))) {
  stop("Allowed sizes: 1000, 10000, 100000, 1000000.")
}
sizes <- unique(as.integer(args))
if (any(sizes > 10000L) && !identical(Sys.getenv("FHIRSTACK_ALLOW_LARGE"), "true")) {
  stop("Large tests require FHIRSTACK_ALLOW_LARGE=true.")
}
print(stack_status(), row.names = FALSE)
stopifnot(stack_check(strict = TRUE)$full_stack_ready)
# Require a fresh process so that inspected metadata is the loaded version.
stopifnot(!any(stack_manifest()$package %in% loadedNamespaces()))
suppressPackageStartupMessages(library(DBI))
suppressPackageStartupMessages(library(RSQLite))
clock <- function() unname(proc.time()[["elapsed"]])
check <- function(value, message) if (!isTRUE(value)) stop(message, call. = FALSE)
run_case <- function(n, seed = 20261226L, batch = 1000L) {
  set.seed(seed)
  ids <- sprintf("synthetic-%09d", sample.int(n))
  input <- data.frame(patient_id = ids, stringsAsFactors = FALSE)
  root <- tempfile("fhirstack-scale-")
  stopifnot(dir.create(root, mode = "0700"))
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  out <- file.path(root, "patients.ndjson")
  bad <- file.path(root, "malformed.ndjson")
  con <- DBI::dbConnect(RSQLite::SQLite(), file.path(root, "analytics.sqlite"))
  on.exit(DBI::dbDisconnect(con), add = TRUE, after = FALSE)
  view <- system.file("extdata", "patient-id-view.json", package = "fhirstack",
                      mustWork = TRUE)
  total <- clock()
  start <- clock()
  source <- fhirbuild::build_source(input, fhirbuild::build_mapping("Patient", fields = c(id = "patient_id")))
  graph <- fhirbuild::build_graph(list(patients = source))
  identities <- fhirbuild::build_manifest(graph)$resources$key
  check(length(identities) == n && !anyDuplicated(identities) &&
          setequal(identities, paste0("Patient/", ids)), "Graph identity reconciliation failed.")
  build_seconds <- clock() - start
  start <- clock()
  fhirbuild::build_write(graph, out)
  ndjson_bytes <- unname(file.info(out)$size)
  write_seconds <- clock() - start
  rm(graph, source, identities)
  invisible(gc())
  start <- clock()
  first <- fhiretl::etl_run(out, view, con, "patients", batch_size = batch)
  load_seconds <- clock() - start
  rows <- DBI::dbReadTable(con, "patients")
  cp <- fhiretl::etl_checkpoint(con, "patients")
  check(identical(first$status, "committed") && isTRUE(cp$rows == n) &&
          isTRUE(cp$resources == n) && nrow(rows) == n &&
          !anyDuplicated(rows$id) && setequal(rows$id, ids),
        "NDJSON ingestion/typed SQLite identity reconciliation failed.")
  start <- clock()
  repeated <- fhiretl::etl_run(out, view, con, "patients", batch_size = batch)
  repeat_seconds <- clock() - start
  check(identical(repeated$status, "unchanged") &&
          identical(repeated$manifest$run_id, first$manifest$run_id) &&
          nrow(DBI::dbReadTable(con, "patients")) == n,
        "Idempotent checkpoint replay failed.")
  # A malformed input must fail and leave the committed snapshot unchanged.
  writeLines("{not-valid-json", bad)
  rejected <- tryCatch({
    fhiretl::etl_run(bad, view, con, "patients", batch_size = batch, replace = TRUE)
    FALSE
  }, error = function(e) inherits(e, "fhiretl_error"))
  after <- fhiretl::etl_checkpoint(con, "patients")
  check(rejected && identical(after$run_id, cp$run_id) &&
          identical(DBI::dbReadTable(con, "patients"), rows),
        "Malformed replacement failed to preserve prior checkpoint and snapshot.")
  # Duplicate source identities must be rejected before serialization.
  dup <- data.frame(patient_id = c(ids[[1L]], ids[[1L]]), stringsAsFactors = FALSE)
  duplicate_rejected <- tryCatch({
    fhirbuild::build_graph(list(patients = fhirbuild::build_source(
      dup, fhirbuild::build_mapping("Patient", fields = c(id = "patient_id")))))
    FALSE
  }, error = function(e) {
    # The pinned fhirviews constructor rejects same-table duplicates first.
    inherits(e, "fhirbuild_identity_error") ||
      (inherits(e, "fhirviews_error_mapeo") && identical(e$campo, "id") &&
         grepl("unico", conditionMessage(e), fixed = TRUE))
  })
  check(duplicate_rejected, "Duplicate source identities were not rejected.")
  cross_source_rejected <- tryCatch({
    mapping <- fhirbuild::build_mapping("Patient", fields = c(id = "patient_id"))
    one <- fhirbuild::build_source(dup[1L, , drop = FALSE], mapping)
    fhirbuild::build_graph(list(source_a = one, source_b = one))
    FALSE
  }, error = function(e) inherits(e, "fhirbuild_identity_error"))
  check(cross_source_rejected, "Cross-source duplicate identities were not rejected.")
  data.frame(seed = seed, input_rows = n, graph_identities = n,
             ndjson_bytes = ndjson_bytes, extracted_rows = nrow(rows),
             checkpoint_resources = cp$resources, checkpoint_rows = cp$rows,
             batch_size = batch, build_seconds = build_seconds,
             write_seconds = write_seconds, etl_seconds = load_seconds,
             repeat_seconds = repeat_seconds, total_seconds = clock() - total,
             duplicate_rejected = duplicate_rejected,
             cross_source_rejected = cross_source_rejected,
             rollback_preserved = rejected, replay_status = repeated$status,
             status = "PASS", stringsAsFactors = FALSE)
}
cat("R:", R.version.string, "\n")
print(stack_status()[, c("package", "installed_version", "installed_sha", "status")],
      row.names = FALSE)
# Fail immediately if any correctness gate fails; never print PASS for a failed run.
for (n in sizes) {
  result <- run_case(n)
  print(result, row.names = FALSE)
}
