# Bounded QA-only experiment. Exact generator and build_chunk copied unchanged
# from fhirstack 510f300749230756078c5793be89b7d52779396e mixed benchmark.
stopifnot(Sys.getenv("QA_MIXED")=="true",Sys.readlink("/proc/self/ns/net")!=Sys.getenv("QA_HOST_NETNS"),
  Sys.getenv("QA_UID")!="0",identical(system2("id","-u",stdout=TRUE),Sys.getenv("QA_UID")))
pins <- c(fhirviews="8c5f4805699398f66080965fe4de7cf87510d8de",
          fhircore="af19c2e66c9910ada47d05b273dc464cea5b518f",
          fhirbuild="11549bb78e30a63043346b0c3baf1e825527ef5d")
for(p in names(pins)) {
  d <- packageDescription(p)
  stopifnot(identical(d$RemoteSha,pins[[p]]),identical(d$RemoteUsername,"f-slg"),identical(d$RemoteRepo,p))
  cat("PIN",p,d$Version,d$RemoteSha,"\n")
}
clock <- function() unname(proc.time()[["elapsed"]])
cpu <- function() sum(proc.time()[c("user.self","sys.self")])
hwm <- function() as.numeric(sub("^VmHWM:[[:space:]]*([0-9]+)[[:space:]]+kB.*$", "\\1",grep("^VmHWM:",readLines("/proc/self/status"),value=TRUE)))
check <- function(v,msg) if (!isTRUE(v)) stop(msg,call.=FALSE)
types <- c("Patient","Encounter","Observation","Immunization","DiagnosticReport")
refs <- c("Encounter/subject.reference","Observation/subject.reference","Observation/encounter.reference",
          "Immunization/patient.reference","Immunization/encounter.reference","DiagnosticReport/subject.reference",
          "DiagnosticReport/encounter.reference","DiagnosticReport/result[0].reference")
make_ids <- function(i) {
  x <- sprintf("%09d",i)
  data.frame(p=paste0("synthetic-p-",x),e=paste0("synthetic-e-",x),o=paste0("synthetic-o-",x),
    im=paste0("synthetic-i-",x),d=paste0("synthetic-d-",x),stringsAsFactors=FALSE)
}
# Exact supported row mapping paths, no real clinical terminology or inferential semantics.
M <- function(type,fields,constants=list(),references=character()) fhirbuild::build_mapping(type,fields,constants,references)
maps <- list(
 patient=M("Patient",c(id="p"),list(active=TRUE)),
 encounter=M("Encounter",c(id="e","subject.reference"="p"),
   list(status="finished","class.system"="http://terminology.hl7.org/CodeSystem/v3-ActCode","class.code"="AMB"),
   c("subject.reference"="Patient")),
 obs=M("Observation",c(id="o","subject.reference"="p","encounter.reference"="e"),
   list(status="final","code.text"="Synthetic result","valueInteger"=7L),
   c("subject.reference"="Patient","encounter.reference"="Encounter")),
 imm=M("Immunization",c(id="im","patient.reference"="p","encounter.reference"="e"),
   list(status="completed","vaccineCode.text"="Synthetic vaccine","occurrenceDateTime"="2026-01-01"),
   c("patient.reference"="Patient","encounter.reference"="Encounter")),
 dr=M("DiagnosticReport",c(id="d","subject.reference"="p","encounter.reference"="e","result[0].reference"="o"),
   list(status="final","code.text"="Synthetic report"),
   c("subject.reference"="Patient","encounter.reference"="Encounter","result[0].reference"="Observation")))
