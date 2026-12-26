# One opt-in exact four-package candidate; stable stack_* APIs are untouched.
stack_unified_manifest <- function() {
  package <- c("fhirviews","fhircore","fhirbuild","fhiretl")
  data.frame(package=package,
    role=c("R4 tabular/SOF engine","Shared identity and pinned model metadata",
           "Explicit structural assembly and source adapters","Bounded preview and SQLite analytics"),
    source=rep("github",4L),
    version=c("0.6.0.9000","0.0.0.9000","0.2.0.9000","0.1.0.9000"),
    sha=c("672ada20e29a878cd34ea05a5efcc4d6674c1f09",
          "05c2a73b8d82678a2fbaabf9ca66baee63d4e351",
          "aaf806d2fed32e33661aeb9c75aa7b5ccb1df7a3",
          "9b26861cccd4f8d8022851e7b53f5c5ad8290c42"),
    repository=paste0("https://github.com/f-slg/",package),
    required=rep(TRUE,4L),stringsAsFactors=FALSE)
}

stack_unified_check <- function(strict=FALSE, capabilities=FALSE, lib.loc=.libPaths()) {
  if (!is.logical(strict)||length(strict)!=1L||is.na(strict)||
      !is.logical(capabilities)||length(capabilities)!=1L||is.na(capabilities))
    stop("strict and capabilities must be TRUE or FALSE.",call.=FALSE)
  m <- stack_unified_manifest()
  # read.dcf can attach field-name attributes to scalar values. Normalize
  # these attributes only, retaining every exact version/repository/SHA check.
  meta <- stats::setNames(lapply(m$package,function(p) {
    x <- .stack_metadata(p,lib.loc)
    if (is.null(x)) NULL else lapply(x,unname)
  }),m$package)
  s <- .stack_assess(m,meta)
  ready <- all(s$ready)
  capability_ready <- FALSE
  capability_status <- stats::setNames(rep(FALSE,nrow(m)),m$package)
  resource_counts <- NULL
  if (ready && capabilities) {
    want <- list(
      fhirviews=c("fhir_mapping_resources"),
      fhircore=c("core_model_diff","core_scoped_identity_ledger","core_scoped_reference","core_wire_fingerprint"),
      fhirbuild=c("build_core_model","build_core_elements","build_structural","build_mapping","build_graph"),
      fhiretl=c("etl_preview_fhir","etl_run","etl_checkpoint"))
    capability_status <- vapply(names(want),function(p) {
      expected <- find.package(p,lib.loc=lib.loc,quiet=TRUE)
      if (length(expected)!=1L) return(FALSE)
      if (p %in% loadedNamespaces() &&
          !identical(normalizePath(getNamespaceInfo(asNamespace(p),"path")),
                     normalizePath(expected))) return(FALSE)
      requireNamespace(p,lib.loc=lib.loc,quietly=TRUE) &&
        all(want[[p]] %in% getNamespaceExports(p))
    },logical(1))
    if (all(capability_status)) {
      report <- getExportedValue("fhirviews","fhir_mapping_resources")()
      resource_counts <- c(total=nrow(report),verified=sum(report$level=="verified"),general=sum(report$level=="general"))
      capability_ready <- nrow(report)==143L &&
        sum(report$level=="verified")==19L && sum(report$level=="general")==124L
    }
  }
  ok <- ready && (!capabilities||capability_ready)
  if (strict&&!ok) stop("Unified candidate exact metadata/capability gate failed.",call.=FALSE)
  list(ready=ok,metadata_ready=ready,capabilities_checked=capabilities,
       capability_ready=capability_ready,capability_status=capability_status,
       resource_counts=resource_counts,status=s,
       scope="exact installed metadata and selected API gate; not cryptographic attestation")
}

