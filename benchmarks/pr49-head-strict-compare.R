# Two installed exact fhirviews lanes: same declared version, different API
# capability. This script never widens the existing strict stack pin gate.
stopifnot(Sys.getenv("QA_RUN")=="true",Sys.readlink("/proc/self/ns/net")!=Sys.getenv("QA_HOST_NS"),
          Sys.getenv("QA_UID")!="0",identical(system2("id","-u",stdout=TRUE),Sys.getenv("QA_UID")))
pin<-Sys.getenv("QA_VIEW_SHA")
head_pin<-"672ada20e29a878cd34ea05a5efcc4d6674c1f09"
strict_pin<-"8c5f4805699398f66080965fe4de7cf87510d8de"
stopifnot(pin%in%c(head_pin,strict_pin))
pins<-c(fhirviews=pin,fhircore="429a67d2ad7d8d9bf42ba85bcd0937fdb763a607",
      fhirbuild="7e722bccce608be7ac301051a728b58601576bc0",fhiretl="1fc072e74ddd7363a2f4541864dc68d8540ebb32",
      fhirstack="49a8b7bcba9fc26609016301f005fbd18c50af87",fhiromopflow="70b9ad548009a273655557c5a59cdcc12c16075d")
for(p in names(pins)) {
  d<-packageDescription(p)
  stopifnot(identical(d$RemoteSha,pins[[p]]),identical(d$RemoteUsername,"f-slg"),identical(d$RemoteRepo,p))
  cat("PIN",p,d$Version,d$RemoteSha,"\n")
}
stopifnot(packageVersion("fhirviews")=="0.6.0.9000")
strict_available<-"fhir_resources_strict"%in%getNamespaceExports("fhirviews")
stopifnot(identical(strict_available,pin==strict_pin))
cat("STRICT_API_AVAILABLE",strict_available,"PR49_HEAD",pin==head_pin,"\n")
# Official observed metadata only; no validator, full model imports or
# terminology replay repeated. Exact build new core gate independently checked.
catalog<-fhirbuild::build_core_observed("4.0.1",candidate_sha=pins[["fhircore"]])
stopifnot(nrow(catalog)==148L,sum(!catalog$abstract)==146L,
          setequal(catalog$resource_type[catalog$category=="special_payload"],c("Bundle","Binary","Parameters")),
          setequal(catalog$resource_type[catalog$abstract],c("Resource","DomainResource")))
map<-fhirviews::fhir_mapping_resources()
i<-order(map$resource,method="radix")
stopifnot(nrow(map)==143L,sum(map$level=="verified")==19L,sum(map$level=="general")==124L,
          setequal(map$resource,catalog$resource_type[catalog$category=="row_resource"]))
cat("DECLARATIONS_HASH",fhircore::core_wire_fingerprint(paste(map$resource[i],map$level[i],sep="|",collapse="\n")),
    "143_ordinary_19_verified_124_general_3_special_2_abstract\n")
# Existing reference QA exact script and matrix staged from 8c5f. Fixture gzip
# staged from each actual lane's exact source. Source script checks all 143
# declarations, id/unknown/malformed refusal, exact normalized fixtures,
# eight gap cases, Bundle construction and Binary/Parameters generic payloads.
fixture_dir<-Sys.getenv("QA_MATRIX_DIR")
stopifnot(dir.exists(fixture_dir))
gz<-file.path(fixture_dir,"tests/testthat/ejemplos-r4.ndjson.gz")
cat("FIXTURE_GZIP_SHA",digest::digest(gz,file=TRUE,algo="sha256"),"\n")
old<-getwd();setwd(fixture_dir)
tryCatch(sys.source(Sys.getenv("QA_MATRIX_SCRIPT"),envir=new.env(parent=globalenv())),finally=setwd(old))
cat("ACTUAL_R4_MATRIX_PASS",pin,"\n")
# Recent six dependency compatibility: no silent pin substitution or
# legacy reader fallback for the strict integrated partition/OMOP path.
scope<-"demo-pr49-compare"
M<-function(type,fields,constants=list(),refs=character())fhirbuild::build_mapping(type,fields,constants,refs)
p<-fhirbuild::build_source(data.frame(id="DEMO-P"),M("Patient",c(id="id"),list(active=TRUE)))
o<-fhirbuild::build_source(data.frame(id="DEMO-O",p="DEMO-P",v="12.00"),
     M("Observation",c(id="id","subject.reference"="p","valueQuantity.value"="v"),
       list(status="final","code.text"="synthetic","valueQuantity.unit"="toy"),c("subject.reference"="Patient")))