build_chunk <- function(dat) {
  source <- lapply(maps,function(m) fhirbuild::build_source(dat,m))
  graph <- fhirbuild::build_graph(source)
  g <- fhirbuild::build_manifest(graph)
  expected_keys <- c(paste0("Patient/",dat$p),paste0("Encounter/",dat$e),paste0("Observation/",dat$o),
                     paste0("Immunization/",dat$im),paste0("DiagnosticReport/",dat$d))
  expected_links <- c(paste0("Encounter/",dat$e,"|Patient/",dat$p),
    paste0("Observation/",dat$o,"|Patient/",dat$p),paste0("Observation/",dat$o,"|Encounter/",dat$e),
    paste0("Immunization/",dat$im,"|Patient/",dat$p),paste0("Immunization/",dat$im,"|Encounter/",dat$e),
    paste0("DiagnosticReport/",dat$d,"|Patient/",dat$p),paste0("DiagnosticReport/",dat$d,"|Encounter/",dat$e),
    paste0("DiagnosticReport/",dat$d,"|Observation/",dat$o))
  check(nrow(g$resources)==nrow(dat)*5L && !anyDuplicated(g$resources$key) &&
          setequal(g$resources$key,expected_keys),"Graph keys disagree")
  check(nrow(g$references)==nrow(dat)*8L && all(g$references$resolution=="local") &&
          identical(g$references$target,g$references$resolved_key) &&
          setequal(paste(g$references$source,g$references$target,sep="|"),expected_links),"Graph reference targets disagree")
  graph
}

