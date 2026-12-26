# Explicit opt-in development partition contract. This is synthetic-only,
# not a scheduler, source matcher, privacy boundary, or runtime model validator.
.stack_partition_pins <- function(lane="phase2") {
  if(identical(lane,"public-r4-persistent")) return(c(
    fhirviews="8c5f4805699398f66080965fe4de7cf87510d8de",
    fhircore="429a67d2ad7d8d9bf42ba85bcd0937fdb763a607",
    fhirbuild="7e722bccce608be7ac301051a728b58601576bc0",
    fhiretl="1fc072e74ddd7363a2f4541864dc68d8540ebb32"))
  if(!identical(lane,"phase2")) .stack_partition_stop("unknown_engine_lane")
  c(
  fhirviews="8c5f4805699398f66080965fe4de7cf87510d8de",
  fhircore="445b4055b0412a659acb28b5ea611d4a5f8111d2",
  fhirbuild="061667b193224362cc84d54461fe465e9e81d385",
  fhiretl="578397be5cc9244f49a06e347573ab5b06a74740")
}
.stack_partition_versions <- function() c(fhirviews="0.6.0.9000",
  fhircore="0.1.0.9000",fhirbuild="0.3.0.9000",fhiretl="0.2.0.9001")

.stack_partition_stop <- function(code, partition=NA_integer_) {
  # Do not echo source values, raw resources, identifiers or paths in errors.
  stop(structure(list(message=paste0("Partition preview refused: ",code),
    call=NULL,code=code,partition=as.integer(partition)),
    class=c("fhirstack_partition_error","error","condition")))
}
.stack_partition_scalar <- function(x) is.character(x)&&length(x)==1L&&
  !is.na(x)&&is.null(attributes(x))&&isTRUE(validUTF8(x))
.stack_partition_names <- function(x) {
  is.list(x)&&!is.object(x)&&length(x)>0L&&!is.null(names(x))&&
    !anyNA(names(x))&&!anyDuplicated(names(x))&&
    all(grepl("^[A-Za-z][A-Za-z0-9.-]{0,63}$",names(x)))
}
.stack_partition_limit <- function(x, cap) is.numeric(x)&&length(x)==1L&&
  is.null(attributes(x))&&!is.na(x)&&is.finite(x)&&x==floor(x)&&x>=1&&x<=cap

# Normalize only a literal delimiter CR immediately followed by LF. Inspect
# the exact output with strict reader; never reserialize resource JSON.
.stack_partition_lf <- function(raw, keys, partition) {
  if(!is.raw(raw)||!length(raw)||raw[[length(raw)]]!=as.raw(10L))
    .stack_partition_stop("malformed_partition_wire",partition)
  cr<-which(raw==as.raw(13L));lf<-which(raw==as.raw(10L))
  if(length(cr)&&(!all(cr<length(raw))||!all((cr+1L)%in%lf)))
    .stack_partition_stop("stray_raw_cr",partition)
  wire<-if(length(cr))raw[-cr] else raw
  ends<-which(wire==as.raw(10L))
  starts<-c(1L,utils::head(ends,-1L)+1L)
  # Each physical record is a single direct compact resource object, not
  # a JSON array, multiline object, empty line or flattened Bundle.
  if(length(ends)!=length(keys)||any(ends-starts<2L)||
     !all(wire[starts]==as.raw(123L))||!all(wire[ends-1L]==as.raw(125L)))
    .stack_partition_stop("malformed_partition_wire",partition)
  parsed<-tryCatch(fhirviews::fhir_resources_strict(wire,source="text",
     max_bytes=4194304L),error=function(e) NULL)
  if(is.null(parsed)||length(parsed)!=length(keys))
    .stack_partition_stop("malformed_partition_wire",partition)
  observed<-vapply(seq_along(parsed),function(i) {
    r<-parsed[[i]]
    if(!.stack_partition_scalar(r[["resourceType"]])||
       !.stack_partition_scalar(r[["id"]]))return("")
    paste(r[["resourceType"]],r[["id"]],sep="/")
  },character(1L))
  if(!identical(observed,keys))
    .stack_partition_stop("partition_wire_identity_mismatch",partition)
  list(wire=wire,raw_bytes=length(raw),crlf_delimiters=length(cr),
       raw_wire_sha256=fhircore::core_wire_fingerprint(raw))
}

