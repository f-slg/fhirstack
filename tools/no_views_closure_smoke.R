# Final ordinary source coexistence: exact versions; no candidate metadata.
library(fhirstack)
stopifnot(system2("id","-u",stdout=TRUE)!="0")
versions <- c(fhirviews="0.5.1",fhirbuild="0.2.0",fhircore="0.1.0",fhiretl="0.2.0",fhirstack="0.1.0",fhircdm="0.1.0")
for(p in names(versions)) {
  d <- packageDescription(p)
  stopifnot(identical(d$Version,versions[[p]]),is.null(d$RemoteSha),is.null(d$GithubSHA1),is.null(d$RemoteType))
}
stopifnot(!stack_release_check(fhirviews_version="0.6.0")$ready)
gate <- stack_release_check(strict=TRUE,capabilities=TRUE,fhirviews_version="0.5.1")
stopifnot(gate$ready,all(gate$status$version_matches),all(gate$status$capability_matches))
cat("PUBLISHED_DEPENDENCY_STABLE_GATE TRUE; corrective 0.6.0 gate remains false with 0.5.1\n")
print(gate$status)
d <- stack_release_demo(run=TRUE,directory_r4=Sys.getenv("FHIRSTACK_RELEASE_MODEL_R4"),fhirviews_version="0.5.1")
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
 wrong <- args;wrong$expected_versions[["fhirviews"]] <- "0.6.0";wrong$query <- "SELECT id, active_text FROM absent"
 e <- tryCatch(do.call(fhiretl::etl_preview_structural,wrong),error=identity)
 stopifnot(inherits(e,"fhiretl_error"),grepl("Installed engine",conditionMessage(e),fixed=TRUE))
 cat("FINAL ORDINARY R5: 2 synthetic Patient previews, explicit published 0.5.1 model gate, identical replay and corrective-version mismatch refused PASS\n")
},finally=DBI::dbDisconnect(con))
cat("FINAL ORDINARY R4/R5 COEXISTENCE PASS; no release or clinical conformance claim.\n")

# Independent CDM release: no dependence on FHIR reader or ETL namespace,
# no linkage to the stack Patient demo. Preserve the tested synthetic API.
stopifnot(!requireNamespace("fhiromopflow",quietly=TRUE),
          !"pcornet_preview_demographic"%in%getNamespaceExports("fhircdm"))
v<-fhircdm::omop_synthetic_drug_vocabulary();fixture<-fhircdm::omop_drug_demo_resources()
prov<-list(system="https://example.invalid/omop-preview/provenance",version="DEMO-V1",code="DEMO-EXTRACT")
a<-fhircdm::omop_preview_drugs(fixture,v,v$version,v$sha256,"demo-release-cdm",prov)
b<-fhircdm::omop_preview_drugs(rev(fixture),v,v$version,v$sha256,"demo-release-cdm",prov)
stopifnot(a$accepted,length(a$tables)==6L,all(vapply(a$tables,nrow,integer(1L))==1L),
          identical(a$tables,b$tables),identical(a$manifest,b$manifest),
          !a$manifest$complete_cdm,!a$manifest$remote_writes)
bad<-fixture;bad[[6L]]$context$reference<-"Encounter/DEMO-MISSING"
denied<-fhircdm::omop_preview_drugs(bad,v,v$version,v$sha256,"demo-release-cdm",prov,strict=FALSE)
stopifnot(!denied$accepted,is.null(denied$tables),is.null(denied$manifest))
cat("INDEPENDENT CDM 0.1.0 OMOP six fictional table shapes, reorder replay and missing context refusal PASS\n")
cat("FIVE SOURCE CLOSURE WITH EXISTING PUBLISHED FHIRVIEWS0.5.1 PASS; no fhirviews source artifact, submission or clinical claim\n")
