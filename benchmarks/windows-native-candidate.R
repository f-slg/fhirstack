# Prepared cross-package QA; explicit exact candidate pins and local models.
# Do not execute as a default package test. All resources are fictional.
library(fhirviews);library(fhircore);library(fhirbuild);library(fhiretl)
pins <- c(fhirviews=Sys.getenv("QA_VIEW_SHA"),fhircore=Sys.getenv("QA_CORE_SHA"),
          fhirbuild=Sys.getenv("QA_BUILD_SHA"),fhiretl=Sys.getenv("QA_ETL_SHA"))
stopifnot(all(grepl("^[0-9a-f]{40}$",pins)),Sys.getenv("QA_RUN")=="true",
          identical(Sys.info()[["sysname"]],"Windows"),Sys.getenv("QA_ENABLE_WINDOWS_ADT")=="true")
cat("PORTABLE PLATFORM",Sys.info()[["sysname"]],R.version$arch,R.version.string,"\n")
cat("Portable runtime: no external service calls are made; network namespace/egress isolation not asserted.\n")
for(p in names(pins)) {
  desc <- packageDescription(p)
  stopifnot(identical(desc$RemoteSha,pins[[p]]),identical(desc$RemoteUsername,"f-slg"),
      identical(desc$RemoteRepo,p))
  cat("PIN",p,desc$Version,desc$RemoteSha,"\n")
}
need <- list(fhirviews=c("fhir_resources_strict","fhir_mapping_resources","view_run_batches"),
  fhircore=c("core_model_manifest","core_model_datatypes","core_model_open","core_wire_fingerprint"),
  fhirbuild=c("build_core_model","build_release_inspect","build_semantic_r4_r5","build_mapping"),
  fhiretl=c("etl_preview_file","etl_run","etl_checkpoint"))
for(p in names(need)) {
  missing <- setdiff(need[[p]],getNamespaceExports(p))
  if(length(missing))stop("Missing candidate API: ",p,": ",paste(missing,collapse=", "))
}
file_route <- requireNamespace("duckdb",quietly=TRUE) &&
  identical(as.character(packageVersion("duckdb")),"2.0.1")