#' Plan or explicitly preview bounded independent closed R4 graph partitions.
#' @export
stack_partition_preview <- function(partitions, source_scope, run=FALSE,
    workers=1L, expected_engine_shas=NULL, max_partition_rows=1000L,
    max_total_rows=4000L, max_partition_bytes=4194304L,
    max_total_bytes=16777216L, engine_lane="phase2") {
  if(!identical(run,TRUE)&&!identical(run,FALSE)) .stack_partition_stop("invalid_mode")
  if(!.stack_partition_scalar(source_scope)||
     !grepl("^demo-[A-Za-z0-9.-]{1,59}$",source_scope))
    .stack_partition_stop("explicit_synthetic_scope_required")
  if(!.stack_partition_limit(workers,2L)) .stack_partition_stop("invalid_workers")
  if(!.stack_partition_limit(max_partition_rows,1000L)||
     !.stack_partition_limit(max_total_rows,4000L)||
     !.stack_partition_limit(max_partition_bytes,4194304L)||
     !.stack_partition_limit(max_total_bytes,16777216L))
    .stack_partition_stop("invalid_limit")
  if(!.stack_partition_names(partitions)||length(partitions)>8L)
    .stack_partition_stop("ordered_named_partitions_required")
  if(workers==2L && (length(partitions)<2L ||
     .Platform$OS.type!="unix" || Sys.info()[["sysname"]]!="Linux" || interactive()))
    .stack_partition_stop("two_workers_requires_noninteractive_linux_and_two_partitions")
  rows<-sizes<-numeric(length(partitions))
  for(i in seq_along(partitions)) {
    part<-partitions[[i]]
    if(!.stack_partition_names(part)||length(part)>32L)
      .stack_partition_stop("named_graph_sources_required",i)
    for(s in part) {
      # Only consume ordinary base R data frames and existing exact
      # fhirbuild_source objects. This is not a sandbox for hostile R objects.
      if(!identical(class(s),"fhirbuild_source")||
         !identical(names(s),c("data","mapping"))||
         !identical(class(s$data),"data.frame")||
         !identical(class(s$mapping),"fhirbuild_mapping")||
         !all(vapply(s$data,function(x)is.atomic(x)&&!is.object(x)&&is.null(dim(x)),logical(1))))
        .stack_partition_stop("plain_mapped_source_required",i)
      rows[i]<-rows[i]+nrow(s$data)
    }
    sizes[i]<-as.numeric(utils::object.size(part))
    if(rows[i]<1||rows[i]>max_partition_rows||sizes[i]>max_partition_bytes)
      .stack_partition_stop("partition_input_limit",i)
  }
  if(sum(rows)>max_total_rows||sum(sizes)>max_total_bytes)
    .stack_partition_stop("total_input_limit")
  pins<-.stack_partition_pins(engine_lane)
  plan<-list(contract="fhirstack-closed-partition-preview-v2",
    status="plan",source_scope=source_scope,partition_order=names(partitions),
    input_rows=as.integer(rows),estimated_input_bytes=sizes,
    workers=as.integer(workers),engine_shas=pins,engine_lane=engine_lane,
    bounds=list(max_partition_rows=as.integer(max_partition_rows),
      max_total_rows=as.integer(max_total_rows),
      max_partition_bytes=as.integer(max_partition_bytes),
      max_total_bytes=as.integer(max_total_bytes)),
    global_identity_rule="exact Type/id unique across all partitions",
    output="canonical LF-delimited NDJSON preview only",remote_writes=FALSE,clinical_validation=FALSE)
  # The default is plan-only: no namespace load, file or worker creation.
  if(!run) return(plan)
  if(!is.character(expected_engine_shas)||anyNA(expected_engine_shas)||
     is.null(names(expected_engine_shas))||anyDuplicated(names(expected_engine_shas))||
     !setequal(names(expected_engine_shas),names(pins))||
     !identical(expected_engine_shas[names(pins)],pins))
    .stack_partition_stop("exact_reviewed_engine_pins_required")
  # Use already reviewed development-package metadata, not a runtime install.
  # ETL pin records whole candidate compatibility only; ETL is not executed.
  vers<-.stack_partition_versions()
  for(p in names(pins)) {
    meta<-tryCatch(utils::packageDescription(p),error=function(e) NULL,
                   warning=function(w) NULL)
    if(!is.list(meta)||!identical(meta$Package,p)||
       !identical(meta$Version,vers[[p]])||
       !identical(meta$RemoteSha,pins[[p]])||
       !identical(meta$RemoteUsername,"f-slg")||
       !identical(meta$RemoteRepo,p))
      .stack_partition_stop("installed_engine_pin_mismatch")
  }
  for(p in c("fhirbuild","fhircore","fhirviews")) {
    if(!requireNamespace(p,quietly=TRUE)) .stack_partition_stop("engine_unavailable")
    ns<-asNamespace(p)
    if(!identical(as.character(getNamespaceVersion(ns)),vers[[p]])||
       !identical(normalizePath(getNamespaceInfo(ns,"path"),mustWork=TRUE),
                  normalizePath(find.package(p),mustWork=TRUE)))
      .stack_partition_stop("loaded_engine_pin_mismatch")
  }
  if(!all(c("build_graph","build_manifest","build_write")%in%getNamespaceExports("fhirbuild"))||
     !"core_wire_fingerprint"%in%getNamespaceExports("fhircore")||
     !"fhir_resources_strict"%in%getNamespaceExports("fhirviews"))
    .stack_partition_stop("engine_api_mismatch")
  # Pure preview: private staging directory is owned by the parent. Children
  # write only internal fixed-index files; no caller path or publication.
  stage<-tempfile("fhirstack-partition-")
  if(!dir.create(stage,mode="0700")) .stack_partition_stop("staging_unavailable")
  on.exit(unlink(stage,recursive=TRUE,force=TRUE),add=TRUE)
  one<-function(i) tryCatch({
    g<-fhirbuild::build_graph(partitions[[i]],reference_policy="closed")
    m<-fhirbuild::build_manifest(g)
    keys<-m$resources$key
    # Limit this first API to ordinary exact literal local target edges. A
    # contained/history/external reference is a distinct future contract.
    if(length(keys)!=rows[i]||anyNA(keys)||anyDuplicated(keys)||
       any(!grepl("^[A-Za-z][A-Za-z0-9]*/[A-Za-z0-9.-]{1,64}$",keys)))
      .stack_partition_stop("partition_identity_mismatch",i)
    refs<-m$references
    if(nrow(refs)&&(!all(refs$resolution=="local")||
      !all(refs$source%in%keys)||!all(refs$target%in%keys)||
      !identical(refs$target,refs$resolved_key)))
      .stack_partition_stop("nonlocal_reference_not_supported",i)
    file<-file.path(stage,sprintf("partition-%03d.ndjson",i))
    fhirbuild::build_write(g,file)
    n<-file.info(file)$size
    if(length(n)!=1L||is.na(n)||n<1||n>max_partition_bytes)
      .stack_partition_stop("partition_output_limit",i)
    raw<-readBin(file,"raw",n=as.integer(n))
    if(length(raw)!=n) .stack_partition_stop("partition_wire_count_mismatch",i)
    checked<-.stack_partition_lf(raw,keys,i)
    list(ok=TRUE,index=i,pid=Sys.getpid(),keys=keys,reference_count=nrow(refs),
      wire=checked$wire,wire_sha256=fhircore::core_wire_fingerprint(checked$wire),
      raw_bytes=checked$raw_bytes,crlf_delimiters=checked$crlf_delimiters,
      raw_wire_sha256=checked$raw_wire_sha256)
  },error=function(e) {
    # Existing graph errors may contain identifiers; use a fixed coarse
    # reason and ordinal only rather than preserving the nested condition.
    code<-if(inherits(e,"fhirstack_partition_error")) e$code else
      if(inherits(e,"fhirbuild_reference_error")) "closed_graph_refused" else
      if(inherits(e,"fhirbuild_identity_error")) "graph_identity_refused" else
      "partition_construction_failed"
    list(ok=FALSE,index=i,code=code)
  })
  results<-if(workers==1L) lapply(seq_along(partitions),one) else
    parallel::mclapply(seq_along(partitions),one,mc.cores=2L,
      mc.preschedule=TRUE,mc.set.seed=FALSE,mc.cleanup=TRUE)
  # Only aggregate after every worker succeeded and all bounds reconcile.
  if(length(results)!=length(partitions)) .stack_partition_stop("worker_result_mismatch")
  for(i in seq_along(results)) {
    r<-results[[i]]
    if(!is.list(r)||!identical(r$ok,TRUE)||!identical(r$index,i)) {
      code<-if(is.list(r)&&.stack_partition_scalar(r$code)) r$code else "worker_failed"
      .stack_partition_stop(code,i)
    }
  }
  pids<-vapply(results,function(x)as.integer(x$pid),integer(1L))
  if(anyNA(pids)||length(unique(pids))!=as.integer(workers)||
     (workers==2L&&any(pids==Sys.getpid()))) .stack_partition_stop("worker_count_mismatch")
  sizes<-vapply(results,function(x)length(x$wire),integer(1L))
  raw_sizes<-vapply(results,function(x)x$raw_bytes,integer(1L))
  if(sum(sizes)>max_total_bytes||sum(raw_sizes)>max_total_bytes)
    .stack_partition_stop("total_output_limit")
  keys<-unlist(lapply(results,function(x)x$keys),use.names=FALSE)
  if(length(keys)!=sum(rows)||anyDuplicated(keys))
    .stack_partition_stop("global_identity_collision")
  refs<-vapply(results,function(x)x$reference_count,integer(1L))
  hashes<-vapply(results,function(x)x$wire_sha256,character(1))
  registry<-data.frame(partition=rep(names(partitions),times=as.integer(rows)),
    key=keys,stringsAsFactors=FALSE)
  wire<-do.call(c,lapply(results,function(x)x$wire))
  wire_sha<-fhircore::core_wire_fingerprint(wire)
  summary<-data.frame(partition=names(partitions),resources=as.integer(rows),
    local_references=refs,bytes=sizes,wire_sha256=hashes,stringsAsFactors=FALSE)
  # Canonical line contract uses validated ASCII labels, hashes and integers.
  # Worker count, PID and execution timing excluded from manifest fingerprint.
  manifest_lines<-c("fhirstack-closed-partition-preview-v2","wire=ndjson-lf-record-delimiters-v1",source_scope,
    paste(names(pins),pins,sep="="),paste(summary$partition,summary$resources,
       summary$local_references,summary$bytes,summary$wire_sha256,sep="|"),
    paste(registry$partition,registry$key,sep="|"),wire_sha)
  manifest<-list(contract="fhirstack-closed-partition-preview-v2",
    wire_contract="ndjson-lf-record-delimiters-v1",source_scope=source_scope,engine_shas=pins,partitions=summary,
    resources=length(keys),local_references=sum(refs),
    bytes=length(wire),wire_sha256=wire_sha,
    manifest_sha256=fhircore::core_wire_fingerprint(paste(manifest_lines,collapse="\n")),
    remote_writes=FALSE,clinical_validation=FALSE)
  raw_source<-data.frame(partition=names(partitions),bytes=raw_sizes,
    crlf_delimiters=vapply(results,function(x)x$crlf_delimiters,integer(1L)),
    raw_wire_sha256=vapply(results,function(x)x$raw_wire_sha256,character(1)),
    stringsAsFactors=FALSE)
  list(status="preview_complete",workers=as.integer(workers),manifest=manifest,
       identities=registry,ndjson=wire,raw_source=raw_source)
}
