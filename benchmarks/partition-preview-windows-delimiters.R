# QA-only exact development package integration and offline worker test.
library(fhirstack)
stopifnot(Sys.getenv("PARTITION_PORTABLE_QA")=="true",
          Sys.info()[["sysname"]] %in% c("Windows","Darwin"))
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
lines<-c(m$contract,m$source_scope,paste(names(pins),pins,sep="="),
         paste(a$partition,a$resources,a$local_references,a$bytes,a$wire_sha256,sep="|"),
         paste(reg$partition,reg$key,sep="|"),m$wire_sha256)
stopifnot(identical(m$manifest_sha256,fhircore::core_wire_fingerprint(paste(lines,collapse="\n"))))

wire <- serial$ndjson
cr <- which(wire==as.raw(13L)); lf <- which(wire==as.raw(10L))
crlf <- cr[cr<length(wire)&(cr+1L)%in%lf]
stopifnot(Sys.info()[["sysname"]]=="Windows",length(cr)==18L,length(lf)==18L,identical(cr,crlf),
          length(wire)==2052L)
lfwire <- wire[-crlf]
stopifnot(length(lfwire)==2034L,
          identical(fhircore::core_wire_fingerprint(lfwire),"sha256:a588f691950c7e0846e0629ee81b0c50b1c89ebcd29200cd6946eff420431951"))
cat("DIAG_WINDOWS_TERMINATORS CR=",length(cr)," LF=",length(lf)," CRLF=",length(crlf)," STRAY_CR=",length(setdiff(cr,crlf)),
    " RAW_BYTES=",length(wire)," CANONICAL_BYTES=",length(lfwire)," RAW_HASH=",fhircore::core_wire_fingerprint(wire),
    " LF_HASH=",fhircore::core_wire_fingerprint(lfwire),"\n",sep="")
# Verify actual raw bytes from build_write() directly independent of stack output.
direct<-fhirbuild::build_graph(parts[[1L]])
pfile<-tempfile(fileext=".ndjson");fhirbuild::build_write(direct,pfile)
rawpart<-readBin(pfile,"raw",n=as.integer(file.info(pfile)$size));unlink(pfile)
pc<-which(rawpart==as.raw(13L));pl<-which(rawpart==as.raw(10L))
stopifnot(length(pc)==6L,length(pl)==6L,all((pc+1L)%in%pl))
cat("DIAG_DIRECT_BUILD_WRITE CRLF=",length(pc)," LF=",length(pl)," bytes=",length(rawpart),"\n",sep="")
