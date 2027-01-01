# This fixture is synthetic throughout. The CDM preview needs DEMO- identities.
# In the SQLite branch only pseudonyms cross the projection boundary.
.stack_family_graph <- function(amount = "12") {
  build_mapping <- getExportedValue("fhirbuild", "build_mapping")
  build_source <- getExportedValue("fhirbuild", "build_source")
  build_graph <- getExportedValue("fhirbuild", "build_graph")
  base <- "https://example.invalid/omop-preview/"
  p <- build_source(data.frame(id = "DEMO-P", gender = "female", birth = "2000-02-29"),
    build_mapping("Patient", c(id = "id", gender = "gender", birthDate = "birth")))
  v <- build_source(data.frame(id = "DEMO-V", patient = "DEMO-P"),
    build_mapping("Encounter", c(id = "id", "subject.reference" = "patient"),
      constants = list(status = "finished", "class.system" = paste0(base, "visit-class"),
                       "class.version" = "DEMO-V1", "class.code" = "DEMO-VISIT",
                       "period.start" = "2026-01-01", "period.end" = "2026-01-01"),
      references = c("subject.reference" = "Patient")))
  o <- build_source(data.frame(id = "DEMO-M", patient = "DEMO-P", visit = "DEMO-V", amount = amount),
    build_mapping("Observation", c(id = "id", "subject.reference" = "patient",
                                   "encounter.reference" = "visit", "valueQuantity.value" = "amount"),
      constants = list(status = "final", "code.coding[0].system" = paste0(base, "lab-code"),
                       "code.coding[0].version" = "DEMO-V1", "code.coding[0].code" = "DEMO-LAB",
                       effectiveDateTime = "2026-01-01T12:00:00Z",
                       "valueQuantity.unit" = "DEMO-UNIT", "valueQuantity.code" = "DEMO-UNIT",
                       "valueQuantity.system" = paste0(base, "unit")),
      references = c("subject.reference" = "Patient", "encounter.reference" = "Encounter")))
  build_graph(list(patient = p, encounter = v, observation = o))
}

.stack_local_read <- function(path) {
  resources <- if ("fhir_resources_strict" %in% getNamespaceExports("fhirviews")) {
    getExportedValue("fhirviews", "fhir_resources_strict")(path, source = "file")
  } else {
    getExportedValue("fhirviews", "fhir_recursos")(path)
  }
  lapply(resources, identity)
}

.stack_check_links <- function(links, keys) {
  # Compare the three edges as a set. Field order in JSON can vary by engine.
  # fhirbuild may describe each edge with more columns than these four.
  expected <- data.frame(source = keys[c(2L, 3L, 3L)],
                         path = c("subject.reference", "subject.reference", "encounter.reference"),
                         target = keys[c(1L, 1L, 2L)], resolution = "local")
  ordered <- function(x) {
    x <- x[order(x[["source"]], x[["path"]], method = "radix"), , drop = FALSE]
    row.names(x) <- NULL
    x
  }
  stopifnot(is.data.frame(links), all(names(expected) %in% names(links)))
  stopifnot(identical(ordered(links[names(expected)]), ordered(expected)))
}

.stack_check_resources <- function(resources, keys) {
  core_identity <- getExportedValue("fhircore", "core_identity")
  core_reference <- getExportedValue("fhircore", "core_reference")
  actual <- vapply(resources, function(x) core_identity(x)[["local_key"]], character(1))
  # fhirsafe writes the lines in a random order: compare the set, then sort it.
  stopifnot(length(actual) == length(keys), !anyDuplicated(actual), setequal(actual, keys))
  resources <- resources[match(keys, actual)]
  links <- list(resources[[2L]][["subject"]], resources[[3L]][["subject"]],
                resources[[3L]][["encounter"]])
  targets <- vapply(links, function(link) {
    ref <- core_reference(link)
    target <- paste(ref[["resource_type"]], ref[["id"]], sep = "/")
    stopifnot(identical(ref[["kind"]], "relative"), identical(link[["reference"]], target))
    target
  }, character(1))
  stopifnot(identical(targets, keys[c(1L, 1L, 2L)]))
}

