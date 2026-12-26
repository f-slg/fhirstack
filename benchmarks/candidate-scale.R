# Reproducible synthetic end-to-end gate; no external data or FHIR requests.
library(fhirstack)
args <- commandArgs(trailingOnly = TRUE)
if (!length(args)) stop("Specify exactly one scale: 10000 or 100000.")
if (length(args)!=1L || !all(args %in% c("10000", "100000"))) {
  stop("Allowed sizes: 10000 or 100000, one scale per process.")
}
sizes <- unique(as.integer(args))
if (any(sizes > 10000L) && !identical(Sys.getenv("FHIRSTACK_ALLOW_LARGE"), "true")) {
  stop("Large tests require FHIRSTACK_ALLOW_LARGE=true.")
}
pins <- c(fhirviews="8c5f4805699398f66080965fe4de7cf87510d8de",
 fhircore="af19c2e66c9910ada47d05b273dc464cea5b518f",
 fhirbuild="5d9c4b6a7c03db4170782bd53c7e37a344498c77",
 fhiretl="b07a3085ea22d09f749ba41f4b1524056eaba839")
stopifnot(Sys.getenv("QA_SCALE")=="true",Sys.readlink("/proc/self/ns/net")!=Sys.getenv("QA_HOST_NETNS"),
 identical(system2("id","-u",stdout=TRUE),Sys.getenv("QA_UID")),Sys.getenv("QA_UID")!="0")
for(p in names(pins)) {
  d <- packageDescription(p)
  stopifnot(identical(d$RemoteSha,pins[[p]]),identical(d$RemoteUsername,"f-slg"),identical(d$RemoteRepo,p))
  cat("PIN",p,d$Version,d$RemoteSha,"\n")
}
stopifnot(!any(names(pins) %in% loadedNamespaces()))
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
  check(rejected && identical(after, cp) &&
          identical(DBI::dbReadTable(con, "patients"), rows),
        "Malformed replacement failed to preserve prior checkpoint and snapshot.")
  # Added strict lexical adversary after an otherwise valid fictional row.
  writeLines(c(sprintf('{"resourceType":"Patient","id":"%s"}',ids[[1L]]),
    '{"resourceType":"Patient","id":"synthetic-a","id":"synthetic-b"}'),bad)
  strict_rejected <- tryCatch({
    fhiretl::etl_run(bad,view,con,"patients",batch_size=batch,replace=TRUE)
    FALSE
  }, error=function(e) inherits(e,"fhiretl_error"))
  check(strict_rejected && identical(fhiretl::etl_checkpoint(con,"patients"),cp) &&
      identical(DBI::dbReadTable(con,"patients"),rows),
      "Strict malformed replacement changed prior snapshot/checkpoint.")
  # Duplicate source identities must be rejected before serialization.
  dup <- data.frame(patient_id = c(ids[[1L]], ids[[1L]]), stringsAsFactors = FALSE)
  duplicate_rejected <- tryCatch({
    fhirbuild::build_graph(list(patients = fhirbuild::build_source(
      dup, fhirbuild::build_mapping("Patient", fields = c(id = "patient_id")))))
    FALSE
  }, error = function(e) {
    # The pinned fhirviews constructor rejects same-table duplicates first.
    cat("DUPLICATE_CONDITION ", paste(class(e),collapse="/"), " field=", if(is.null(e$campo)) "" else e$campo,
        " row=",if(is.null(e$fila)) "" else e$fila," message=",conditionMessage(e),"\n",sep="")
    inherits(e, "fhirbuild_identity_error") ||
      (inherits(e, "fhirviews_error_mapeo") && identical(e$campo, "id") &&
        identical(e$fila, 2L) &&
        (grepl("Cada fila debe producir un id no vacio y unico",conditionMessage(e),fixed=TRUE) ||
         grepl("Each row must produce a unique, non-empty id",conditionMessage(e),fixed=TRUE)))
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
             rollback_preserved = rejected, strict_rollback_preserved = strict_rejected, replay_status = repeated$status,
             status = "PASS", stringsAsFactors = FALSE)
}
cat("R:", R.version.string, "\n")

# Fail immediately if any correctness gate fails; never print PASS for a failed run.
for (n in sizes) {
  result <- run_case(n)
  cat("SCALE_RESULT ",jsonlite::toJSON(result,auto_unbox=TRUE,digits=NA),"\n",sep="")
}
