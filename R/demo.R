.stack_require_local <- function(packages) {
  # Use the same library order as stack_status(), including in a session
  # that already loaded a different copy of one of the packages.
  visible <- function(p) find.package(p, lib.loc = .libPaths(), quiet = TRUE)
  paths <- lapply(packages, visible)
  if (any(!lengths(paths))) {
    stop("Missing local packages: ", paste(packages[!lengths(paths)], collapse = ", "),
         call. = FALSE)
  }
  for (i in seq_along(packages)) {
    p <- packages[[i]]
    if (p %in% loadedNamespaces()) {
      loaded <- getNamespaceInfo(asNamespace(p), "path")
      if (!identical(normalizePath(loaded), normalizePath(paths[[i]]))) {
        stop("Restart R with the selected library before running the example.", call. = FALSE)
      }
    }
  }
  missing <- packages[!vapply(packages, requireNamespace, logical(1L), quietly = TRUE)]
  if (length(missing)) {
    stop("Cannot load local packages: ", paste(missing, collapse = ", "), call. = FALSE)
  }
}

# Explicit opt-in; default only returns the plan.
stack_demo <- function(run = FALSE) {
  if (!is.logical(run) || length(run) != 1L || is.na(run)) {
    stop("run must be TRUE or FALSE.", call. = FALSE)
  }
  if (!run) {
    return(list(status = "dry_run",
                stages = c("Construct two synthetic Patient resources",
                           "Check resource identity graph",
                           "Write temporary NDJSON",
                           "Project a ViewDefinition into in-memory SQLite",
                           "Verify committed snapshot and idempotent repeat"),
                remote_writes = FALSE,
                prerequisites = c("fhirviews, pinned or newer",
                                  "Pinned fhirbuild and fhiretl",
                                  "DBI", "RSQLite")))
  }
  stack_check(strict = TRUE)
  required <- stack_manifest()$package[stack_manifest()$required]
  .stack_require_local(c(required, "DBI", "RSQLite"))
  build_mapping <- getExportedValue("fhirbuild", "build_mapping")
  build_source <- getExportedValue("fhirbuild", "build_source")
  build_graph <- getExportedValue("fhirbuild", "build_graph")
  build_write <- getExportedValue("fhirbuild", "build_write")
  etl_run <- getExportedValue("fhiretl", "etl_run")
  etl_checkpoint <- getExportedValue("fhiretl", "etl_checkpoint")

  synthetic <- data.frame(patient_id = c("stack-demo-p1", "stack-demo-p2"),
                          stringsAsFactors = FALSE)
  source <- build_source(synthetic, build_mapping("Patient",
                                                    fields = c(id = "patient_id")))
  graph <- build_graph(list(patients = source))
  ndjson <- tempfile("fhirstack-", fileext = ".ndjson")
  on.exit(unlink(ndjson), add = TRUE)
  build_write(graph, ndjson)
  view <- system.file("extdata", "patient-id-view.json",
                      package = "fhirstack", mustWork = TRUE)
  con <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  on.exit(DBI::dbDisconnect(con), add = TRUE)
  first <- etl_run(ndjson, view, con, "patients", batch_size = 1L)
  rows <- DBI::dbReadTable(con, "patients")
  second <- etl_run(ndjson, view, con, "patients", batch_size = 1L)
  checkpoint <- etl_checkpoint(con, "patients")
  stopifnot(identical(first$status, "committed"),
            identical(second$status, "unchanged"),
            nrow(rows) == 2L, setequal(rows$id, synthetic$patient_id))
  list(status = "verified_synthetic", first = first$status,
       repeated = second$status, rows = rows,
       checkpoint = checkpoint, remote_writes = FALSE)
}