if(!file_route) cat("SKIP LOCAL FILE ROUTE: exact DuckDB 2.0.1 binary unavailable\n")
check_manifest <- function(dir,expected) {
  stopifnot(dir.exists(dir))
  actual <- fhircore::core_model_manifest(dir)$fingerprint
  stopifnot(identical(actual,expected))
  actual
}
r4dir <- Sys.getenv("QA_R4_DIR"); r5dir <- Sys.getenv("QA_R5_DIR")
f4 <- check_manifest(r4dir,"sha256:610c62e18e2a4b1fc332da171113c4a1556c9a64e3320711bc09bfb1e91a8245")
f5 <- check_manifest(r5dir,"sha256:f5f9b92e2c9556f82891795bf0d18b870019a4e296ea8b3d456efd440f95b2e1")
# Require the exact unified core candidate pin. No automatic fallback to an
# earlier provider mode if the combined package does not expose it.
r4 <- fhirbuild::build_core_model(r4dir,"4.0.1",candidate_sha=pins[["fhircore"]],expected_manifest=f4)
r5 <- fhirbuild::build_core_model(r5dir,"5.0.0",candidate_sha=pins[["fhircore"]],expected_manifest=f5)
stopifnot(identical(r4$manifest_fingerprint,f4),identical(r5$manifest_fingerprint,f5))
cat("PINNED R4/R5 model fingerprint check PASS\n")
# Actual one-resource structural check with exact synthetic identity.
p <- list(resourceType="Patient",id="DEMO-p1",active=TRUE,gender="unknown")
good <- fhirbuild::build_release_inspect(r4,p,preview=TRUE,datatypes=TRUE)
stopifnot(good$status=="supported_subset",identical(good$resource,p))
bad <- p; bad$unknownField <- TRUE
denied <- fhirbuild::build_release_inspect(r4,bad,preview=TRUE,datatypes=TRUE)
stopifnot(denied$status!="supported_subset",is.null(denied$resource))
cat("STRUCTURAL positive and unknown field refusal PASS; no clinical validation\n")
# Strict reader is optional in package, required in this opt-in harness.
text <- '{"resourceType":"Patient","id":"DEMO-p1","gender":"unknown"}'
strict <- fhirviews::fhir_resources_strict(text)
stopifnot(length(strict)==1L,identical(strict[[1L]]$id,"DEMO-p1"))
invalid <- '{"resourceType":"Patient","id":"DEMO-p1","id":"DEMO-p2"}'
err <- tryCatch(fhirviews::fhir_resources_strict(invalid),error=identity)
stopifnot(inherits(err,"fhirviews_error_json_strict"))
cat("STRICT direct positive and duplicate-key refusal PASS\n")
# CSV and Parquet source previews with exact engine pins and local bytes.
temp <- tempfile("stack-qa-");dir.create(temp,mode="0700")
tryCatch({
  if(file_route) {
  csv <- file.path(temp,"patient.csv"); pq <- file.path(temp,"observation.parquet")
  writeLines(c("id,big,gender","DEMO-p1,9007199254740993,female","DEMO-p2,9007199254740994,male"),csv)
  gen <- DBI::dbConnect(duckdb::duckdb(shared_home=FALSE),dbdir=":memory:")
  tryCatch(DBI::dbExecute(gen,paste0("COPY (SELECT 'DEMO-o1' AS id, 72.00::DECIMAL(20,2) AS weight, ",
    "9007199254740993::BIGINT AS big, TIMESTAMPTZ '2026-01-02 01:00:00+01' AS dt UNION ALL ",
    "SELECT 'DEMO-o2', 9007199254740993.01::DECIMAL(20,2), 9007199254740994::BIGINT, ",
    "TIMESTAMPTZ '2026-01-03 02:00:00+02') TO ",DBI::dbQuoteString(gen,pq)," (FORMAT PARQUET)")),
    finally=DBI::dbDisconnect(gen,shutdown=TRUE))
  pm <- fhirbuild::build_mapping("Patient",fields=c(id="id",gender="gender","identifier[0].value"="big"))
  om <- fhirbuild::build_mapping("Observation",fields=c(id="id","valueQuantity.value"="weight","identifier[0].value"="big",effectiveDateTime="dt"),
     constants=list(status="final","code.text"="synthetic"))
  preview_file <- function(path,mapping,projection,utc_columns=character(),previous=NULL,include=TRUE) {
    fhiretl::etl_preview_file(path,mapping,projection,utc_columns,expected_engine_shas=pins[c("fhirviews","fhirbuild")],
       dry_run=FALSE,previous=previous,include_bundle=include,batch_size=1L,max_rows=2L)
  }
  cpj <- c(id="id",gender="gender",big="big"); opj <- c(id="id",weight="weight",big="big",dt="dt")
  csha <- digest::digest(file=csv,algo="sha256"); psha <- digest::digest(file=pq,algo="sha256")
  c1 <- preview_file(csv,pm,cpj)
  q1 <- preview_file(pq,om,opj,"dt")
  stopifnot(c1$manifest$resources==2L,q1$manifest$resources==2L,
     identical(c1$manifest$file_source$source_sha256,csha),identical(q1$manifest$file_source$source_sha256,psha),
     grepl("9007199254740993",c1$bundle_json,fixed=TRUE),
     grepl("9007199254740993.01",q1$bundle_json,fixed=TRUE),
     grepl("72.00",q1$bundle_json,fixed=TRUE))
  c2 <- preview_file(csv,pm,cpj,previous=c1$manifest,include=FALSE)
  q2 <- preview_file(pq,om,opj,"dt",previous=q1$manifest,include=FALSE)
  stopifnot(c2$reconciliation=="identical",q2$reconciliation=="identical",
    identical(digest::digest(file=csv,algo="sha256"),csha),identical(digest::digest(file=pq,algo="sha256"),psha))
  cat("FILES CSV/Parquet four preview resources; exact wire and replay PASS\n")
  # Patient-only re-encoding does not involve source numeric lexemes.
  # Observation bundle precision asserted on literal output only.
  bundle <- jsonlite::parse_json(c1$bundle_json,simplifyVector=FALSE)
  patient <- lapply(bundle$entry,function(x)x$resource)
  stopifnot(length(patient)==2L,all(vapply(patient,function(x)x$resourceType=="Patient",logical(1))))
  } else {
    patient <- list(list(resourceType="Patient",id="DEMO-p1",gender="female"),
                    list(resourceType="Patient",id="DEMO-p2",gender="male"))
  }
  nd <- file.path(temp,"patients.ndjson")
  nd_lines <- vapply(patient,function(x)as.character(jsonlite::toJSON(x,auto_unbox=TRUE,null="null")),character(1))
  writeLines(nd_lines,nd,useBytes=TRUE)
  checked <- fhirviews::fhir_resources_strict(nd,source="file")
  stopifnot(length(checked)==2L)
  ids <- vapply(patient,function(x)x$id,character(1))
  stopifnot(setequal(ids,c("DEMO-p1","DEMO-p2")))
  # Actual local SQLite analytics sink: stage, replay, then attempt invalid
  # snapshot on existing table to ensure no partial mutation.
  view <- list(resourceType="ViewDefinition",name="qa_patient",status="active",resource="Patient",
     select=list(list(column=list(list(name="id",path="id",type="id")))))
  sink <- DBI::dbConnect(RSQLite::SQLite(),":memory:")
  tryCatch({
    a <- fhiretl::etl_run(nd,view,sink,"patients",batch_size=1L)
    b <- fhiretl::etl_run(nd,view,sink,"patients",batch_size=1L)
    rows <- DBI::dbReadTable(sink,"patients"); cp <- fhiretl::etl_checkpoint(sink,"patients")
    stopifnot(a$status=="committed",b$status=="unchanged",nrow(rows)==2L,setequal(rows$id,ids),cp$rows==2L)
    corrupted <- file.path(temp,"bad.ndjson");writeLines(c(nd_lines[1],invalid),corrupted)
    err <- tryCatch(fhiretl::etl_run(corrupted,view,sink,"patients",batch_size=1L),error=identity)
    stopifnot(inherits(err,"fhiretl_error"),identical(DBI::dbReadTable(sink,"patients"),rows),
        identical(fhiretl::etl_checkpoint(sink,"patients"),cp))
    cat("ETL two rows committed/replayed; invalid snapshot left prior table/checkpoint unchanged PASS\n")
  },finally=DBI::dbDisconnect(sink))
  # Semantic reviewed literal wire subset; 1 roundtrip each Patient and
  # Observation. No general conversion claim. Preserve exact decimal lexeme.
  o <- '{"resourceType":"Observation","id":"DEMO-o","status":"final","code":{"text":"Synthetic"},"subject":{"reference":"Patient/DEMO-p1"},"valueQuantity":{"value":9007199254740993.01,"unit":"synthetic units","system":"https://example.invalid/units","code":"qa"}}'
  for(wire in c(text,o)) {
    a <- fhirbuild::build_semantic_r4_r5(wire,r4,r5,"4.0.1","5.0.0","demo-lab",strict=FALSE)
    stopifnot(a$accepted,identical(charToRaw(a$resource_json),charToRaw(wire)),
       identical(a$source_wire_fingerprint,fhircore::core_wire_fingerprint(wire)),
       !a$clinical_equivalence_established)
    b <- fhirbuild::build_semantic_r4_r5(a$resource_json,r5,r4,"5.0.0","4.0.1","demo-lab",strict=FALSE)
    stopifnot(b$accepted,identical(charToRaw(b$resource_json),charToRaw(wire)),all(b$loss_ledger$status=="preserved"))
  }
  denied <- fhirbuild::build_semantic_r4_r5(text,r4,r5,"4.0.1","5.0.0","demo-lab","different-lab",strict=FALSE)
  stopifnot(!denied$accepted,is.null(denied$resource_json))
  cat("SEMANTIC Patient+Observation exact R4/R5 roundtrips; scope rebase refused PASS\n")
  # Explicit trusted Windows executable, compiled from same build source
  # and pinned per run. Compare exact validated R single vs batch outputs.
  stopifnot(packageVersion("processx")=="3.10.0",
    "build_hl7v2_batch" %in% getNamespaceExports("fhirbuild"))
  runner <- normalizePath(Sys.getenv("QA_ADT_RUNNER"),winslash="/",mustWork=TRUE)
  sha <- Sys.getenv("QA_ADT_RUNNER_SHA")
  stopifnot(file.exists(runner),endsWith(tolower(runner),".exe"),
            grepl("^[a-f0-9]{64}$",sha),identical(digest::digest(runner,file=TRUE,algo="sha256"),sha))
  fixture <- function(i,event) paste0(paste(c(
     paste0("MSH|^~\\&|DEMO|DEMO|DEMO|DEMO|20261226||ADT^",event,"^ADT_A01|DEMO-M",i,"|T|2.5.1"),
     paste0("EVN|",event,"|20261226"),
     paste0("PID|1||DEMO-ADT-P",i,"^^^DEMO^MR||Demo\\F\\Family^DemoGiven||20000229|F"),
     paste0("PV1|",paste(c("1",if(event=="A01")"I" else "O",rep("",16),paste0("DEMO-ADT-V",i,"^^^DEMO^VN")),collapse="|"))
  ),collapse="\r"),"\r")
  messages <- list(fixture(1,"A01"),fixture(2,"A04"),sub("ADT^A04","ADT^A03",fixture(3,"A04"),fixed=TRUE))
  batch <- fhirbuild::build_hl7v2_batch(messages,runner,sha)
  stopifnot(identical(batch$ledger$status,c("accepted","accepted","rejected")),
    is.null(batch$records[[3]]),identical(batch,fhirbuild::build_hl7v2_batch(messages,runner,sha)))
  one <- lapply(messages,function(m)tryCatch(fhirbuild::build_hl7v2(m,runner,runner_sha256=sha),error=identity))
  stopifnot(identical(batch$records[[1]],one[[1]]),identical(batch$records[[2]],one[[2]]),
            inherits(one[[3]],"fhirbuild_hl7v2_error"),
            identical(batch$ledger$error_code[[3]],one[[3]]$code))
  cat("WINDOWS ADT R bridge: two accepted / one rejected; exact single/batch parity and deterministic replay PASS\n")

},finally=unlink(temp,recursive=TRUE))
cat("PORTABLE CANDIDATE CROSS-PACKAGE QA PASS; synthetic only, no clinical conformance or new release.\n")
