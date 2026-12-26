# QA-only exact development package integration and offline worker test.
library(fhirstack)
stopifnot(Sys.getenv("PARTITION_PORTABLE_QA")=="true",
          Sys.info()[["sysname"]] %in% c("Windows","Darwin","Linux"))
cat("PORTABLE_PLATFORM",Sys.info()[["sysname"]],R.version$platform,R.version.string,"\n")
# No Linux network namespace is asserted here; fixture is entirely local.
fixture<-function(ids) {
  p<-data.frame(id=sprintf("demo-p-%02d",ids))
  o<-data.frame(id=sprintf("demo-o-%02d",ids),p=p$id,quantity=rep("12.00",length(ids)))
  list(patient=fhirbuild::build_source(p,fhirbuild::build_mapping("Patient",c(id="id"))),
    observation=fhirbuild::build_source(o,fhirbuild::build_mapping("Observation",
      c(id="id","subject.reference"="p","valueQuantity.value"="quantity"),
      constants=list(status="final","code.text"="Synthetic","valueQuantity.unit"="toy"),
      references=c("subject.reference"="Patient"))))
}
parts<-list(first=fixture(1:3),second=fixture(4:6),third=fixture(7:9))
snapshot_temp<-function() sort(list.files(tempdir(),pattern="^fhirstack-partition-",full.names=TRUE,all.files=TRUE))
before<-snapshot_temp()
p<-stack_partition_preview(parts,"demo-partition-qa")
stopifnot(p$status=="plan",identical(p$input_rows,rep(6L,3L)),identical(snapshot_temp(),before))
pins<-p$engine_shas
serial<-stack_partition_preview(parts,"demo-partition-qa",run=TRUE,expected_engine_shas=pins)
repeat_serial<-stack_partition_preview(parts,"demo-partition-qa",run=TRUE,expected_engine_shas=pins)
stopifnot(serial$status=="preview_complete",repeat_serial$status=="preview_complete",
          serial$manifest$resources==18L,serial$manifest$local_references==9L,
          identical(serial$manifest,repeat_serial$manifest),identical(serial$identities,repeat_serial$identities),
          identical(serial$ndjson,repeat_serial$ndjson),identical(snapshot_temp(),before),
          identical(serial$manifest$wire_sha256,fhircore::core_wire_fingerprint(serial$ndjson)),
          grepl('"value":12[.]00',rawToChar(serial$ndjson)))
strict<-fhirviews::fhir_resources_strict(serial$ndjson,source="text")
keys<-vapply(seq_along(strict),function(i) paste(strict[[i]]$resourceType,strict[[i]]$id,sep="/"),character(1L))
stopifnot(identical(keys,serial$identities$key),!anyDuplicated(keys))
# Independent literal manifest hash calculation.
m<-serial$manifest;reg<-serial$identities;a<-m$partitions
lines<-c(m$contract,paste0("wire=",m$wire_contract),m$source_scope,paste(names(pins),pins,sep="="),
         paste(a$partition,a$resources,a$local_references,a$bytes,a$wire_sha256,sep="|"),
         paste(reg$partition,reg$key,sep="|"),m$wire_sha256)
stopifnot(identical(m$manifest_sha256,fhircore::core_wire_fingerprint(paste(lines,collapse="\n"))))
err<-function(expr,code) {
  e<-tryCatch(force(expr),error=identity)
  stopifnot(inherits(e,"fhirstack_partition_error"),identical(e$code,code),identical(snapshot_temp(),before),
            !grepl("demo-p-|demo-o-",conditionMessage(e)))
  cat("REFUSAL",code,"\n")
}
# Duplicate entire second partition creates global collisions despite
# each partition independently valid. No partial result or temp output.
dup<-parts;dup$second<-fixture(1:3)
err(stack_partition_preview(dup,"demo-partition-qa",run=TRUE,expected_engine_shas=pins),"global_identity_collision")
# Reference in second partition points to Patient that exists only in first.
cross<-parts;cross$second$observation$data$p[1L]<-"demo-p-01"
err(stack_partition_preview(cross,"demo-partition-qa",run=TRUE,expected_engine_shas=pins),"closed_graph_refused")
# Completely missing reference in final partition; serial path only.
bad<-parts;bad$third$observation$data$p[1L]<-"demo-p-missing"
err(stack_partition_preview(bad,"demo-partition-qa",run=TRUE,expected_engine_shas=pins),"closed_graph_refused")
if(Sys.info()[["sysname"]]=="Linux") {
  two<-stack_partition_preview(parts,"demo-partition-qa",run=TRUE,workers=2L,expected_engine_shas=pins)
  stopifnot(identical(serial$manifest,two$manifest),identical(serial$ndjson,two$ndjson),
            identical(serial$identities,two$identities),identical(serial$raw_source,two$raw_source),
            identical(snapshot_temp(),before))
  err(stack_partition_preview(bad,"demo-partition-qa",run=TRUE,workers=2L,expected_engine_shas=pins),"closed_graph_refused")
  cat("LINUX_TWO_WORKER_CANONICAL_PARITY PASS\n")
} else {
  err(stack_partition_preview(parts,"demo-partition-qa",workers=2L),"two_workers_requires_noninteractive_linux_and_two_partitions")
  err(stack_partition_preview(parts,"demo-partition-qa",run=TRUE,workers=2L,expected_engine_shas=pins),"two_workers_requires_noninteractive_linux_and_two_partitions")
}
# Wrong metadata pin, input row/byte bounds and total output bound.
wrong<-pins;wrong["fhirbuild"]<-strrep("0",40)
err(stack_partition_preview(parts,"demo-partition-qa",run=TRUE,expected_engine_shas=wrong),"exact_reviewed_engine_pins_required")
err(stack_partition_preview(parts,"demo-partition-qa",max_partition_rows=5L),"partition_input_limit")
err(stack_partition_preview(parts,"demo-partition-qa",max_total_rows=17L),"total_input_limit")
err(stack_partition_preview(parts,"demo-partition-qa",max_partition_bytes=10L),"partition_input_limit")
# A high output expansion proves wire byte cap after graph write. Caller
# source rows can be small yet use a relatively long constant repeated.
# Construct ordinary source table with 40 small Patient ids; same long text
# identifier constant per row, unbounded repeat not allowed in result.
big<-fhirbuild::build_source(data.frame(id=sprintf("demo-x-%02d",1:40)),
  fhirbuild::build_mapping("Patient",c(id="id"),constants=list("identifier[0].value"=strrep("x",2000))))
