# Exact six-project R regression after repository/package rename. Separate
# installation per lane, no change to the historic release or OMOP contracts.
stopifnot(Sys.getenv("QA_RUN")=="true",Sys.readlink("/proc/self/ns/net")!=Sys.getenv("QA_HOST_NS"),
 Sys.getenv("QA_UID")!="0",identical(system2("id","-u",stdout=TRUE),Sys.getenv("QA_UID")))
pins<-c(fhirviews="8c5f4805699398f66080965fe4de7cf87510d8de",
 fhircore="429a67d2ad7d8d9bf42ba85bcd0937fdb763a607",fhirbuild="7e722bccce608be7ac301051a728b58601576bc0",
 fhiretl="1fc072e74ddd7363a2f4541864dc68d8540ebb32",fhirstack="49a8b7bcba9fc26609016301f005fbd18c50af87",
 fhircdm=Sys.getenv("QA_CDM_SHA"))
pcor_pin<-"0a66fa65e572ab217c4df029e418a324745a6df1"
stopifnot(pins[["fhircdm"]]%in%c("26580cdb901b7dd0202eab2d31550e70a3788236",pcor_pin),
 !requireNamespace("fhiromopflow",quietly=TRUE))
for(p in names(pins)){
 d<-packageDescription(p)
 stopifnot(identical(d$Package,p),identical(d$RemoteRepo,p),identical(d$RemoteUsername,"f-slg"),identical(d$RemoteSha,pins[[p]]))
 cat("PIN",p,d$Version,d$RemoteSha,"\n")
}
stopifnot(packageVersion("fhircdm")==if(pins[["fhircdm"]]==pcor_pin)"0.0.4.9000" else "0.0.3.9000")
stopifnot(identical("pcornet_preview_demographic"%in%getNamespaceExports("fhircdm"),pins[["fhircdm"]]==pcor_pin))
catalog<-fhirbuild::build_core_observed("4.0.1",candidate_sha=pins[["fhircore"]])
stopifnot(nrow(catalog)==148L,sum(!catalog$abstract)==146L,sum(catalog$category=="row_resource")==143L)
wrong<-tryCatch(fhirbuild::build_core_observed("4.0.1",candidate_sha=strrep("0",40L)),error=identity)
stopifnot(inherits(wrong,"error"))
cat("CORE exact candidate metadata 146 concrete,143 ordinary and incorrect core pin refusal PASS\n")
scope <- "demo-phase2"
# Same source namespace, explicitly separate fixture identities: OMOP requires
# uppercase DEMO-; incremental Patient ledger requires lowercase demo- and
# exact minimal revision shape. Not the same patient; never case-fold.
fixture <- fhircdm::omop_drug_demo_resources()
base <- "https://example.invalid/omop-preview/"
src <- paste0(base,"lab-code"); unit <- paste0(base,"unit")
tgt <- "https://example.invalid/phase2/toy-target"
vs <- "https://example.invalid/phase2/toy-lab-vs"
uv <- "https://example.invalid/phase2/toy-unit-vs"
cm <- "https://example.invalid/phase2/toy-map"
ver <- "DEMO-V1"
bytes <- function(x)charToRaw(as.character(jsonlite::toJSON(x,auto_unbox=TRUE,null="null",digits=NA,na="null")))
sha <- function(x) digest::digest(x,algo="sha256",serialize=FALSE)
jsha <- function(x)paste0("sha256:",sha(bytes(x)))
canon <- function(x) {
  if(!is.list(x)) return(x)
  if(!is.null(names(x))) x<-x[order(names(x),method="radix")]
  lapply(x,canon)
}
# Source fixture selected exactly; no implicit projection or field stripping.
P<-fixture[[1L]]; V<-fixture[[2L]]; O<-fixture[[3L]]; C<-fixture[[4L]]; D<-fixture[[5L]]; A<-fixture[[6L]]
stopifnot(identical(vapply(fixture,function(x)x$resourceType,character(1)),
  c("Patient","Encounter","Observation","Condition","Procedure","MedicationAdministration")))
M<-function(type,fields,constants=list(),refs=character()) fhirbuild::build_mapping(type,fields,constants,refs)
source <- function(type,data,fields,constants=list(),refs=character())
  fhirbuild::build_source(data,M(type,fields,constants,refs))