g<-fhirbuild::build_graph(list(patient=p,observation=o))
gm<-fhirbuild::build_manifest(g)
stopifnot(nrow(gm$resources)==2L,nrow(gm$references)==1L,gm$references$resolution=="local")
parts<-list(family=list(patient=p,observation=o))
plan<-fhirstack::stack_partition_preview(parts,scope,engine_lane="public-r4-persistent")
reviewed<-plan$engine_shas
stopifnot(identical(reviewed[["fhirviews"]],strict_pin),
          identical(reviewed[["fhirbuild"]],pins[["fhirbuild"]]),
          identical(reviewed[["fhircore"]],pins[["fhircore"]]),
          identical(reviewed[["fhiretl"]],pins[["fhiretl"]]))
bad<-reviewed;bad["fhirviews"]<-head_pin
err<-tryCatch(fhirstack::stack_partition_preview(parts,scope,run=TRUE,
    expected_engine_shas=bad,engine_lane="public-r4-persistent"),error=identity)
stopifnot(inherits(err,"fhirstack_partition_error"),err$code=="exact_reviewed_engine_pins_required")
result<-tryCatch(fhirstack::stack_partition_preview(parts,scope,run=TRUE,
    expected_engine_shas=reviewed,engine_lane="public-r4-persistent"),error=identity)