# A plan is only closed for this explicit five-resource family generator:
# each map uses the same row's IDs. Never derive an arbitrary family from data.
make_plan <- function(n) {
  dat <- make_ids(seq_len(n))
  split(dat,ceiling(seq_len(n)/200L))
}
guard <- function(plan) {
  check(length(plan)>0L && all(vapply(plan,function(x)nrow(x)>0L,logical(1))),"empty partition")
  check(identical(names(plan[[1L]]),c("p","e","o","im","d")),"unexpected family schema")
  full <- do.call(rbind,plan)
  check(!anyNA(full) && all(vapply(full,function(x)!anyDuplicated(x),logical(1))),"global resource collision")
  invisible(TRUE)
}
decimal_control <- function(dat) {
  d <- dat[1L,,drop=FALSE]
  d$amount <- "72.00"
  m <- M("Observation",c(id="o","subject.reference"="p","valueQuantity.value"="amount"),
    list(status="final","code.text"="Synthetic decimal","valueQuantity.unit"="kg"),c("subject.reference"="Patient"))
  g <- fhirbuild::build_graph(list(patient=fhirbuild::build_source(d,maps$patient),obs=fhirbuild::build_source(d,m)))
  str <- fhirbuild::build_bundle_json(g,base_url="https://example.invalid/fhir")
  check(grepl('"value":72.00',str,fixed=TRUE),"decimal lexical lost")
  digest::digest(str,serialize=FALSE,algo="sha256")
}
one <- function(j,plan,path) {
  c0 <- cpu(); t <- clock()
  dat <- plan[[j]]
  g <- build_chunk(dat)
  m <- fhirbuild::build_manifest(g)
  f <- file.path(path,sprintf("%06d.ndjson",j)); fhirbuild::build_write(g,f)
  check(length(readLines(f,warn=FALSE))==nrow(m$resources),"wire row count")
  out <- list(j=j,keys=m$resources$key,edges=paste(m$references$source,m$references$target,sep="|"),
    bytes=file.info(f)$size,wire_sha=digest::digest(f,file=TRUE,serialize=FALSE,algo="sha256"),
    manifest_sha=digest::digest(m,algo="sha256"),decimal_sha=decimal_control(dat))
  out$timing <- c(cpu=cpu()-c0,elapsed=clock()-t,hwm=hwm(),pid=Sys.getpid())
  out
}
run_mode <- function(plan,path,workers) {
  check(dir.create(path,mode="0700"),"output path")
  t <- clock(); c0 <- cpu()
  r <- if(workers==1L) lapply(seq_along(plan),one,plan=plan,path=path)
    else parallel::mclapply(seq_along(plan),one,plan=plan,path=path,mc.cores=2L,mc.preschedule=TRUE,mc.set.seed=FALSE)
  check(all(vapply(r,is.list,logical(1))),"worker failed")
  check(identical(vapply(r,function(x)x$j,integer(1)),seq_along(plan)),"partition order")
  keys <- unlist(lapply(r,`[[`,"keys"),use.names=FALSE)
  edges <- unlist(lapply(r,`[[`,"edges"),use.names=FALSE)
  n <- sum(vapply(plan,nrow,integer(1)))
  check(length(keys)==5L*n && !anyDuplicated(keys),"global keys collision/count")
  check(length(edges)==8L*n && !anyDuplicated(edges),"global edges collision/count")
  timing <- do.call(rbind,lapply(r,`[[`,"timing"))
  out <- list(data=lapply(r,function(x)x[names(x)!="timing"]),
    elapsed=clock()-t,parent_cpu_s=cpu()-c0,task_cpu_s=sum(timing[,"cpu"]),
    per_pid_peak_rss=as.list(tapply(timing[,"hwm"],timing[,"pid"],max)),
    parent_cumulative_peak_rss=hwm(),keys=keys,edges=edges)
  check(length(unique(timing[,"pid"]))==workers,"worker count not exact")
  out
}
run <- function(){
  path <- tempfile("mixed-parallel-"); stopifnot(dir.create(path,mode="0700"))
  on.exit(unlink(path,recursive=TRUE),add=TRUE)
  stopifnot(parallel::detectCores()>=2L)
  cat("ENV",R.version.string,"cores-visible",parallel::detectCores(),"\n")
  warm <- make_plan(200L); guard(warm); invisible(run_mode(warm,file.path(path,"warm"),1L))
  # Same n/partition size/input order in both modes (five resources/family).
  for(n in c(2000L,4000L)) {
    plan <- make_plan(n); guard(plan)
    # Alternate order to reduce simple warm-cache ordering bias.
    if(n==2000L) {
      ser <- run_mode(plan,file.path(path,paste0(n,"-serial")),1L)
      par <- run_mode(plan,file.path(path,paste0(n,"-parallel")),2L)
    } else {
      par <- run_mode(plan,file.path(path,paste0(n,"-parallel")),2L)
      ser <- run_mode(plan,file.path(path,paste0(n,"-serial")),1L)
    }
    check(identical(ser$data,par$data) && identical(ser$keys,par$keys) && identical(ser$edges,par$edges),"exact partition output differs")
    summary <- list(resources=n*5L,partitions=length(plan),references=n*8L,
      wire_sha256=digest::digest(vapply(ser$data,`[[`,"","wire_sha"),algo="sha256"),
      manifest_sha256=digest::digest(vapply(ser$data,`[[`,"","manifest_sha"),algo="sha256"),
      decimal_control_sha256=digest::digest(vapply(ser$data,`[[`,"","decimal_sha"),algo="sha256"),
      wire_bytes=sum(vapply(ser$data,`[[`,numeric(1),"bytes")),
      serial=ser[c("elapsed","parent_cpu_s","task_cpu_s","per_pid_peak_rss","parent_cumulative_peak_rss")],
      parallel=par[c("elapsed","parent_cpu_s","task_cpu_s","per_pid_peak_rss","parent_cumulative_peak_rss")],
      speedup=ser$elapsed/par$elapsed)
    cat("PARALLEL_RESULT ",jsonlite::toJSON(summary,auto_unbox=TRUE,digits=NA),"\n",sep="")
    rm(ser,par); invisible(gc())
  }
  plan <- make_plan(400L)
  duplicate <- plan; duplicate[[2L]]$p[1L] <- duplicate[[1L]]$p[1L]
  check(inherits(tryCatch(guard(duplicate),error=identity),"error"),"global collision accepted")
  # Explicitly introduce an Observation reference to Patient in OTHER partition.
  d <- plan[[1L]]; x <- d; x$p[1L] <- plan[[2L]]$p[1L]
  sources <- lapply(maps,function(m)fhirbuild::build_source(d,m))
  sources$obs <- fhirbuild::build_source(x,maps$obs)
  check(inherits(tryCatch(fhirbuild::build_graph(sources),error=identity),"fhirbuild_reference_error"),"cross-partition target accepted")
  # Cross-partition references are refused even if target exists globally.
  cat("NEGATIVE_CONTROLS global_collision_refused=TRUE cross_partition_reference_refused=TRUE\n")
}
run()
