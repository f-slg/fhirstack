# Phase 2 six-project synthetic integration; exact pins supplied ONLY by authorized QA workflow.
# No package code imports other companion packages through this harness.
stopifnot(Sys.getenv("QA_RUN")=="true",Sys.readlink("/proc/self/ns/net")!=Sys.getenv("QA_HOST_NETNS"),
          Sys.getenv("QA_EXPECT_UID")!="0",identical(system2("id","-u",stdout=TRUE),Sys.getenv("QA_EXPECT_UID")))
pins <- c(fhirviews=Sys.getenv("QA_VIEW_SHA"),fhircore=Sys.getenv("QA_CORE_SHA"),
          fhirbuild=Sys.getenv("QA_BUILD_SHA"),fhiretl=Sys.getenv("QA_ETL_SHA"),
          fhirstack=Sys.getenv("QA_STACK_SHA"),fhiromopflow=Sys.getenv("QA_OMOP_SHA"))
stopifnot(all(grepl("^[0-9a-f]{40}$",pins)))
for(p in names(pins)) {
  d <- packageDescription(p)
  stopifnot(identical(d$RemoteSha,pins[[p]]),identical(d$RemoteUsername,"f-slg"),identical(d$RemoteRepo,p))
  cat("PIN",p,d$Version,d$RemoteSha,"\n")
}
need <- list(fhirviews=c("fhir_resources_strict","fhir_mapping_fields"),
             fhircore=c("core_terminology_open","core_terminology_manifest","core_terminology_member","core_terminology_map","core_model_manifest","core_terminology_r4_spec"),
             fhirbuild=c("build_core_model","build_release_inspect","build_mapping","build_graph","build_outcome_report"),
             fhiretl=c("etl_preview_fhir","etl_preview_structural","etl_run","etl_checkpoint","etl_incremental_file_create","etl_incremental_file_events","etl_incremental_file_checkpoint"),
             fhirstack=c("stack_manifest","stack_status","stack_check","stack_demo","stack_partition_preview"),
             fhiromopflow=c("omop_synthetic_drug_vocabulary","omop_drug_demo_resources","omop_preview_drugs"))
for(p in names(need))stopifnot(all(need[[p]]%in%getNamespaceExports(p)))
# Stack's existing baseline manifest must remain baseline-specific, not silently
# report a later development gate ready. The QA pin gate above is separate.
stopifnot(is.data.frame(fhirstack::stack_manifest()),is.list(fhirstack::stack_demo()))
print(fhirstack::stack_status())
f4 <- "sha256:610c62e18e2a4b1fc332da171113c4a1556c9a64e3320711bc09bfb1e91a8245"
f5 <- "sha256:f5f9b92e2c9556f82891795bf0d18b870019a4e296ea8b3d456efd440f95b2e1"
r4dir <- Sys.getenv("QA_R4_DIR"); r5dir <- Sys.getenv("QA_R5_DIR")
stopifnot(identical(fhircore::core_model_manifest(r4dir)$fingerprint,f4),
          identical(fhircore::core_model_manifest(r5dir)$fingerprint,f5))
