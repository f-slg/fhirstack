# External lab only: exact synthetic fixture; no external IO or real data input.
args <- commandArgs(TRUE)
stopifnot(length(args)==1L,args[1L]%in%c("dev","ordinary-check"))
lane <- args[1L]
host_ns <- Sys.getenv("QA_HOST_NS")
stopifnot(nzchar(host_ns),nzchar(Sys.getenv("QA_UID")),Sys.getenv("QA_UID")!="0",
  identical(system2("id","-u",stdout=TRUE),Sys.getenv("QA_UID")),
  nzchar(Sys.readlink("/proc/self/ns/net")),Sys.readlink("/proc/self/ns/net")!=host_ns)
links <- system2("ip",c("-o","link","show"),stdout=TRUE)
stopifnot(length(links)==1L,grepl("^[0-9]+: lo:",links),
  length(system2("ip",c("-o","route","show"),stdout=TRUE))==0L,
  length(system2("ip",c("-6","-o","route","show"),stdout=TRUE))==0L)
cat("NETNS distinct lo-only no IPv4/IPv6 routes nonroot\n")
dev <- c(fhirviews="8c5f4805699398f66080965fe4de7cf87510d8de",
 fhircore="429a67d2ad7d8d9bf42ba85bcd0937fdb763a607",
 fhirbuild="7e722bccce608be7ac301051a728b58601576bc0",
 fhiretl="1fc072e74ddd7363a2f4541864dc68d8540ebb32",
 fhirstack="49a8b7bcba9fc26609016301f005fbd18c50af87")
ordinary <- c(fhirviews="364106e780db7719f5d8e84be09b21ceddd60be9",
 fhircore="af19c2e66c9910ada47d05b273dc464cea5b518f",
 fhirbuild="5daf912fe55df48e7f20b7c8cda103540d83495c",
 fhiretl="c64693403fb1b0ef24b8477452f0848738b9a37e",
 fhirstack="ff680e2f21cb4a786686018bcb8afc6644953da2")
