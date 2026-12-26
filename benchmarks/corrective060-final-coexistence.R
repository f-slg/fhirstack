# Final ordinary source coexistence: exact versions; no candidate metadata.
library(fhirstack)
stopifnot(Sys.readlink("/proc/self/ns/net")!=Sys.getenv("QA_HOST_NS"),
          identical(system2("id","-u",stdout=TRUE),Sys.getenv("QA_UID")),Sys.getenv("QA_UID")!="0")
versions <- c(fhirviews="0.6.0",fhirbuild="0.2.0",fhircore="0.1.0",fhiretl="0.2.0")
for(p in names(versions)) {
  d <- packageDescription(p)
  stopifnot(identical(d$Version,versions[[p]]),is.null(d$RemoteSha),is.null(d$GithubSHA1))
}
stopifnot(!stack_release_check()$ready)
gate <- stack_release_check(strict=TRUE,capabilities=TRUE,fhirviews_version="0.6.0")
stopifnot(gate$ready)
print(gate$status)
d <- stack_release_demo(run=TRUE,directory_r4=Sys.getenv("FHIRSTACK_RELEASE_MODEL_R4"),fhirviews_version="0.6.0")
stopifnot(d$status=="verified_synthetic",d$first=="committed",d$repeated=="unchanged",nrow(d$rows)==2L,!d$remote_writes)
print(d[c("status","model_fingerprint","catalog_counts","first","repeated","rows","remote_writes")])
model <- Sys.getenv("FHIRSTACK_RELEASE_MODEL_R5")
pin <- "sha256:f5f9b92e2c9556f82891795bf0d18b870019a4e296ea8b3d456efd440f95b2e1"
con <- DBI::dbConnect(RSQLite::SQLite(),":memory:")
tryCatch({
 DBI::dbWriteTable(con,"demo",data.frame(id=c("DEMO-P1","DEMO-P2"),active_text=c("true","false")))
 DBI::dbExecute(con,"PRAGMA query_only=ON")
 args <- list(con=con,query="SELECT id, active_text FROM demo ORDER BY id",resource="Patient",
   fields=c(id="id",active="active_text"),target_fhir_version="5.0.0",model_directory=model,
   source_scope="demo-release",engine_mode="release",expected_versions=versions[c("fhirviews","fhirbuild","fhircore")],
   expected_model_manifest=pin,dry_run=FALSE,include_resources=TRUE)
 a <- do.call(fhiretl::etl_preview_structural,args)
 stopifnot(a$manifest$resources==2,a$manifest$model_manifest==pin,
     identical(a$manifest$clinical_validation,"not_attempted"),
     all(vapply(a$manifest$engines,function(e)identical(e$sha,NA_character_),logical(1))))
 patients <- lapply(a$resource_json,jsonlite::parse_json,simplifyVector=FALSE)
 stopifnot(identical(patients[[1]]$id,"DEMO-P1"),isTRUE(patients[[1]]$active),
     identical(patients[[2]]$id,"DEMO-P2"),identical(patients[[2]]$active,FALSE))
 b <- do.call(fhiretl::etl_preview_structural,c(args,list(previous=a$manifest)))
 stopifnot(b$reconciliation=="identical")
 wrong <- args;wrong$expected_versions[["fhirviews"]] <- "0.5.1";wrong$query <- "SELECT id, active_text FROM absent"
 e <- tryCatch(do.call(fhiretl::etl_preview_structural,wrong),error=identity)
 stopifnot(inherits(e,"fhiretl_error"),grepl("Installed engine",conditionMessage(e),fixed=TRUE))
 cat("FINAL ORDINARY R5: 2 synthetic Patient previews, explicit 0.6.0 model gate, identical replay and old-version mismatch refused PASS\n")
},finally=DBI::dbDisconnect(con))
cat("FINAL ORDINARY R4/R5 COEXISTENCE PASS; no release or clinical conformance claim.\n")
