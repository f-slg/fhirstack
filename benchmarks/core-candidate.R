# Explicit candidate-only R4 catalogue gate. Not run by baseline or scale CI.
library(fhirstack)
args <- commandArgs(trailingOnly = TRUE)
if (!identical(Sys.getenv("FHIRSTACK_CORE_CANDIDATE"), "true") || length(args) != 2L) {
  stop("Set FHIRSTACK_CORE_CANDIDATE=true and supply an extracted R4 model directory and reviewed manifest fingerprint.")
}
candidate_sha <- "3b19af8cdeafd48001166a2b4a89973fabe3b674"
known_manifest <- "sha256:610c62e18e2a4b1fc332da171113c4a1556c9a64e3320711bc09bfb1e91a8245"
version <- "4.0.1"
if (!identical(args[[2L]], known_manifest)) stop("Candidate fingerprint differs from the reviewed CI observation.")
stopifnot(stack_check(strict = TRUE)$baseline_ready)
meta <- fhirstack:::.stack_metadata("fhircore", .libPaths())
stopifnot(identical(meta$package, "fhircore"), identical(meta$owner, "f-slg"),
          identical(meta$repo, "fhircore"), identical(meta$sha, candidate_sha),
          !any(stack_manifest()$package %in% loadedNamespaces()))
# No download or installation here. The caller supplies verified public models.
fhircore::core_require_version(version, capability = "identity")
catalog <- fhircore::core_import_models(args[[1L]], version, args[[2L]],
                                        require_r4_count = TRUE)
stopifnot(identical(catalog$version, version),
          identical(catalog$manifest_fingerprint, known_manifest),
          catalog$counts[["concrete"]] == 146L,
          catalog$counts[["row_resource"]] == 143L,
          catalog$counts[["special_payload"]] == 3L,
          !catalog$conformance)
patient <- catalog$catalog[catalog$catalog$resource_type == "Patient", , drop = FALSE]
stopifnot(nrow(patient) == 1L, !patient$abstract,
          identical(patient$category, "row_resource"), patient$schema_available)
# Explicit R4 version gate and catalog membership are not profile validation.
ids <- c("candidate-p1", "candidate-p2")
src <- fhirbuild::build_source(data.frame(patient_id = ids),
                               fhirbuild::build_mapping("Patient", fields = c(id = "patient_id")))
graph <- fhirbuild::build_graph(list(patients = src))
resources <- fhirbuild::build_resources(graph)
keys <- vapply(resources, function(resource) {
  ident <- fhircore::core_identity(resource, version = version)
  stopifnot(identical(ident$version, version),
            identical(ident$resource_type, "Patient"))
  ident$local_key
}, character(1L))
stopifnot(length(keys) == length(ids), !anyDuplicated(keys),
          setequal(keys, paste0("Patient/", ids)),
          setequal(keys, fhirbuild::build_manifest(graph)$resources$key))
run <- function() {
  file <- tempfile("fhirstack-candidate-", fileext = ".ndjson")
  on.exit(unlink(file), add = TRUE)
  fhirbuild::build_write(graph, file)
  con <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  on.exit(DBI::dbDisconnect(con), add = TRUE)
  view <- system.file("extdata", "patient-id-view.json", package = "fhirstack", mustWork = TRUE)
  first <- fhiretl::etl_run(file, view, con, "candidate_patients", batch_size = 1L)
  repeat_run <- fhiretl::etl_run(file, view, con, "candidate_patients", batch_size = 1L)
  rows <- DBI::dbReadTable(con, "candidate_patients")
  stopifnot(identical(first$status, "committed"),
            identical(repeat_run$status, "unchanged"), nrow(rows) == length(ids),
            setequal(rows$id, ids))
}
run()
cat("Candidate R4 catalogue and 2-patient identity/SQLite gate PASS; no clinical conformance claim.\n")