expected_ver <- if(lane=="dev")c("0.6.0.9000","0.1.0.9000","0.3.0.9000","0.2.0.9001","0.1.0.9000") else c("0.6.0","0.1.0","0.2.0","0.2.0","0.1.0")
pins <- if(lane=="dev")dev else ordinary
cat("LANE",lane,"R",R.version.string,"platform",R.version$platform,"\n")
for(i in seq_along(pins)){
  p <- names(pins)[i];d<-utils::packageDescription(p)
  stopifnot(identical(d$Package,p),identical(d$Version,expected_ver[i]),
   identical(d$RemoteSha,unname(pins[i])),identical(d$RemoteUsername,"f-slg"),identical(d$RemoteRepo,p))
  cat("PIN",p,d$Version,d$RemoteSha,"\n")
}
for(p in c("DBI","RSQLite","digest","jsonlite","cli","V8"))cat("DEPENDENCY",p,as.character(packageVersion(p)),"\n")
if(lane=="ordinary-check"){
  # Existing version/API gate and plan only; actual ordinary model demo needs
  # verified local model files. No caller data accepted by this protocol.
  g <- fhirstack::stack_release_check(strict=TRUE,capabilities=TRUE,fhirviews_version="0.6.0")
  stopifnot(isTRUE(g$ready))
  p <- fhirstack::stack_release_demo(run=FALSE,fhirviews_version="0.6.0")
  stopifnot(identical(p$status,"dry_run"),identical(p$remote_writes,FALSE))
  cat("ORDINARY_CHECK ready version/API gate only; separate frozen tiny model replay in cited run. No dev graph claim.\n")
  quit(save="no",status=0L)
}
stopifnot("fhir_resources_strict"%in%getNamespaceExports("fhirviews"))
local({
  generator <- "docs/fixtures/external-surveillance-generator.R"
  fixture_hash <- "66336e050b945eb366fc3ada5d85b349d1a6afffca1e664bef8f2164cf47ba2c"
  stopifnot(identical(digest::digest(generator,file=TRUE,algo="sha256"),"a75ee81c08251be2031006d2345da4ea91eff57569db5f875d1aeb7643dacb0a"))
  # Exact published generator section (no HAPI/HTTP code).
  e <- new.env(parent=baseenv())
  e$marker <- "0123456789abcdef0123456789abcdef"
  # Generator only uses base/R default stats/utils and explicit fhirbuild API.
  sys.source(generator,envir=e)
  on.exit(unlink(c(e$fixture,e$output)),add=TRUE)
  sha <- digest::digest(e$fixture,file=TRUE,algo="sha256")
  cat("WIRE_SHA256",sha,"expected",fixture_hash,"\n")
  stopifnot(identical(sha,fixture_hash))
  g <- fhirbuild::build_manifest(e$graph)
  keys <- c(paste0("Patient/",e$patients),paste0("Encounter/",e$enc_id),paste0("Observation/",e$obs_id),
    paste0("DiagnosticReport/",e$report_id),paste0("Immunization/",e$vacc_ids))
  want_edges <- c(paste0("Encounter/",e$enc_id,"|Patient/",e$patients[1]),
    paste0("Observation/",e$obs_id,"|Patient/",e$patients[1]),
    paste0("Observation/",e$obs_id,"|Encounter/",e$enc_id),
    paste0("DiagnosticReport/",e$report_id,"|Patient/",e$patients[1]),
    paste0("DiagnosticReport/",e$report_id,"|Encounter/",e$enc_id),
    paste0("DiagnosticReport/",e$report_id,"|Observation/",e$obs_id),
    paste0("Immunization/",e$vacc_ids[1],"|Patient/",e$patients[1]),
    paste0("Immunization/",e$vacc_ids[2],"|Patient/",e$patients[2]))
  stopifnot(identical(g$resources$key,keys),!anyDuplicated(g$resources$key),
    nrow(g$references)==8L,all(g$references$resolution=="local"),
    identical(g$references$target,g$references$resolved_key),
    setequal(paste(g$references$source,g$references$target,sep="|"),want_edges))
  res <- fhirviews::fhir_resources_strict(e$fixture,source="file")
  ids <- vapply(res,function(x)paste(x$resourceType,x$id,sep="/"),"")
  stopifnot(identical(ids,keys),length(res)==8L)
  for(i in 7:8)stopifnot(identical(res[[i]]$vaccineCode$coding[[1]]$code,"141"),
    identical(res[[i]]$occurrenceDateTime,e$dose_date))
  stopifnot(identical(res[[7]]$status,"completed"),identical(res[[8]]$status,"not-done"),
     identical(res[[5]]$effectiveDateTime,e$notified),identical(res[[6]]$effectiveDateTime,e$notified))
  con <- DBI::dbConnect(RSQLite::SQLite(),":memory:")
  on.exit(DBI::dbDisconnect(con),add=TRUE)
  view <- function(type, fields) list(resourceType="ViewDefinition",resource=type,status="active",
    select=list(list(column=unname(Map(function(name,path)list(name=name,path=path,type="string"),
                                     names(fields),unname(fields))))))
  views <- list(patient=view("Patient",c(id="id")),
    encounter=view("Encounter",c(id="id",patient="subject.reference")),
    notification=view("Observation",c(id="id",patient="subject.reference",encounter="encounter.reference")),
    report=view("DiagnosticReport",c(id="id",observation="result.first().reference")),
    vaccination=view("Immunization",c(id="id",patient="patient.reference",status="status")))
  expected_rows <- c(patient=3L,encounter=1L,notification=1L,report=1L,vaccination=2L)
  snapshots <- list();cp <- list()
  for(t in names(views)){
    a<-fhiretl::etl_run(e$fixture,views[[t]],con,t,batch_size=2L)
    row<-DBI::dbReadTable(con,t);cpt<-fhiretl::etl_checkpoint(con,t)
    stopifnot(identical(a$status,"committed"),a$manifest$resources==8L,a$manifest$rows==expected_rows[[t]],
      nrow(row)==expected_rows[[t]],identical(unname(cpt$source_sha256),sha),
      identical(cpt$fhirviews_git_sha,pins[["fhirviews"]]),identical(cpt$run_id,a$manifest$run_id))
    b<-fhiretl::etl_run(e$fixture,views[[t]],con,t,batch_size=2L)
    stopifnot(identical(b$status,"unchanged"),identical(row,DBI::dbReadTable(con,t)),
      identical(cpt,fhiretl::etl_checkpoint(con,t)))
    snapshots[[t]]<-row;cp[[t]]<-cpt
    cat("TABLE",t,"rows",nrow(row),"source_sha256",sha,"content_sha256",cpt$content_sha256,
      "run_id",cpt$run_id,"committed/unchanged\n")
  }
  eligible <- paste0("Patient/",snapshots$patient$id)
  vacc <- snapshots$vaccination
  completed <- unique(vacc$patient[vacc$status=="completed"])
  deferred <- unique(vacc$patient[vacc$status=="not-done"])
  no_record <- setdiff(eligible,unique(vacc$patient))
  stopifnot(setequal(eligible,paste0("Patient/",e$patients)),
    identical(completed,paste0("Patient/",e$patients[1L])),
    identical(deferred,paste0("Patient/",e$patients[2L])),
    identical(no_record,paste0("Patient/",e$patients[3L])),
    !length(intersect(completed,deferred)),nrow(vacc)==2,
    identical(snapshots$notification$patient,paste0("Patient/",e$patients[1])),
    identical(snapshots$notification$encounter,paste0("Encounter/",e$enc_id)),
    identical(snapshots$report$observation,paste0("Observation/",e$obs_id)))
  dangling <- tryCatch(fhirbuild::build_graph(list(notification=e$o)),error=identity)
  stopifnot(inherits(dangling,"fhirbuild_reference_error"))
  bad <- tempfile(fileext=".ndjson");on.exit(unlink(bad),add=TRUE)
  badbytes <- charToRaw('{"resourceType":"Immunization","id":"demo-a","id":"demo-b"}\n')
  writeBin(badbytes,bad)
  stopifnot(inherits(tryCatch(fhirviews::fhir_resources_strict(bad,source="file"),error=identity),"error"))
  err <- tryCatch(fhiretl::etl_run(bad,views$vaccination,con,"vaccination",batch_size=2L,replace=TRUE),error=identity)
  stopifnot(inherits(err,"fhiretl_error"))
  for(t in names(views))stopifnot(identical(snapshots[[t]],DBI::dbReadTable(con,t)),
      identical(cp[[t]],fhiretl::etl_checkpoint(con,t)))
  stopifnot(!"_fhiretl_stage"%in%DBI::dbListTables(con))
  cat("NEGATIVE dangling reference refused; duplicate member strict refusal/ETL rollback; all snapshots/checkpoints unchanged\n")
  cat("SURVEILLANCE one explicit notification Observation, Encounter, DiagnosticReport; NOT confirmed case/incidence\n")
  cat("COHORT explicitly eligible=3 completed=1 not_done=1 no_record=1, illustrative fraction 1/3, NOT population coverage or inferred nonvaccination\n")
  cat("EXTERNAL_MINIATURE_SURVEILLANCE PASS 8 resources 5 types 8 local edges 5 tables\n")
})
