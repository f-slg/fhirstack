# Offline regression for the 143 ordinary R4 resource types in the development
# version of fhirviews. Run from fhirstack with a sibling checkout of fhirviews,
# or supply its tests/testthat/ejemplos-r4.ndjson.gz as the only argument.
# The examples are independent. They do not form a closed patient graph.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) <= 1L)
fixture <- if (length(args)) args[[1L]] else "../fhirviews/tests/testthat/ejemplos-r4.ndjson.gz"
stopifnot(file.exists(fixture))
catalog <- fhirviews::fhir_mapping_resources()
stopifnot(nrow(catalog) == 143L, !anyDuplicated(catalog$resource))

# Reconstruct the normalized HL7 examples using the bundled field mappings.
read_examples <- function(path) {
  con <- gzfile(path, open = "rt")
  on.exit(close(con))
  lapply(readLines(con, encoding = "UTF-8"), jsonlite::parse_json, simplifyVector = FALSE)
}
render <- function(resources) {
  file <- tempfile(fileext = ".ndjson")
  on.exit(unlink(file))
  fhirviews::fhir_write(resources, file)
  line <- readLines(file, encoding = "UTF-8")
  stopifnot(length(line) == 1L)
  line
}
rebuild <- function(x) {
  targets <- unlist(x$destinos, use.names = FALSE)
  fixed <- grepl("^contained\\[[0-9]+\\]\\.resourceType$", targets)
  cols <- paste0("c", seq_along(targets))
  data <- as.data.frame(stats::setNames(x$valores, cols))
  mapping <- fhirviews::fhir_mapping(x$recurso,
    fields = stats::setNames(cols[!fixed], targets[!fixed]),
    constants = stats::setNames(x$valores[fixed], targets[fixed]))
  line <- render(fhirviews::fhir_from_table(data, mapping))
  stopifnot(identical(line, x$json))
  line
}
examples <- read_examples(fixture)
observed <- vapply(examples, function(x) x$recurso, character(1))
stopifnot(length(examples) == 139L, length(unique(observed)) == 135L)
lines <- vapply(examples, rebuild, character(1))

# Synthetic examples cover the remaining eight types. The device links are
# intentionally external to this one-resource construction.
extra <- list(
  DeviceMetric = list("type.text" = "demo", category = "measurement"),
  DeviceUseStatement = list(status = "active", "subject.reference" = "Patient/p",
                            "device.reference" = "Device/d"),
  GuidanceResponse = list(moduleUri = "https://example.invalid/demo", status = "success"),
  SubstanceNucleicAcid = list("sequenceType.text" = "demo", numberOfSubunits = 2L),
  SubstancePolymer = list("class.text" = "demo"),
  SubstanceProtein = list("sequenceType.text" = "demo", numberOfSubunits = 1L),
  SubstanceReferenceInformation = list(comment = "demo"),
  SubstanceSourceMaterial = list("sourceMaterialClass.text" = "demo")
)
stopifnot(setequal(names(extra), setdiff(catalog$resource, observed)))
synthesize <- function(type) {
  mapping <- fhirbuild::build_mapping(type, c(id = "id"), constants = extra[[type]])
  source <- fhirbuild::build_source(data.frame(id = "qa-example"), mapping)
  graph <- fhirbuild::build_graph(list(example = source), reference_policy = "allow_external")
  value <- fhirbuild::build_resources(graph)
  for (field in names(extra[[type]])) {
    steps <- strsplit(field, ".", fixed = TRUE)[[1L]]
    stopifnot(isTRUE(all.equal(value[[1L]][[steps]], extra[[type]][[field]])))
  }
  render(value)
}
lines <- c(lines, unname(vapply(names(extra), synthesize, character(1))))
types <- c(observed, names(extra))
strict <- fhirviews::fhir_resources_strict(lines)
keys <- vapply(strict, function(x) fhircore::core_identity(x)$local_key, character(1))
id <- vapply(strict, function(x) x[["id"]], character(1))
version <- vapply(strict, function(x) {
  value <- x[["meta"]][["versionId"]]
  if (is.null(value)) NA_character_ else value
}, character(1))
stopifnot(length(strict) == 147L, identical(keys, paste(types, id, sep = "/")))

# Each type has a separate transaction. Replay must preserve every identity,
# including duplicates and absent version ids, as well as the checkpoint.
local({
  con <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  path <- tempfile(fileext = ".ndjson")
  on.exit({ DBI::dbDisconnect(con); unlink(path) })
  count <- 0L
  for (type in catalog$resource) {
    index <- which(types == type)
    table <- paste0("r4_", tolower(type))
    writeLines(enc2utf8(lines[index]), path, useBytes = TRUE)
    view <- list(resourceType = "ViewDefinition", status = "active", resource = type,
                 select = list(list(column = list(
                   list(name = "id", path = "id", type = "id"),
                   list(name = "version_id", path = "meta.versionId", type = "id")))))
    load <- function() fhiretl::etl_run(path, view, con, table, batch_size = 1L)
    first <- load()
    checkpoint <- fhiretl::etl_checkpoint(con, table)
    expected <- data.frame(id = id[index], version_id = version[index])
    stopifnot(identical(first$status, "committed"),
              identical(first$manifest$run_id, checkpoint$run_id),
              identical(first$manifest$source_sha256, digest::digest(file = path, algo = "sha256")),
              identical(DBI::dbReadTable(con, table), expected),
              identical(load()$status, "unchanged"),
              identical(fhiretl::etl_checkpoint(con, table), checkpoint),
              identical(DBI::dbReadTable(con, table), expected))
    count <- count + nrow(expected)
  }
  stopifnot(count == length(lines), length(DBI::dbListTables(con)) == nrow(catalog) + 1L)
  cat(length(examples), "normalized examples and", length(extra), "synthetic resources.\n")
  cat(count, "rows across", nrow(catalog), "independent SQLite tables. All replays unchanged.\n")
})
