# Independent opt-in lanes. No fallback to stable versions or unverified branches.
library(fhirstack)
args <- commandArgs(trailingOnly = TRUE)
if (!identical(Sys.getenv("FHIRSTACK_CANDIDATE_MATRIX"), "true") ||
    length(args) < 1L || !args[[1L]] %in% c("A", "B")) {
  stop("Explicit opt-in is required: FHIRSTACK_CANDIDATE_MATRIX=true and lane A or B.")
}
views_sha <- "672ada20e29a878cd34ea05a5efcc4d6674c1f09"
build_compat_sha <- "0b63846e376386d972b1b949d51a46e2ad242637"
etl_sha <- "182bf872ccfc0873a0d487384e7444d93c758f78"
core_scoped_sha <- "44a44446e4394f3479cfeb49c63d64090505b1aa"
build_adapter_sha <- "b9336e8c866d26e28945c5294760065b5d10bef8"
core_adapter_sha <- "f6ba4d1fa2f8c6d10eb9d6bae46d33879b669fb8"
require_pin <- function(package, version, sha, api) {
  stopifnot(!package %in% loadedNamespaces())
  meta <- fhirstack:::.stack_metadata(package, .libPaths())
  stopifnot(identical(meta$package, package), identical(meta$version, version),
            identical(meta$owner, "f-slg"), identical(meta$repo, package),
            identical(meta$sha, sha))
  stopifnot(requireNamespace(package, quietly = TRUE),
            all(api %in% getNamespaceExports(package)),
            all(vapply(api, function(x) is.function(getExportedValue(package, x)), logical(1L))))
  cat(package, version, sha, "API/pin verified\n")
}
# Test exported API/pins before loading packages that import one another.
require_pin("fhirviews", "0.6.0.9000", views_sha,
            c("fhir_mapping_resources", "fhir_from_table"))