if(pin==strict_pin) {
  stopifnot(is.list(result),identical(result$status,"preview_complete"),result$manifest$resources==2L,
            result$manifest$local_references==1L,grepl('"value":12[.]00',rawToChar(result$ndjson)))
  strict<-fhirviews::fhir_resources_strict(result$ndjson,source="text")
  stopifnot(length(strict)==2L)
  dup<-tryCatch(fhirviews::fhir_resources_strict('{"resourceType":"Patient","id":"a","id":"b"}'),error=identity)
  stopifnot(inherits(dup,"fhirviews_error_json_strict"))
  cat("STRICT_PARTITION_ACCEPT canonical closed graph, duplicate-key refusal, exact recent vector\n")
} else {
  stopifnot(inherits(result,"fhirstack_partition_error"),result$code=="installed_engine_pin_mismatch")
  stopifnot(inherits(tryCatch(getExportedValue("fhirviews","fhir_resources_strict"),error=identity),"error"))
  cat("STRICT_PARTITION_REFUSE exact engine mismatch and absent strict reader; no fallback\n")
}
# Independent ETL candidate API handshake and isolated one-row preview.
# Expected strict SHA is refused on the older installed PR head; isolated
# explicitly pinned 672 preview (if supported) does not promote it to stack.
db<-DBI::dbConnect(RSQLite::SQLite(),":memory:")
tryCatch({
  DBI::dbWriteTable(db,"fictional_source",data.frame(id="DEMO-P"))
  DBI::dbExecute(db,"PRAGMA query_only=ON")
  if(pin==head_pin) {
    gate<-tryCatch(fhiretl::etl_preview_fhir(db,"SELECT id FROM fictional_source ORDER BY id",
      M("Patient",c(id="id")),dry_run=FALSE,max_rows=1L,
      expected_engine_shas=reviewed[c("fhirviews","fhirbuild")]),error=identity)
    stopifnot(inherits(gate,"fhiretl_error"))
    cat("ETL_STRICT_ENGINE_PIN_REFUSE\n")
  }
  iso<-tryCatch(fhiretl::etl_preview_fhir(db,"SELECT id FROM fictional_source ORDER BY id",
       M("Patient",c(id="id")),dry_run=FALSE,max_rows=1L,include_bundle=TRUE,
       expected_engine_shas=pins[c("fhirviews","fhirbuild")]),error=identity)
  if(inherits(iso,"error")) {
     stopifnot(pin==head_pin)
     cat("ISOLATED_ETL_PREVIEW_REFUSED",paste(class(iso),collapse="/"),if(is.null(iso$phase))"" else iso$phase,"\n")
  } else {
     stopifnot(iso$manifest$resources==1L,identical(jsonlite::parse_json(iso$bundle_json)$entry[[1]]$resource$id,"DEMO-P"))
     cat("ISOLATED_ETL_PREVIEW_PASS exact single fixture, not strict stack promotion\n")
  }
},finally=DBI::dbDisconnect(db))
# OMOP independent toy six table path. Only exact strict lane uses wire reader.
rr<-fhiromopflow::omop_drug_demo_resources()
if(strict_available) {
  text<-vapply(rr,function(x)as.character(jsonlite::toJSON(x,auto_unbox=TRUE,digits=NA,null="null")),character(1))
  parsed<-fhirviews::fhir_resources_strict(text,source="text")
  rr<-lapply(seq_along(parsed),function(i)parsed[[i]])
  stopifnot(identical(rr,fhiromopflow::omop_drug_demo_resources()))
}
v<-fhiromopflow::omop_synthetic_drug_vocabulary()
prov<-list(system="https://example.invalid/omop-preview/provenance",version="DEMO-V1",code="DEMO-EXTRACT")
om<-fhiromopflow::omop_preview_drugs(rr,v,v$version,v$sha256,scope,prov)
stopifnot(om$accepted,length(om$tables)==6L,all(vapply(om$tables,nrow,integer(1L))==1L))
cat("OMOP_TOY_SIX_TABLES_PASS",if(strict_available)"strict wire path" else "independent provided R list only; no strict bridge","\n")
# Only strict approved lane exercises mixed local ETL snapshot from
# canonical stack output, preserving the previously committed checkpoint.
if(strict_available) local({
  nd<-tempfile(fileext=".ndjson");badnd<-tempfile(fileext=".ndjson");on.exit(unlink(c(nd,badnd)),add=TRUE)
  writeBin(result$ndjson,nd)
  view<-list(resourceType="ViewDefinition",name="qa_patient",status="active",resource="Patient",
    select=list(list(column=list(list(name="id",path="getResourceKey()",type="id")))))
  con<-DBI::dbConnect(RSQLite::SQLite(),":memory:");on.exit(DBI::dbDisconnect(con),add=TRUE)
  a<-fhiretl::etl_run(nd,view,con,"qa_patient",batch_size=1L)
  b<-fhiretl::etl_run(nd,view,con,"qa_patient",batch_size=1L)
  cp<-fhiretl::etl_checkpoint(con,"qa_patient");rows<-DBI::dbReadTable(con,"qa_patient")
  stopifnot(a$status=="committed",b$status=="unchanged",identical(rows$id,"DEMO-P"),cp$rows==1L)
  writeLines(c(readLines(nd)[1L],'{"resourceType":"Patient","id":"a","id":"b"}'),badnd,useBytes=TRUE)
  e<-tryCatch(fhiretl::etl_run(badnd,view,con,"qa_patient",batch_size=1L,replace=TRUE),error=identity)
  stopifnot(inherits(e,"fhiretl_error"),identical(rows,DBI::dbReadTable(con,"qa_patient")),identical(cp,fhiretl::etl_checkpoint(con,"qa_patient")))
  cat("STRICT_ETL_SNAPSHOT_PASS one row committed/replayed, malformed rollback exact\n")
})
cat("PR49_COMPARE_LANE_PASS",pin,"strict_api",strict_available,"synthetic/normalized bounded fixture QA; not clinical certification\n")