cp <- function(x) sub("^[^/]+/","",x$reference)
code_const <- function(x) {
  cd<-x$coding[[1L]]
  list("code.coding[0].system"=cd$system,"code.coding[0].version"=cd$version,"code.coding[0].code"=cd$code)
}
sources<-list(
 patient=source("Patient",data.frame(id=P$id,birth=P$birthDate,gender=P$gender),
              c(id="id",birthDate="birth",gender="gender")),
 encounter=source("Encounter",data.frame(id=V$id,patient=cp(V$subject),
               start=V$period$start,end=V$period$end),
               c(id="id","subject.reference"="patient","period.start"="start","period.end"="end"),
               list(status=V$status,"class.system"=V$class$system,"class.version"=V$class$version,"class.code"=V$class$code),
               c("subject.reference"="Patient")),
 observation=source("Observation",data.frame(id=O$id,patient=cp(O$subject),visit=cp(O$encounter),
               value=as.character(O$valueQuantity$value),when=O$effectiveDateTime),
               c(id="id","subject.reference"="patient","encounter.reference"="visit","valueQuantity.value"="value",effectiveDateTime="when"),
               c(list(status=O$status,"valueQuantity.unit"=O$valueQuantity$unit,"valueQuantity.system"=O$valueQuantity$system,
                 "valueQuantity.code"=O$valueQuantity$code),code_const(O$code)),
               c("subject.reference"="Patient","encounter.reference"="Encounter")),
 condition=source("Condition",data.frame(id=C$id,patient=cp(C$subject),visit=cp(C$encounter),when=C$onsetDateTime),
               c(id="id","subject.reference"="patient","encounter.reference"="visit",onsetDateTime="when"),
               c(list("clinicalStatus.coding[0].system"=C$clinicalStatus$coding[[1]]$system,
                      "clinicalStatus.coding[0].code"=C$clinicalStatus$coding[[1]]$code,
                      "verificationStatus.coding[0].system"=C$verificationStatus$coding[[1]]$system,
                      "verificationStatus.coding[0].code"=C$verificationStatus$coding[[1]]$code),code_const(C$code)),
               c("subject.reference"="Patient","encounter.reference"="Encounter")),
 procedure=source("Procedure",data.frame(id=D$id,patient=cp(D$subject),visit=cp(D$encounter),when=D$performedDateTime),
               c(id="id","subject.reference"="patient","encounter.reference"="visit",performedDateTime="when"),
               c(list(status=D$status),code_const(D$code)),c("subject.reference"="Patient","encounter.reference"="Encounter")),
 drug=source("MedicationAdministration",data.frame(id=A$id,patient=cp(A$subject),visit=cp(A$context),
             start=A$effectivePeriod$start,end=A$effectivePeriod$end,dose=as.character(A$dosage$dose$value)),
             c(id="id","subject.reference"="patient","context.reference"="visit","effectivePeriod.start"="start",
               "effectivePeriod.end"="end","dosage.dose.value"="dose"),
             list(status=A$status,"medicationCodeableConcept.coding[0].system"=A$medicationCodeableConcept$coding[[1]]$system,
               "medicationCodeableConcept.coding[0].version"=A$medicationCodeableConcept$coding[[1]]$version,
               "medicationCodeableConcept.coding[0].code"=A$medicationCodeableConcept$coding[[1]]$code,
               "dosage.dose.system"=A$dosage$dose$system,"dosage.dose.unit"=A$dosage$dose$unit,
               "dosage.dose.code"=A$dosage$dose$code),c("subject.reference"="Patient","context.reference"="Encounter"))
)
# Additional isolated fictional Patient is a distinct identity, not inferred.
P2<-list(resourceType="Patient",id="DEMO-P2",gender="unknown",birthDate="2000")
extra<-list(patient=source("Patient",data.frame(id=P2$id,birth=P2$birthDate,gender=P2$gender),
  c(id="id",birthDate="birth",gender="gender")))
all_sources<-c(sources,list(extra_patient=extra$patient))
graph<-fhirbuild::build_graph(all_sources); gm<-fhirbuild::build_manifest(graph)
stopifnot(nrow(gm$resources)==7L,nrow(gm$references)==9L,
          !anyDuplicated(gm$resources$key),all(gm$references$resolution=="local"),
          identical(gm$references$target,gm$references$resolved_key))