if (args[[1L]] == "A") {
  stopifnot(length(args) == 1L)
  require_pin("fhircore", "0.0.0.9000", core_scoped_sha,
              c("core_scoped_identity_ledger", "core_scoped_reference", "core_model_capabilities"))
  require_pin("fhirbuild", "0.1.0.9001", build_compat_sha,
              c("build_capabilities", "build_mapping", "build_source", "build_graph",
                "build_manifest", "build_write", "build_bundle_json"))
  require_pin("fhiretl", "0.0.0.9000", etl_sha,
              c("etl_preview_fhir", "etl_run", "etl_checkpoint"))
  # Same logical ID at different systems is explicitly *not* a merged patient.
  raw <- list(resourceType = "Patient", id = "local-123",
              meta = list(versionId = "1"))
  ledger <- fhircore::core_scoped_identity_ledger(list(raw, raw, raw),
    c("hospitalA", "hospitalB", "hospitalA"), c("4.0.1", "4.0.1", "5.0.0"))
  stopifnot(nrow(ledger) == 3L, length(unique(ledger$logical_key)) == 3L,
            all(ledger$cross_source_local_ambiguity),
            all(ledger$cross_release_local_ambiguity),
            !any(ledger$patient_equivalence_established))
  a <- fhircore::core_scoped_reference("Patient/local-123/_history/1", "hospitalA")
  b <- fhircore::core_scoped_reference("Patient/local-123/_history/1", "hospitalB")
  stopifnot(!identical(a$version_key, b$version_key))
  mapping <- fhirbuild::build_mapping("Patient", fields = c(id = "id"))
  one <- fhirbuild::build_source(data.frame(id = "local-123"), mapping)
  duplicate <- tryCatch({
    fhirbuild::build_graph(list(hospitalA = one, hospitalB = one)); FALSE
  }, error = function(e) inherits(e, "fhirbuild_identity_error"))
  stopifnot(duplicate)
  # Caller-defined synthetic global IDs: no automatic identity policy/remapping.
  cap <- fhirbuild::build_capabilities()
  stopifnot(nrow(cap) == 143L, sum(cap$level == "verified") == 19L,
            sum(cap$level == "general") == 124L,
            !any(cap$resource %in% c("Bundle", "Parameters", "Binary")))
  pa <- fhirbuild::build_source(data.frame(id = "a-p1"), mapping)
  pb <- fhirbuild::build_source(data.frame(id = "b-p1"), mapping)
  med <- fhirbuild::build_source(
    data.frame(id = "a-med1", subject = "a-p1", drug = "Synthetic medication"),
    fhirbuild::build_mapping("MedicationRequest",
      fields = c(id = "id", "subject.reference" = "subject", "medicationCodeableConcept.text" = "drug"),
      constants = list(status = "active", intent = "order"),
      references = c("subject.reference" = "Patient")))
  flag <- fhirbuild::build_source(
    data.frame(id = "b-flag1", subject = "b-p1", flag = "Synthetic flag", state = "active"),
    fhirbuild::build_mapping("Flag",
      fields = c(id = "id", "subject.reference" = "subject", "code.text" = "flag", status = "state"),
      references = c("subject.reference" = "Patient")))
  graph <- fhirbuild::build_graph(list(hospitalA = pa, hospitalB = pb, medication = med, flag = flag))
  manifest <- fhirbuild::build_manifest(graph)
  stopifnot(setequal(manifest$resources$key,
            c("Patient/a-p1","Patient/b-p1","MedicationRequest/a-med1","Flag/b-flag1")),
            nrow(manifest$references) == 2L, all(manifest$references$resolution == "local"),
            setequal(manifest$references$resolved_key, c("Patient/a-p1","Patient/b-p1")))
  exercise <- function() {
    con <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
    on.exit(DBI::dbDisconnect(con), add = TRUE)
    DBI::dbWriteTable(con, "fictional_a", data.frame(id = "a-p1"))
    DBI::dbWriteTable(con, "fictional_b", data.frame(id = "b-p1"))
    pins <- c(fhirviews = views_sha, fhirbuild = build_compat_sha)
    query <- "SELECT id FROM fictional_a UNION ALL SELECT id FROM fictional_b ORDER BY id"
    first <- fhiretl::etl_preview_fhir(con, query, mapping, batch_size = 1L,
      max_rows = 2L, dry_run = FALSE, target_fhir_version = "4.0.1", expected_engine_shas = pins)
    second <- fhiretl::etl_preview_fhir(con, query, mapping, batch_size = 2L,
      max_rows = 2L, dry_run = FALSE, previous = first$manifest,
      target_fhir_version = "4.0.1", expected_engine_shas = pins)
    stopifnot(identical(first$status, "offline-preview"), first$manifest$resources == 2,
              first$manifest$source_rows == 2, identical(second$reconciliation, "identical"),
              identical(first$manifest$engines$fhirviews$sha, views_sha),
              identical(first$manifest$engines$fhirbuild$sha, build_compat_sha))
    wrong <- tryCatch({
      invalid <- pins; invalid[1L] <- strrep("0", 40)
      fhiretl::etl_preview_fhir(con, query, mapping, dry_run = FALSE,
        expected_engine_shas = invalid); FALSE
    }, error = function(e) inherits(e, "fhiretl_error"))
    stopifnot(wrong)
    file <- tempfile("fhirstack-matrix-", fileext = ".ndjson")
    on.exit(unlink(file), add = TRUE)
    fhirbuild::build_write(graph, file)
    view <- system.file("extdata", "patient-id-view.json", package = "fhirstack", mustWork = TRUE)
    first <- fhiretl::etl_run(file, view, con, "analytics_patient", batch_size = 1L)
    again <- fhiretl::etl_run(file, view, con, "analytics_patient", batch_size = 1L)
    rows <- DBI::dbReadTable(con, "analytics_patient")
    stopifnot(identical(first$status, "committed"), identical(again$status, "unchanged"),
              first$manifest$resources == 4, first$manifest$rows == 2,
              nrow(rows) == 2L, setequal(rows$id, c("a-p1","b-p1")))
    bad <- tempfile("fhirstack-invalid-", fileext = ".ndjson")
    on.exit(unlink(bad), add = TRUE)
    writeLines("{invalid-json", bad)
    rejected <- tryCatch({
      fhiretl::etl_run(bad, view, con, "analytics_patient", batch_size = 1L, replace = TRUE); FALSE
    }, error = function(e) inherits(e, "fhiretl_error"))
    after <- fhiretl::etl_checkpoint(con, "analytics_patient")
    stopifnot(rejected, identical(after$run_id, first$manifest$run_id),
              identical(DBI::dbReadTable(con, "analytics_patient"), rows))
  }
  exercise()
  cat("Lane A PASS: 3 independent scoped keys, duplicate graph rejected, 143 declarations (19 verified/124 general), 4 mixed resources/2 resolved references, 2 DBI preview rows, 2 projected Patient rows, pinned-engine rejection, unchanged replay and rollback; no server transfer or clinical conformance.\n")
} else {
  stopifnot(length(args) == 3L, all(dir.exists(args[2:3])))
  require_pin("fhircore", "0.0.0.9000", core_adapter_sha,
              c("core_model_open", "core_model_elements", "core_observed_model_catalog"))
  require_pin("fhirbuild", "0.1.0.9001", build_adapter_sha,
              c("build_core_observed", "build_core_model", "build_core_catalog", "build_core_elements"))
  versions <- c("4.0.1", "5.0.0")
  concrete_counts <- c(146L, 158L)
  row_counts <- c(143L, 155L)
  abstract_counts <- c(2L, 4L)
  for (i in seq_along(versions)) {
    v <- versions[[i]]
    model <- fhirbuild::build_core_model(args[[i + 1L]], v, core_adapter_sha, max_cached = 2L)
    catalog <- fhirbuild::build_core_catalog(model)
    observed <- fhirbuild::build_core_observed(v, core_adapter_sha)
    fields <- c("resource_type", "abstract", "category")
    ordered <- function(z) {
      z <- z[order(z$resource_type, method = "radix"), fields]
      row.names(z) <- NULL
      z
    }
    stopifnot(identical(ordered(catalog), ordered(observed)),
              sum(!catalog$abstract) == concrete_counts[[i]],
              sum(catalog$category == "row_resource") == row_counts[[i]],
              sum(catalog$category == "special_payload") == 3L,
              sum(catalog$abstract) == abstract_counts[[i]])
    for (type in c("Patient", "Observation")) {
      el <- fhirbuild::build_core_elements(model, type)
      stopifnot(identical(el$resource_type, type), identical(el$version, v),
                identical(el$validation, "not_performed"), nrow(el$elements) > 0L)
      cat(v, type, nrow(el$elements), "base elements; validation not performed\n")
    }
    stopifnot(fhircore::core_model_cache_info(model$handle)$entries <= 2L)
    cat(v, "catalogue counts and exact observed type/category set verified:", concrete_counts[[i]], "concrete,", row_counts[[i]], "row, 3 special,", abstract_counts[[i]], "abstract\n")
  }
  wrong <- tryCatch({
    fhirbuild::build_core_observed("4.0.1", core_scoped_sha); FALSE
  }, error = function(e) inherits(e, "fhirbuild_model_error"))
  stopifnot(wrong)
  cat("Lane B PASS: exact R4/R5 official base model metadata via shared core adapter, wrong core SHA rejected; no R5 construction, conversion, profile validation or ETL claim.\n")
}