.stack_preview <- function(resources) {
  vocabulary <- getExportedValue("fhircdm", "omop_synthetic_vocabulary")()
  preview <- getExportedValue("fhircdm", "omop_preview")
  provenance <- list(system = "https://example.invalid/omop-preview/provenance",
                     version = "DEMO-V1", code = "DEMO-EXTRACT")
  result <- preview(resources, vocabulary, vocabulary$version, vocabulary$sha256,
                    "demo-fhirstack", provenance)
  .stack_preview_counts(result)
}

.stack_preview_counts <- function(result) {
  tables <- result[["tables"]]
  counts <- vapply(tables, nrow, integer(1))
  stopifnot(identical(result[["accepted"]], TRUE),
            identical(result[["manifest"]][["complete_cdm"]], FALSE),
            identical(counts, c(PERSON = 1L, VISIT_OCCURRENCE = 1L, MEASUREMENT = 1L)))
  person <- tables[["PERSON"]][["person_id"]]
  visit <- tables[["VISIT_OCCURRENCE"]]
  measure <- tables[["MEASUREMENT"]]
  visit_id <- visit[["visit_occurrence_id"]]
  measure_id <- measure[["measurement_id"]]
  valid_id <- function(x) is.integer(x) && length(x) == 1L && isTRUE(x > 0L)
  stopifnot(valid_id(person), valid_id(visit_id), valid_id(measure_id),
            !anyDuplicated(c(person, visit_id, measure_id)),
            identical(visit[["person_id"]], person),
            identical(measure[["person_id"]], person),
            identical(measure[["visit_occurrence_id"]], visit_id),
            identical(measure[["value_as_number"]], 12))
  counts
}

.stack_check_snapshot <- function(snapshot, load, ids, amount) {
  state <- snapshot[["checkpoint"]]
  run_id <- state[["run_id"]]
  expected <- data.frame(patient = ids[[1L]], visit = ids[[2L]], amount = amount)
  stopifnot(identical(load[["status"]], "committed"),
            is.character(run_id), length(run_id) == 1L, !is.na(run_id), nzchar(run_id),
            identical(run_id, load[["manifest"]][["run_id"]]),
            identical(state[["resources"]], 3L), identical(state[["rows"]], 1L),
            identical(state[["columns"]], names(expected)),
            identical(state[["fhir_types"]], c("id", "id", "decimal")),
            identical(snapshot[["rows"]], expected))
}

.stack_project <- function(path, replacement, ids) {
  etl_run <- getExportedValue("fhiretl", "etl_run")
  checkpoint <- getExportedValue("fhiretl", "etl_checkpoint")
  con <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  on.exit(DBI::dbDisconnect(con))
  view <- list(resourceType = "ViewDefinition", status = "active", resource = "Observation",
               select = list(list(column = list(
                 list(name = "patient", path = "subject.getReferenceKey(Patient)", type = "id"),
                 list(name = "visit", path = "encounter.getReferenceKey(Encounter)", type = "id"),
                 list(name = "amount", path = "value.ofType(Quantity).value", type = "decimal")))))
  load <- function(file, replace = FALSE) etl_run(file, view, con, "measures",
                                                batch_size = 1L, replace = replace)
  snapshot <- function() list(checkpoint = checkpoint(con, "measures"),
                              rows = DBI::dbReadTable(con, "measures"))
  first <- load(path)
  before <- snapshot()
  .stack_check_snapshot(before, first, ids, 12)
  again <- load(path)
  stopifnot(identical(again[["status"]], "unchanged"),
            identical(again[["manifest"]], before[["checkpoint"]]),
            identical(snapshot(), before))

  # fhiretl inserts its checkpoint after swapping in the staged table. Fail
  # that insert on this private connection, then check both objects survived.
  DBI::dbExecute(con, paste(
    "CREATE TEMP TRIGGER reject_checkpoint BEFORE INSERT ON main._fhiretl_state",
    "WHEN NEW.target = 'measures' BEGIN SELECT RAISE(ABORT, 'synthetic failure'); END"))
  rollback <- tryCatch({
    load(replacement, TRUE)
    FALSE
  }, fhiretl_error = function(e) identical(e[["phase"]], "publish"))
  stopifnot(rollback, identical(snapshot(), before))
  DBI::dbExecute(con, "DROP TRIGGER temp.reject_checkpoint")

  # Retry the identical input without the trigger to prove it really changes
  # the projection. A malformed fourth line is an independent input error.
  changed <- load(replacement, TRUE)
  after <- snapshot()
  .stack_check_snapshot(after, changed, ids, 13)
  stopifnot(!identical(after$checkpoint$run_id, before$checkpoint$run_id))
  cat("{invalid-json}\n", file = replacement, append = TRUE)
  input_rejected <- tryCatch({
    load(replacement, TRUE)
    FALSE
  }, fhiretl_error = function(e) {
    identical(e[["phase"]], "input") && identical(e[["file_index"]], 1L) &&
      identical(e[["line"]], 4)
  })
  stopifnot(input_rejected, identical(snapshot(), after))
  list(first = first$status, repeated = again$status, rows = nrow(before$rows),
       rollback = rollback, input_rejected = input_rejected)
}