r4 <- fhirbuild::build_core_model(r4dir,"4.0.1",candidate_sha=pins[["fhircore"]],expected_manifest=f4)
r5 <- fhirbuild::build_core_model(r5dir,"5.0.0",candidate_sha=pins[["fhircore"]],expected_manifest=f5)
stopifnot(identical(r4$manifest_fingerprint,f4),identical(r5$manifest_fingerprint,f5))
cat("MODEL exact R4/R5 manifests PASS\n")
scope <- "demo-phase2"
# Same source namespace, explicitly separate fixture identities: OMOP requires
# uppercase DEMO-; incremental Patient ledger requires lowercase demo- and
# exact minimal revision shape. Not the same patient; never case-fold.
fixture <- fhiromopflow::omop_drug_demo_resources()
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
# Reuse exact supported structural subset on Patient; graph itself is separate.
good<-fhirbuild::build_release_inspect(r4,P,preview=TRUE,datatypes=TRUE)
stopifnot(good$status=="supported_subset",identical(canon(good$resource),canon(P)))
bad<-P;bad$unknownField<-TRUE
denied<-fhirbuild::build_release_inspect(r4,bad,preview=TRUE,datatypes=TRUE)
stopifnot(denied$status!="supported_subset",is.null(denied$resource))
wire<-charToRaw(fhirbuild::build_bundle_json(graph,"collection",base_url="https://example.invalid/fhir"))
nd<-tempfile(fileext=".ndjson"); badfile<-tempfile(fileext=".ndjson")
run_all<-function() {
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
  par2<-fhirstack::stack_partition_preview(parts,scope,run=TRUE,workers=2L,engine_lane="public-r4-persistent",expected_engine_shas=nextplan$engine_shas)
  stopifnot(part$manifest$resources==7L,part$manifest$local_references==9L,
            identical(part$manifest,par2$manifest),identical(part$ndjson,par2$ndjson),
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
  cat("CANONICAL PARTITION 7 exact resources / 9 closed edges; two-worker parity, strict reader canonical parity, old-lane/duplicate refusal PASS\n")
  # Official public R4 complete flat systems only, exact archive provenance.
  public<-fhircore::core_terminology_r4_spec(Sys.getenv("QA_R4_ARCHIVE"),
    c("administrative-gender","encounter-status"),c("administrative-gender","encounter-status"),
    c("http://hl7.org/fhir/administrative-gender"="4.0.1","http://hl7.org/fhir/encounter-status"="4.0.1"))
  female<-fhircore::core_terminology_member(public$handle,"http://hl7.org/fhir/ValueSet/administrative-gender","4.0.1",
    "http://hl7.org/fhir/administrative-gender","4.0.1",resources[[1L]]$gender)
  finished<-fhircore::core_terminology_member(public$handle,"http://hl7.org/fhir/ValueSet/encounter-status","4.0.1",
    "http://hl7.org/fhir/encounter-status","4.0.1",resources[[2L]]$status)
  invalid<-fhircore::core_terminology_member(public$handle,"http://hl7.org/fhir/ValueSet/administrative-gender","4.0.1",
    "http://hl7.org/fhir/administrative-gender","4.0.1","DEMO-NOT-REAL")
  stopifnot(isTRUE(female$membership),isTRUE(finished$membership),!isTRUE(invalid$membership),
      nrow(public$artifacts)==4L,nrow(public$projection_ledger)>0L,
      identical(public$archive_sha256,"b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091"))
  cat("PUBLIC R4 official archive 2 selected CodeSystems/2 ValueSets, gender+encounter status membership and unknown rejection PASS\n")
  system_artifact<-function(url,codes)list(resourceType="CodeSystem",url=url,version=ver,
      status="active",caseSensitive=TRUE,content="complete",concept=lapply(codes,function(code)list(code=code)))
  value_artifact<-function(url,system,codes)list(resourceType="ValueSet",url=url,version=ver,status="active",
      compose=list(include=list(list(system=system,version=ver,concept=lapply(codes,function(code)list(code=code))))))
  map_artifact<-list(resourceType="ConceptMap",url=cm,version=ver,status="active",
      group=list(list(source=src,sourceVersion=ver,target=tgt,targetVersion=ver,
          element=list(list(code="DEMO-LAB",target=list(list(code="DEMO-X",equivalence="equivalent")))))))
  term<-fhircore::core_terminology_open(code_systems=lapply(list(system_artifact(src,c("DEMO-LAB","DEMO-OTHER")),
      system_artifact(tgt,"DEMO-X"),system_artifact(unit,"DEMO-UNIT")),bytes),
      value_sets=lapply(list(value_artifact(vs,src,"DEMO-LAB"),value_artifact(uv,unit,"DEMO-UNIT")),bytes),
      concept_maps=list(bytes(map_artifact)))
  tm<-fhircore::core_terminology_manifest(term);pin<-tm$context_fingerprint
  coding<-resources[[3L]]$code$coding[[1L]];q<-resources[[3L]]$valueQuantity
  member<-fhircore::core_terminology_member(term,vs,ver,coding$system,coding$version,coding$code)
  um<-fhircore::core_terminology_member(term,uv,ver,q$system,ver,q$code)
  map<-fhircore::core_terminology_map(term,cm,ver,coding$system,coding$version,coding$code,tgt,ver)
  stopifnot(isTRUE(member$membership),isTRUE(um$membership),map$status=="mapped_explicit",
    map$target_code=="DEMO-X",!("version"%in%names(q)),nrow(tm$artifacts)==6L)
  non<-fhircore::core_terminology_member(term,vs,ver,src,ver,"DEMO-OTHER")
  stopifnot(identical(non$status,"not_member"),!isTRUE(non$membership))
  # Toy policy result is explicitly synthetic; independently verified real
  # Validator bridge remains distinct and is NOT reenacted in this harness.
  report_for<-function(status,severity) {
    out<-bytes(list(resourceType="OperationOutcome",issue=list(list(severity=severity,
      code=if(severity=="information")"informational" else "code-invalid",diagnostics=paste("Synthetic QA toy policy",status)))))
    config<-bytes(list(context=pin,source_scope=scope,unit_version=ver,policy="synthetic-test-only"))
    manifest<-bytes(list(contract="offline-r4-outcome-v1",fixture_kind="synthetic-toy",fhir_version="4.0.1",
      model_manifest_sha256=sub("^sha256:","",f4),input_sha256=sha(wire),outcome_sha256=sha(out),
      validator=list(engine="synthetic-toy",version="1",artifact_sha256=sha(charToRaw("phase2-toy-policy")),configuration_sha256=sha(config))))
    list(out=out,manifest=manifest,result=fhirbuild::build_outcome_report(wire,out,manifest,sha(manifest)))
  }
  a<-report_for("toy member/map accepted","information")
  b<-report_for(non$status,"error")
  stopifnot(a$result$state=="no_reported_errors",b$result$state=="quarantine",a$result$closed_literal_graph,
    !a$result$clinical_validation,!a$result$execution_verified,identical(a$result$input_sha256,sha(wire)))
  stale<-c(wire,charToRaw(" "))
  err<-tryCatch(fhirbuild::build_outcome_report(stale,a$out,a$manifest,sha(a$manifest)),error=identity)
  stopifnot(inherits(err,"error"))
  cat("TERMINOLOGY toy version/member/map/unknown control; toy outcome provenance, quarantine and tamper PASS\n")
  # Local DBI construction preview of same Patient identity with exact engine pin.
  db<-DBI::dbConnect(RSQLite::SQLite(),":memory:")
  on.exit(DBI::dbDisconnect(db),add=TRUE,after=FALSE)
  DBI::dbWriteTable(db,"fictional_source",data.frame(id=P$id,birth=P$birthDate,gender=P$gender))
  DBI::dbExecute(db,"PRAGMA query_only=ON")
  pp<-fhiretl::etl_preview_fhir(db,"SELECT id,birth,gender FROM fictional_source ORDER BY id",
      M("Patient",c(id="id",birthDate="birth",gender="gender")),
      max_rows=1L,batch_size=1L,dry_run=FALSE,include_bundle=TRUE,expected_engine_shas=pins[c("fhirviews","fhirbuild")])
  got<-jsonlite::parse_json(pp$bundle_json,simplifyVector=FALSE)$entry[[1L]]$resource
  stopifnot(identical(canon(got),canon(P)),pp$manifest$resources==1L)
  # Distinct exact R5 structural preview, no semantic equivalence claim.
  sp<-fhiretl::etl_preview_structural(db,"SELECT id,birth,gender FROM fictional_source ORDER BY id","Patient",
      fields=c(id="id",birthDate="birth",gender="gender"),target_fhir_version="5.0.0",
      model_directory=r5dir,source_scope=scope,expected_engine_shas=pins[c("fhirviews","fhirbuild")],
      expected_core_sha=pins[["fhircore"]],dry_run=FALSE,max_rows=1L,include_resources=TRUE)
  stopifnot(sp$manifest$resources==1L,identical(sp$manifest$model_manifest,f5),
    identical(sp$manifest$clinical_validation,"not_attempted"))
  sp2<-fhiretl::etl_preview_structural(db,"SELECT id,birth,gender FROM fictional_source ORDER BY id","Patient",
      fields=c(id="id",birthDate="birth",gender="gender"),target_fhir_version="5.0.0",
      model_directory=r5dir,source_scope=scope,expected_engine_shas=pins[c("fhirviews","fhirbuild")],
      expected_core_sha=pins[["fhircore"]],dry_run=FALSE,max_rows=1L,previous=sp$manifest,include_resources=TRUE)
  stopifnot(sp2$reconciliation=="identical",identical(sp$resource_json,sp2$resource_json))
  wrong<-tryCatch(fhiretl::etl_preview_structural(db,"SELECT id,birth,gender FROM fictional_source ORDER BY id","Patient",
      fields=c(id="id",birthDate="birth",gender="gender"),target_fhir_version="5.0.0",model_directory=r5dir,
      source_scope=scope,expected_engine_shas=pins[c("fhirviews","fhirbuild")],expected_core_sha=strrep("0",40),
      dry_run=FALSE,max_rows=1L),error=identity)
  stopifnot(inherits(wrong,"fhiretl_error"))
  cat("ETL strict local query Patient exact preview and separate R5 structural subset PASS\n")
  # Actual snapshot local SQLite projection, separate destination connection.
  sink<-DBI::dbConnect(RSQLite::SQLite(),":memory:")
  on.exit(DBI::dbDisconnect(sink),add=TRUE,after=FALSE)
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
  # Persistent fixture metadata ledger: distinct lower-case synthetic Patient;
  # same source scope, separate resource identity and dedicated private /tmp.
  Sys.setenv(FHIRETL_PERSISTENT_SYNTHETIC="1")
  dir<-tempfile(pattern="fhiretl-synthetic-ledger-",tmpdir="/tmp")
  stopifnot(grepl("^/tmp/fhiretl-synthetic-ledger-[A-Za-z0-9]{8,40}$",dir),!file.exists(dir))
  alias<-paste0(dir,"-hardlink")
  on.exit(unlink(c(alias,dir),recursive=TRUE,force=TRUE),add=TRUE)
  cp_init<-fhiretl::etl_incremental_file_create(dir)
  stopifnot(cp_init$initialized,cp_init$events==0L)
  event<-function(seq,version,previous,op="record",active=TRUE) data.frame(event_id=paste0("evt-phase2-",seq),
    resource_id="demo-incremental-p",sequence=as.character(seq),version=version,previous_version=previous,
    operation=op,payload=if(op=="delete")"" else rawToChar(bytes(list(resourceType="Patient",id="demo-incremental-p",
      meta=list(versionId=version),active=active))),stringsAsFactors=FALSE)
  e<-rbind(event(1,"v-1",""),event(2,"v-2","v-1",active=FALSE))
  p<-fhiretl::etl_incremental_file_events(dir,e,scope)
  stopifnot(p$accepted==2L,identical(fhiretl::etl_incremental_file_checkpoint(dir),cp_init))
  commit<-fhiretl::etl_incremental_file_events(dir,e,scope,dry_run=FALSE,expected_checkpoint=p$checkpoint_before)
  cp0<-fhiretl::etl_incremental_file_checkpoint(dir)
  repeatp<-fhiretl::etl_incremental_file_events(dir,e,scope)
  replay<-fhiretl::etl_incremental_file_events(dir,e,scope,dry_run=FALSE,expected_checkpoint=repeatp$checkpoint_before)
  stopifnot(commit$status=="committed",replay$status=="unchanged",cp0$events==2L,cp0$keys==1L,
      identical(cp0,fhiretl::etl_incremental_file_checkpoint(dir)),!commit$resource_payloads_stored)
  stale<-tryCatch(fhiretl::etl_incremental_file_events(dir,e,scope,dry_run=FALSE,expected_checkpoint=p$checkpoint_before),error=identity)
  stopifnot(inherits(stale,"fhiretl_error"),identical(cp0,fhiretl::etl_incremental_file_checkpoint(dir)))
  gap<-event(4,"v-4","v-3");gp<-fhiretl::etl_incremental_file_events(dir,gap,scope)
  qg<-fhiretl::etl_incremental_file_events(dir,gap,scope,dry_run=FALSE,expected_checkpoint=gp$checkpoint_before)
  stopifnot(qg$accepted==0L,qg$quarantined==1L,identical(qg$quarantine$reason,"sequence_gap"))
  e3<-event(3,"v-3","v-2");p3<-fhiretl::etl_incremental_file_events(dir,e3,scope)
  cp1<-fhiretl::etl_incremental_file_checkpoint(dir)
  fault<-testthat::with_mocked_bindings(
    tryCatch(fhiretl::etl_incremental_file_events(dir,e3,scope,dry_run=FALSE,expected_checkpoint=p3$checkpoint_before),error=identity),
    .inc_write_checkpoint=function(con,state)stop("synthetic-QA-stage-fault"),.package="fhiretl")
  stopifnot(inherits(fault,"fhiretl_error"),identical(cp1,fhiretl::etl_incremental_file_checkpoint(dir)))
  stopifnot(file.link(file.path(dir,"ledger.sqlite"),alias))
  refused<-tryCatch(fhiretl::etl_incremental_file_checkpoint(dir),error=identity)
  stopifnot(inherits(refused,"fhiretl_error"),grepl("Hard links",conditionMessage(refused),fixed=TRUE))
  unlink(alias);stopifnot(identical(cp1,fhiretl::etl_incremental_file_checkpoint(dir)))
  cat("PERSISTENT reopened private synthetic metadata: 2 events/1 key, replay/stale/gap quarantine, staged rollback and hardlink refusal PASS\n")
  # OMOP drug/event API accepts exact plain resources, never auto maps standard codes.
  vv<-fhiromopflow::omop_synthetic_drug_vocabulary()
  prov<-list(system=paste0(base,"provenance"),version=ver,code="DEMO-EXTRACT")
  om<-fhiromopflow::omop_preview_drugs(resources,vv,vv$version,vv$sha256,scope,prov)
  om2<-fhiromopflow::omop_preview_drugs(rev(resources),vv,vv$version,vv$sha256,scope,prov)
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
  refused<-fhiromopflow::omop_preview_drugs(badom,vv,vv$version,vv$sha256,scope,prov,strict=FALSE)
  stopifnot(!refused$accepted,is.null(refused$tables),is.null(refused$manifest))
  cat("OMOP six synthetic tables / 7 rows exact FK/identity/reordered manifest and Patient projection; integer drug count not clinical dose PASS\n")
  cat("RECENT SIX PROJECT SYNTHETIC INTEGRATION PASS; no clinical certification, real data, or production release\n")
}
run_all()