local({
 nd<-tempfile(fileext=".ndjson");badfile<-tempfile(fileext=".ndjson")
 on.exit(unlink(c(nd,badfile)),add=TRUE)
  parts<-list("closed-family"=sources,"isolated-patient"=extra)
  prior<-fhirstack::stack_partition_preview(parts,scope)
  nextplan<-fhirstack::stack_partition_preview(parts,scope,engine_lane="public-r4-persistent")
  stopifnot(identical(prior$engine_shas[["fhircore"]],"445b4055b0412a659acb28b5ea611d4a5f8111d2"),
            identical(nextplan$engine_shas,pins[c("fhirviews","fhircore","fhirbuild","fhiretl")]))
  laneerr<-tryCatch(fhirstack::stack_partition_preview(parts,scope,engine_lane="unknown"),error=identity)
  stopifnot(inherits(laneerr,"fhirstack_partition_error"))
  wrong<-tryCatch(fhirstack::stack_partition_preview(parts,scope,run=TRUE,expected_engine_shas=nextplan$engine_shas),error=identity)
  stopifnot(inherits(wrong,"fhirstack_partition_error"))
  part<-fhirstack::stack_partition_preview(parts,scope,run=TRUE,engine_lane="public-r4-persistent",expected_engine_shas=nextplan$engine_shas)
  stopifnot(part$manifest$resources==7L,part$manifest$local_references==9L,
            
            identical(part$manifest$wire_sha256,fhircore::core_wire_fingerprint(part$ndjson)),
            identical(part$manifest$wire_contract,"ndjson-lf-record-delimiters-v1"),!any(part$ndjson==as.raw(13L)))
  dup_parts<-parts;dup_parts[["isolated-patient"]]<-list(patient=sources$patient)
  de<-tryCatch(fhirstack::stack_partition_preview(dup_parts,scope,run=TRUE,engine_lane="public-r4-persistent",expected_engine_shas=nextplan$engine_shas),error=identity)
  stopifnot(inherits(de,"fhirstack_partition_error"),de$code=="global_identity_collision")
  writeBin(part$ndjson,nd)
  strict <- fhirviews::fhir_resources_strict(nd,source="file")
  resources <- lapply(seq_along(strict),function(i)strict[[i]])
  # Exact canonical equivalence on strict parsed direct resource lines. No
  # coercion, no loss of required data, and no Bundle flattening as source.
  stopifnot(identical(canon(resources),canon(c(fixture,list(P2)))),is.integer(resources[[3L]]$valueQuantity$value),
            is.integer(resources[[6L]]$dosage$dose$value))
  cat("CANONICAL PARTITION 7 exact resources / 9 closed edges; strict reader canonical parity, old-lane/duplicate refusal PASS\n")
  # Actual snapshot local SQLite projection, separate destination connection.
  sink<-DBI::dbConnect(RSQLite::SQLite(),":memory:")
  on.exit(DBI::dbDisconnect(sink),add=TRUE)
  view<-list(resourceType="ViewDefinition",name="qa_patient",status="active",resource="Patient",
      select=list(list(column=list(list(name="id",path="getResourceKey()",type="id")))))
  first<-fhiretl::etl_run(nd,view,sink,"patients",batch_size=1L)
  again<-fhiretl::etl_run(nd,view,sink,"patients",batch_size=1L)
  rows<-DBI::dbReadTable(sink,"patients");snap<-fhiretl::etl_checkpoint(sink,"patients")
  stopifnot(first$status=="committed",again$status=="unchanged",setequal(rows$id,c(P$id,P2$id)),snap$rows==2L)
  dup<- '{"resourceType":"Patient","id":"DEMO-A","id":"DEMO-B"}'
  writeLines(c(readLines(nd)[1L],dup),badfile,useBytes=TRUE)
  err<-tryCatch(fhiretl::etl_run(badfile,view,sink,"patients",batch_size=1L,replace=TRUE),error=identity)
  stopifnot(inherits(err,"fhiretl_error"),identical(DBI::dbReadTable(sink,"patients"),rows),
    identical(fhiretl::etl_checkpoint(sink,"patients"),snap))
  # OMOP drug/event API accepts exact plain resources, never auto maps standard codes.
  vv<-fhircdm::omop_synthetic_drug_vocabulary()
  prov<-list(system=paste0(base,"provenance"),version=ver,code="DEMO-EXTRACT")
  om<-fhircdm::omop_preview_drugs(resources,vv,vv$version,vv$sha256,scope,prov)
  om2<-fhircdm::omop_preview_drugs(rev(resources),vv,vv$version,vv$sha256,scope,prov)
  stopifnot(om$accepted,identical(om$tables,om2$tables),identical(om$identity,om2$identity),
    identical(om$manifest,om2$manifest),length(om$tables)==6L,nrow(om$tables$PERSON)==2L,
    all(vapply(om$tables[names(om$tables)!="PERSON"],nrow,integer(1))==1L),
    setequal(om$tables$PERSON$person_source_value,rows$id))
  person<-om$tables$PERSON$person_id[match(P$id,om$tables$PERSON$person_source_value)];visit<-om$tables$VISIT_OCCURRENCE$visit_occurrence_id
  stopifnot(identical(om$tables$VISIT_OCCURRENCE$person_id,person))
  for(t in c("MEASUREMENT","CONDITION_OCCURRENCE","PROCEDURE_OCCURRENCE","DRUG_EXPOSURE"))
    stopifnot(identical(om$tables[[t]]$person_id,person),identical(om$tables[[t]]$visit_occurrence_id,visit))
  stopifnot(identical(om$tables$DRUG_EXPOSURE$quantity,1),is.na(om$tables$DRUG_EXPOSURE$days_supply),
    !om$manifest$complete_cdm,!om$manifest$remote_writes,
    identical(om$manifest$clinical_validation,"not_performed"),
    identical(om$manifest$target_tables_sha256,jsha(om$tables)),
    identical(om$manifest$normalized_ledger_sha256,jsha(om$ledger[setdiff(names(om$ledger),"input_index")])),
    identical(om$manifest$manifest_sha256,jsha(om$manifest[setdiff(names(om$manifest),"manifest_sha256")])))
  badom<-resources;badom[[6L]]$context$reference<-"Encounter/DEMO-MISSING"
  refused<-fhircdm::omop_preview_drugs(badom,vv,vv$version,vv$sha256,scope,prov,strict=FALSE)
  stopifnot(!refused$accepted,is.null(refused$tables),is.null(refused$manifest))
  cat("OMOP six synthetic tables / 7 rows exact FK/identity/reordered manifest and Patient projection; integer drug count not clinical dose PASS\n")

  # Independent optional PCORnet 7.0 preview of the same strict Patient
  # snapshot. Caller-supplied pseudonyms; no OMOP person-id linkage or
  # cross-source equivalence implied. Scope B tests same source id separately.
  if(pins[["fhircdm"]]==pcor_pin){
   patients<-Filter(function(r)identical(r$resourceType,"Patient"),resources)
   stopifnot(length(patients)==2L,setequal(vapply(patients,function(r)r$id,""),rows$id))
   pin<-paste0("sha256:5cd5994efce9576d9cc049bc0d83c6423f79b9e6bdbf6b65771e360020f3477b")
   schema<-fhircdm::pcornet_schema("7.0")
   stopifnot(identical(schema$sheet_sha256,pin))
   cw<-data.frame(source_scope=c(scope,scope,"demo-separate-source"),source_id=c(P$id,P2$id,P$id),
    PATID=c("PX-0000000000000011","PX-0000000000000012","PX-0000000000000013"),stringsAsFactors=FALSE)
   p<-fhircdm::pcornet_preview_demographic(patients,cw,scope,pin,synthetic=TRUE)
   r<-fhircdm::pcornet_preview_demographic(rev(patients),cw[3:1,],scope,pin,synthetic=TRUE)
   tab<-p$tables$DEMOGRAPHIC
   stopifnot(identical(p,r),nrow(tab)==2L,ncol(tab)==24L,identical(names(tab),schema$columns$field),
     identical(tab$PATID,cw$PATID[1:2]),identical(as.character(tab$BIRTH_DATE),c(P$birthDate,NA_character_)),
     inherits(tab$BIRTH_DATE,"Date"),all(tab$SEX=="NI"),all(tab$GENDER_IDENTITY=="NI"),
     all(is.na(tab$RAW_SEX)),!p$manifest$full_demographic_conformance)
   ps<-fhircdm::pcornet_preview_demographic(list(patients[[1L]]),cw,"demo-separate-source",pin,synthetic=TRUE)
   stopifnot(identical(ps$tables$DEMOGRAPHIC$PATID,cw$PATID[3L]),
     !ps$tables$DEMOGRAPHIC$PATID%in%tab$PATID)
   err<-tryCatch(fhircdm::pcornet_preview_demographic(patients,cw,"demo-separate-source",pin,synthetic=TRUE),error=identity)
   err2<-tryCatch(fhircdm::pcornet_preview_demographic(patients,cw,scope,paste0("sha256:",strrep("0",64L)),synthetic=TRUE),error=identity)
   badcw<-cw;badcw$PATID[3L]<-badcw$PATID[1L]
   err3<-tryCatch(fhircdm::pcornet_preview_demographic(patients,badcw,scope,pin,synthetic=TRUE),error=identity)
   stopifnot(inherits(err,"pcornet_preview_error"),err$reason=="missing_scoped_crosswalk",
    inherits(err2,"pcornet_preview_error"),err2$reason=="schema_pin_mismatch",
    inherits(err3,"pcornet_preview_error"),err3$reason=="ambiguous_crosswalk")
   # No raw source ID or OMOP person id in demographic output. Independent
   # schema shape, not complete PCORnet or cross-model identity linkage.
   stopifnot(!any(grepl("DEMO-",as.character(unlist(p)),fixed=TRUE)))
   cat("PCORNET_SEPARATE_PASS 2 rows 24 columns full/partial date no imputation; explicit scoped crosswalk same-ID-other-source distinct; replay/three guards; schema",schema$schema_fingerprint,"result",p$manifest$output_fingerprint,"\n")
  }
  cat("CONSOLIDATED_SIX_PASS",pins[["fhircdm"]],"six OMOP tables, no previous namespace installed, strict exact candidates; not clinical certification\n")
})
