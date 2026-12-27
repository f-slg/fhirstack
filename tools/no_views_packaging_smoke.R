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

plan<-stack_release_demo(fhirviews_version="0.5.1")
stopifnot(plan$status=="dry_run",!plan$remote_writes)
cat("PUBLISHED DEPENDENCY DRY RUN PASS; no model loaded or clinical data\n")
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
cat("FIVE SOURCE PACKAGING WITH EXISTING PUBLISHED FHIRVIEWS0.5.1 PASS; no fhirviews source artifact, submission or clinical claim\n")