expanded<-list(one=list(p=big))
planbig<-stack_partition_preview(expanded,"demo-partition-qa")
stopifnot(planbig$estimated_input_bytes[1]<50000)
err(stack_partition_preview(expanded,"demo-partition-qa",run=TRUE,expected_engine_shas=pins,
  max_partition_bytes=50000L),"partition_output_limit")
# Direct internal byte-boundary adversarial controls; no changes to resource bytes.
lf <- getFromNamespace(".stack_partition_lf","fhirstack")
x <- charToRaw('{"resourceType":"Observation","id":"demo-o","status":"final","code":{"text":"toy\\r"},"valueQuantity":{"value":12.00}}\n')
# Above R single-quoted literal \n is a line feed, while JSON \\r remains escaped.
stopifnot(tail(x,1L)==as.raw(10L),!any(x==as.raw(13L)))
crlf<-c(x[-length(x)],as.raw(c(13L,10L)))
a<-lf(x,"Observation/demo-o",1L);b<-lf(crlf,"Observation/demo-o",1L)
stopifnot(identical(a$wire,x),identical(b$wire,x),a$crlf_delimiters==0L,b$crlf_delimiters==1L,
          !identical(a$raw_wire_sha256,b$raw_wire_sha256),
          grepl('"value":12[.]00',rawToChar(b$wire)),grepl(paste0('toy',intToUtf8(92),'r'),rawToChar(b$wire),fixed=TRUE))
err(lf(c(x[1L],as.raw(13L),x[-1L]),"Observation/demo-o",1L),"stray_raw_cr")
err(lf(x[-length(x)],"Observation/demo-o",1L),"malformed_partition_wire")
err(lf(charToRaw('{"resourceType":"Patient","id":"a","id":"b"}\n'),"Patient/a",1L),"malformed_partition_wire")
err(lf(charToRaw('[{"resourceType":"Patient","id":"a"}]\n'),"Patient/a",1L),"malformed_partition_wire")
err(lf(charToRaw('{"resourceType":"Patient","id":}\n'),"Patient/a",1L),"malformed_partition_wire")
err(lf(charToRaw('{"resourceType":"Patient","id":"other"}\n'),"Patient/a",1L),"partition_wire_identity_mismatch")
stopifnot(serial$manifest$contract=="fhirstack-closed-partition-preview-v2",
          identical(serial$manifest$wire_contract,"ndjson-lf-record-delimiters-v1"),
          serial$manifest$bytes==2034L,
          identical(serial$manifest$wire_sha256,"sha256:a588f691950c7e0846e0629ee81b0c50b1c89ebcd29200cd6946eff420431951"),
          !any(serial$ndjson==as.raw(13L)),
          sum(serial$raw_source$crlf_delimiters)==if(Sys.info()[["sysname"]]=="Windows")18L else 0L,
          sum(serial$raw_source$bytes)==if(Sys.info()[["sysname"]]=="Windows")2052L else 2034L)
cat("CANONICAL_WIRE_HASH",serial$manifest$wire_sha256,"MANIFEST_HASH",serial$manifest$manifest_sha256,
    "CANONICAL_BYTES",serial$manifest$bytes,"RAW_SOURCE_BYTES",sum(serial$raw_source$bytes),
    "RAW_CRLF",sum(serial$raw_source$crlf_delimiters),"\n")

cat("PARTITION CANONICAL LF V2 PASS 9 families/18 resources/9 closed refs; byte controls and platform worker policy; no temp residue.\n")