stack_unified_demo <- function(run=FALSE, directory_r4=NULL, directory_r5=NULL) {
  if (!is.logical(run)||length(run)!=1L||is.na(run))
    stop("run must be TRUE or FALSE.",call.=FALSE)
  if (!run) return(list(status="dry_run",remote_writes=FALSE,
     stages=c("Verify exact four-package metadata and capability pins",
       "Open exact R4/R5 shared model metadata and explicit synthetic structure",
       "Bounded read-only SQLite source preview",
       "Scope logical identities and unresolved references",
       "Actual R4 SQL on FHIR projection and SQLite checkpoint/replay",
       "Verify negative engine/version/byte gates"),
     prerequisites=c("Exact installed candidate packages","Local pinned extracted R4/R5 model directories",
                     "DBI","RSQLite","jsonlite")))
  gate <- stack_unified_check(strict=TRUE,capabilities=TRUE)
  if (!all(vapply(c("DBI","RSQLite","jsonlite"),requireNamespace,logical(1),quietly=TRUE)))
    stop("Install optional local demo dependencies.",call.=FALSE)
  if (!is.character(directory_r4)||length(directory_r4)!=1L||!dir.exists(directory_r4)||
      !is.character(directory_r5)||length(directory_r5)!=1L||!dir.exists(directory_r5))
    stop("Supply exact local extracted R4/R5 model directories.",call.=FALSE)
  m <- stack_unified_manifest()
  pins <- stats::setNames(m$sha,m$package)
  fn <- function(package,name) getExportedValue(package,name)
  model4 <- fn("fhirbuild","build_core_model")(directory_r4,"4.0.1",pins[["fhircore"]])
  model5 <- fn("fhirbuild","build_core_model")(directory_r5,"5.0.0",pins[["fhircore"]])
  delta <- fn("fhircore","core_model_diff")(model4$handle,model5$handle,"Observation")
  idx <- which(delta$changes$path=="Observation.value[x]")
  stopifnot(length(idx)==1L,delta$changes$status[idx]=="changed",
            !"Attachment" %in% delta$changes$left_type_codes[[idx]],
            "Attachment" %in% delta$changes$right_type_codes[[idx]],
            identical(delta$mapping_inferred,FALSE))
  # Same source fields, explicit release-specific Encounter.class shape.
  coding <- list(system="http://terminology.hl7.org/CodeSystem/v3-ActCode",code="AMB")
  e4 <- list(resourceType="Encounter",id="DEMO-E",status="in-progress",
             subject=list(reference="Patient/DEMO-A"),class=coding)
  e5 <- e4; e5$class <- list(list(coding=list(coding)))
  build <- fn("fhirbuild","build_structural")
  a4 <- build(model4,e4); a5 <- build(model5,e5)
  stopifnot(a4$accepted,a5$accepted,identical(a4$resource,e4),identical(a5$resource,e5),
            !build(model5,e4,strict=FALSE)$accepted,
            is.null(build(model5,e4,strict=FALSE)$resource))
  # Source and sink are separate local SQLite connections. Source fixture is
  # created once then query_only is enabled before the bounded preview.
  source <- DBI::dbConnect(RSQLite::SQLite(),":memory:")
  on.exit(DBI::dbDisconnect(source),add=TRUE)
  sink <- DBI::dbConnect(RSQLite::SQLite(),":memory:")
  on.exit(DBI::dbDisconnect(sink),add=TRUE)
  data <- data.frame(id=c("DEMO-A","DEMO-B"),gender=c("unknown","female"),
                     stringsAsFactors=FALSE)
  DBI::dbWriteTable(source,"synthetic_patients",data)
  DBI::dbExecute(source,"PRAGMA query_only=ON")
  mapping <- fn("fhirbuild","build_mapping")("Patient",fields=c(id="id",gender="gender"))
  preview <- fn("fhiretl","etl_preview_fhir")
  query <- "SELECT id, gender FROM synthetic_patients ORDER BY id"
  budgets <- c(field=1024L,document=4096L,batch=8192L,total=16384L)
  engines <- pins[c("fhirviews","fhirbuild")]
  p <- preview(source,query,mapping,batch_size=1L,max_rows=2L,dry_run=FALSE,
               include_bundle=TRUE,byte_limits=budgets,expected_engine_shas=engines)
  repeated <- preview(source,query,mapping,batch_size=1L,max_rows=2L,dry_run=FALSE,
    previous=p$manifest,include_bundle=FALSE,byte_limits=budgets,expected_engine_shas=engines)
  stopifnot(p$manifest$resources==2,p$manifest$source_rows==2,
            p$source_payload_bytes>0,p$source_payload_bytes<=budgets[["total"]],
            identical(repeated$reconciliation,"identical"))
  # Negative gates: exact error phase and controlled message, not arbitrary
  # failure. No remote destination and no source SQL on pin/version rejection.
  etl_error <- function(expr,phase,fragment) {
    err <- tryCatch(force(expr),fhiretl_error=function(e)e)
    inherits(err,"fhiretl_error")&&identical(err$phase,phase)&&
      grepl(fragment,conditionMessage(err),fixed=TRUE)
  }
  wrong <- engines;wrong[["fhirbuild"]] <- strrep("0",40)
  stopifnot(etl_error(preview(source,query,mapping,dry_run=FALSE,
    expected_engine_shas=wrong),"preview","SHA does not match"))
  stopifnot(etl_error(preview(source,query,mapping,dry_run=FALSE,
    target_fhir_version="5.0.0",expected_engine_shas=engines),
    "preview","Only FHIR R4"))
  small <- budgets;small[["field"]] <- 1L
  stopifnot(etl_error(preview(source,query,mapping,dry_run=FALSE,
    byte_limits=small,expected_engine_shas=engines),"budget","field byte limit exceeded"))
  b <- jsonlite::parse_json(p$bundle_json,simplifyVector=FALSE)
  stopifnot(identical(b$resourceType,"Bundle"),identical(b$type,"collection"))
  resources <- lapply(b$entry,function(x)x$resource)
  stopifnot(length(resources)==2L,all(vapply(resources,function(r) build(model4,r)$accepted,logical(1))))
  ledger <- fn("fhircore","core_scoped_identity_ledger")(resources,rep("synthetic-facility",2L),"4.0.1")
  stopifnot(identical(ledger$local_key,paste0("Patient/",data$id)),
            !any(ledger$repeated_logical_identity),!any(ledger$patient_equivalence_established))
  ref <- fn("fhircore","core_scoped_reference")("Patient/DEMO-A","synthetic-facility")
  stopifnot(identical(ref$resolution,"scoped_candidate_unresolved"),
            identical(ref$logical_key,ledger$logical_key[[1L]]))
  # Fixture-only parse/re-encode of id/code; no decimal/numeric lexical data.
  # The native preview Bundle wire hash is not the NDJSON wire hash.
  ndjson <- tempfile("fhirstack-synthetic-",fileext=".ndjson")
  on.exit(unlink(ndjson),add=TRUE)
  lines <- vapply(resources,function(r) as.character(jsonlite::toJSON(r,auto_unbox=TRUE,null="null")),character(1))
  writeLines(lines,ndjson,useBytes=TRUE)
  wire <- fn("fhircore","core_wire_fingerprint")(readBin(ndjson,"raw",n=file.info(ndjson)$size))
  view <- list(resourceType="ViewDefinition",name="synthetic_unified_patients",status="active",
               resource="Patient",select=list(list(column=list(
                 list(name="id",path="getResourceKey()",type="id"),
                 list(name="gender",path="gender",type="code")))))
  run_etl <- fn("fhiretl","etl_run")
  first <- run_etl(ndjson,view,sink,"patients",batch_size=1L)
  rows <- DBI::dbGetQuery(sink,"SELECT id, gender FROM patients ORDER BY id")
  again <- run_etl(ndjson,view,sink,"patients",batch_size=1L)
  cp <- fn("fhiretl","etl_checkpoint")(sink,"patients")
  stopifnot(identical(first$status,"committed"),identical(again$status,"unchanged"),
            identical(rows$id,data$id),identical(rows$gender,data$gender),
            cp$rows==2,cp$resources==2,
            identical(cp$content_sha256,first$manifest$content_sha256),
            identical(unname(cp$source_sha256),sub("^sha256:","",wire)),
            identical(cp$fhirviews_git_sha,pins[["fhirviews"]]))
  list(status="verified_synthetic",remote_writes=FALSE,component_gate=gate,
       model_versions=c(model4$version,model5$version),
       model_difference="Observation.value[x]: R5 Attachment alternative",
       structural_cases=2L,source_rows=2L,preview_replay=repeated$reconciliation,
       identities=ledger$local_key,reference_resolution=ref$resolution,
       source_payload_bytes=p$source_payload_bytes,analytics_rows=rows,
       first=first$status,repeated=again$status,checkpoint_sha256=cp$content_sha256,
       verified_negative_gates=c("engine_pin_mismatch","unsupported_R5_preview","field_byte_limit"),
       scope="synthetic offline integration only; no clinical validation or production deployment")
}