stack_verify_local <- function(run = FALSE) {
  if (!is.logical(run) || length(run) != 1L || is.na(run)) {
    stop("run must be TRUE or FALSE.", call. = FALSE)
  }
  packages <- c(stack_manifest()$package, "DBI", "RSQLite")
  if (!run) {
    return(list(status = "dry_run", prerequisites = packages, remote_writes = FALSE,
                stages = c("Build a linked synthetic Patient, Encounter and Observation",
                           "Compare resource identities and references after NDJSON round-trip",
                           "Check three related synthetic OMOP table previews",
                           "Pseudonymize resources and check the same links in SQLite",
                           "Verify replay and rollback after a checkpoint write failure",
                           "Retry the changed measurement and reject malformed input")))
  }
  .stack_require_local(packages)
  metadata <- stack_check()
  manifest <- getExportedValue("fhirbuild", "build_manifest")
  write_graph <- getExportedValue("fhirbuild", "build_write")
  safe_key <- getExportedValue("fhirsafe", "safe_key")
  safe_id <- getExportedValue("fhirsafe", "safe_id")
  protect <- getExportedValue("fhirsafe", "safe_ndjson")

  original <- tempfile("stack-source-", fileext = ".ndjson")
  protected <- tempfile("stack-protected-", fileext = ".ndjson")
  replacement <- tempfile("stack-replacement-", fileext = ".ndjson")
  on.exit(unlink(c(original, protected, replacement)))
  graph <- .stack_family_graph()
  info <- manifest(graph)
  write_graph(graph, original)
  data <- .stack_local_read(original)
  keys <- c("Patient/DEMO-P", "Encounter/DEMO-V", "Observation/DEMO-M")
  links <- info[["references"]]
  stopifnot(identical(keys, info[["resources"]][["key"]]))
  .stack_check_links(links, keys)
  .stack_check_resources(data, keys)
  cdm <- .stack_preview(data)

  key <- safe_key()
  ids <- vapply(data, function(x) safe_id(x[["resourceType"]], x[["id"]], key), character(1))
  stopifnot(!anyDuplicated(ids), !any(ids %in% vapply(data, `[[`, "", "id")))
  masked_keys <- paste(c("Patient", "Encounter", "Observation"), ids, sep = "/")
  protect(original, protected, key, today = as.Date("2026-01-02"))
  .stack_check_resources(.stack_local_read(protected), masked_keys)

  write_graph(.stack_family_graph(amount = "13"), original, overwrite = TRUE)
  protect(original, replacement, key, today = as.Date("2026-01-02"))
  .stack_check_resources(.stack_local_read(replacement), masked_keys)
  sqlite <- .stack_project(protected, replacement, ids)
  list(status = "verified_local", resources = length(keys), references = nrow(links),
       cdm_rows = cdm, sqlite = sqlite, metadata = metadata, remote_writes = FALSE)
}
