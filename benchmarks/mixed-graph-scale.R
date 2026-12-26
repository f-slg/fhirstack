# Synthetic mixed resource benchmark, exact dependency pins staged by workflow.
# Five resource families per patient; bounded closed graph chunks.
args <- commandArgs(trailingOnly=TRUE)
stopifnot(length(args)==2L, args[1L] %in% c("10000","100000","1000000"))
N <- as.integer(args[1L]); result_path <- args[2L]
stopifnot(Sys.getenv("QA_MIXED")=="true",Sys.readlink("/proc/self/ns/net")!=Sys.getenv("QA_HOST_NETNS"),
          Sys.getenv("QA_UID")!="0",identical(system2("id","-u",stdout=TRUE),Sys.getenv("QA_UID")))
pins <- c(fhirviews="8c5f4805699398f66080965fe4de7cf87510d8de",
          fhircore="af19c2e66c9910ada47d05b273dc464cea5b518f",
          fhirbuild="5d9c4b6a7c03db4170782bd53c7e37a344498c77",
          fhiretl="b07a3085ea22d09f749ba41f4b1524056eaba839",
          fhirstack="da5d9a733d95c18d5ad5c1103467e1e98f0949ce")
ver <- c(fhirviews="0.6.0.9000",fhircore="0.1.0",fhirbuild="0.3.0.9000",fhiretl="0.2.0.9001",fhirstack="0.1.0")
for(p in names(pins)) {
  d <- packageDescription(p)
  stopifnot(identical(d$RemoteSha,pins[[p]]),identical(d$RemoteUsername,"f-slg"),identical(d$RemoteRepo,p))
  cat("PIN",p,d$Version,d$RemoteSha,"\n")
}
suppressPackageStartupMessages(library(DBI))
suppressPackageStartupMessages(library(RSQLite))
clock <- function() unname(proc.time()[["elapsed"]])
hwm <- function() as.numeric(sub("^VmHWM:[[:space:]]*([0-9]+)[[:space:]]+kB.*$", "\\1",grep("^VmHWM:",readLines("/proc/self/status"),value=TRUE)))
measure <- function(start,phase) cat("STAGE",phase,"seconds",clock()-start,"process_cumulative_peak_rss_kib",hwm(),"\n")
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
view <- function(type,refpaths=character()) {
  cols <- c(list(list(name="id",path="getResourceKey()",type="id")),
            lapply(names(refpaths),function(n)list(name=n,path=unname(refpaths[n]),type="string")))
  list(resourceType="ViewDefinition",name=paste0("demo_",tolower(type)),status="active",resource=type,
       select=list(list(column=cols)))
}
views <- list(Patient=view("Patient"),
 Encounter=view("Encounter",c(patient_ref="subject.reference")),
 Observation=view("Observation",c(patient_ref="subject.reference",encounter_ref="encounter.reference")),
 Immunization=view("Immunization",c(patient_ref="patient.reference",encounter_ref="encounter.reference")),
 DiagnosticReport=view("DiagnosticReport",c(patient_ref="subject.reference",encounter_ref="encounter.reference",obs_ref="result[0].reference")))
run <- function() {
  start0 <- clock()
  path <- tempfile("mixed-fhir-")
  stopifnot(dir.create(path,mode="0700"))
  on.exit(unlink(path,recursive=TRUE),add=TRUE)
  db <- DBI::dbConnect(RSQLite::SQLite(),file.path(path,"analytics.sqlite"))
  on.exit(DBI::dbDisconnect(db),add=TRUE,after=FALSE)
  n <- N/5L; chunk <- 200L
  files <- character(ceiling(n/chunk)); count <- 0L; btime <- wtime <- 0
  for (j in seq_along(files)) {
    i <- seq.int((j-1L)*chunk+1L,min(j*chunk,n))
    dat <- make_ids(i)
    t <- clock(); graph <- build_chunk(dat); btime <- btime+clock()-t
    files[j] <- file.path(path,sprintf("mixed-%06d.ndjson",j))
    t <- clock(); fhirbuild::build_write(graph,files[j]); wtime <- wtime+clock()-t
    count <- count+length(i)*5L
  }
  rm(graph,dat); invisible(gc())
  check(count==N,"Chunk graph total mismatch")
  cat("STAGE build",btime,"write",wtime,"cumulative_peak_rss_kib",hwm(),"\n")
  bytes <- sum(file.info(files)$size)
  # Exact counts and foreign key targets recovered from 5 independent typed ETL views.
  tables <- paste0("demo_",tolower(types)); names(tables) <- types
  cps <- list(); rows <- list()
  t <- clock()
  for(type in types) {
    r <- fhiretl::etl_run(files,views[[type]],db,tables[[type]],batch_size=1000L)
    cp <- fhiretl::etl_checkpoint(db,tables[[type]])
    stopifnot(identical(r$status,"committed"),cp$rows==n)
    rows[[type]] <- DBI::dbReadTable(db,tables[[type]])
    stopifnot(nrow(rows[[type]])==n,!anyDuplicated(rows[[type]]$id))
    cps[[type]] <- cp
    cat("ETL_COUNT",type,"rows",cp$rows,"resource_counter",cp$resources,"\n")
  }
  loadtime <- clock()-t; measure(t,"all_five_etl_views")
  t <- clock()
  dat <- make_ids(seq_len(n))
  want <- c(Patient="p",Encounter="e",Observation="o",Immunization="im",DiagnosticReport="d")
  for(type in types) {
    tab <- rows[[type]]
    ix <- match(dat[[want[[type]]]],tab$id)
    stopifnot(!anyNA(ix),length(unique(ix))==n)
    if(type!="Patient") stopifnot(identical(tab$patient_ref[ix],paste0("Patient/",dat$p)))
    if(type%in%c("Observation","Immunization","DiagnosticReport")) stopifnot(identical(tab$encounter_ref[ix],paste0("Encounter/",dat$e)))
    if(type=="DiagnosticReport") stopifnot(identical(tab$obs_ref[ix],paste0("Observation/",dat$o)))
  }
  # Independent zero-orphan SQL verification: use exact literal keys in TEMP
  # primary-key tables so equality seeks preserve the previous concatenation
  # semantics without evaluating the right-hand expression for each row pair.
  targets <- list(c("encounter","patient_ref","patient","Patient/"),c("observation","patient_ref","patient","Patient/"),
    c("observation","encounter_ref","encounter","Encounter/"),c("immunization","patient_ref","patient","Patient/"),
    c("immunization","encounter_ref","encounter","Encounter/"),c("diagnosticreport","patient_ref","patient","Patient/"),
    c("diagnosticreport","encounter_ref","encounter","Encounter/"),c("diagnosticreport","obs_ref","observation","Observation/"))
  compare <- identical(Sys.getenv("QA_COMPARE_INTEGRITY"),"true")
  stopifnot(if(N==10000L) compare else identical(Sys.getenv("QA_COMPARE_INTEGRITY"),"false"))
  old_sql <- function(a) sprintf("SELECT COUNT(*) AS orphan FROM demo_%s a LEFT JOIN demo_%s b ON a.%s='%s'||b.id WHERE b.id IS NULL",a[1],a[3],a[2],a[4])
  new_sql <- function(a) sprintf("SELECT COUNT(*) AS orphan FROM demo_%s a LEFT JOIN demo_ref_%s b ON a.%s=b.full_key WHERE b.full_key IS NULL",a[1],a[3],a[2])
  old_time <- NA_real_
  if(compare) {
    t_old <- clock()
    for(a in targets) {
      sql <- old_sql(a)
      plan <- DBI::dbGetQuery(db,paste("EXPLAIN QUERY PLAN",sql))$detail
      cat("OLD_PLAN",a[1],a[2],paste(plan,collapse=" | "),"\n")
      stopifnot(any(grepl("SCAN b",plan,fixed=TRUE)),DBI::dbGetQuery(db,sql)$orphan==0L)
    }
    old_time <- clock()-t_old
  }
  t_new <- clock()
  key_defs <- unique(lapply(targets,function(a)a[c(3,4)]))
  for(a in key_defs) {
    DBI::dbExecute(db,sprintf("CREATE TEMP TABLE demo_ref_%s(full_key TEXT PRIMARY KEY) WITHOUT ROWID",a[1]))
    DBI::dbExecute(db,sprintf("INSERT INTO demo_ref_%s(full_key) SELECT '%s'||id FROM demo_%s",a[1],a[2],a[1]))
    stopifnot(DBI::dbGetQuery(db,sprintf("SELECT COUNT(*) AS n FROM demo_ref_%s",a[1]))$n==n)
  }
  for(a in targets) {
    sql <- new_sql(a)
    plan <- DBI::dbGetQuery(db,paste("EXPLAIN QUERY PLAN",sql))$detail
    cat("NEW_PLAN",a[1],a[2],paste(plan,collapse=" | "),"\n")
    stopifnot(any(grepl("SEARCH b USING PRIMARY KEY",plan,fixed=TRUE)),DBI::dbGetQuery(db,sql)$orphan==0L)
  }
  new_time <- clock()-t_new
  if(compare) {
    # Same read-only positive and deliberate negative on an isolated probe table.
    # Probe each unique target resource type, without changing the ETL output.
    DBI::dbExecute(db,"CREATE TEMP TABLE demo_orphan_probe(ref TEXT)")
    for(a in key_defs) {
      DBI::dbExecute(db,"DELETE FROM demo_orphan_probe")
      DBI::dbExecute(db,sprintf("INSERT INTO demo_orphan_probe(ref) SELECT '%s'||id FROM demo_%s LIMIT 1",a[2],a[1]))
      DBI::dbExecute(db,"INSERT INTO demo_orphan_probe(ref) VALUES(?)",params=list(paste0(a[2],"synthetic-no-match-qa")))
      old_neg <- sprintf("SELECT COUNT(*) AS n FROM demo_orphan_probe a LEFT JOIN demo_%s b ON a.ref='%s'||b.id WHERE b.id IS NULL",a[1],a[2])
      new_neg <- sprintf("SELECT COUNT(*) AS n FROM demo_orphan_probe a LEFT JOIN demo_ref_%s b ON a.ref=b.full_key WHERE b.full_key IS NULL",a[1])
      stopifnot(DBI::dbGetQuery(db,old_neg)$n==1L,DBI::dbGetQuery(db,new_neg)$n==1L)
      cat("ORPHAN_NEGATIVE",a[1],"old=1 new=1\n")
    }
    DBI::dbExecute(db,"DROP TABLE demo_orphan_probe")
  }
  cat("JOIN_TIMING old_seconds",old_time,"indexed_key_build_plus_join_seconds",new_time,"\n")
  integrity <- clock()-t; measure(t,"integrity")
  t <- clock()
  for(type in types) {
    again <- fhiretl::etl_run(files,views[[type]],db,tables[[type]],batch_size=1000L)
    stopifnot(identical(again$status,"unchanged"),identical(fhiretl::etl_checkpoint(db,tables[[type]]),cps[[type]]),
              identical(DBI::dbReadTable(db,tables[[type]]),rows[[type]]))
  }
  replaytime <- clock()-t; measure(t,"replay")
  # Explicit corrupted snapshot after initial good batch: prior table/checkpoint must remain.
  bad <- file.path(path,"bad.ndjson")
  writeLines(c(readLines(files[1]),'{"resourceType":"Patient","id":"synthetic-a","id":"synthetic-b"}'),bad,useBytes=TRUE)
  for(type in types) {
    err <- tryCatch(fhiretl::etl_run(bad,views[[type]],db,tables[[type]],batch_size=1000L,replace=TRUE),error=identity)
    stopifnot(inherits(err,"fhiretl_error"),identical(fhiretl::etl_checkpoint(db,tables[[type]]),cps[[type]]),
              identical(DBI::dbReadTable(db,tables[[type]]),rows[[type]]))
  }
  dat <- make_ids(1L)
  s <- fhirbuild::build_source(dat,maps$encounter)
  err <- tryCatch(fhirbuild::build_graph(list(encounter=s)),error=identity)
  stopifnot(inherits(err,"fhirbuild_reference_error"))
  stopifnot(sum(vapply(rows,nrow,integer(1L)))==N)
  result <- list(status="PASS",resources=N,families=n,closed_refs=n*8L,chunk_resources=chunk*5L,
                 graph_total=count,ndjson_bytes=bytes,projected_rows=sum(vapply(rows,nrow,integer(1L))),
                 checkpoint_rows=sum(vapply(cps,function(cp)as.numeric(cp$rows),numeric(1L))),
                 build_seconds=btime,write_seconds=wtime,etl_seconds=loadtime,integrity_seconds=integrity,old_sql_join_seconds=old_time,indexed_sql_join_seconds=new_time,
                 replay_seconds=replaytime,total_seconds=clock()-start0,process_peak_rss_kib=hwm(),
                 replay_unchanged=TRUE,rollback_preserved=TRUE,dangling_rejected=TRUE)
  jsonlite::write_json(result,result_path,auto_unbox=TRUE,digits=NA)
  cat("MIXED_RESULT ",jsonlite::toJSON(result,auto_unbox=TRUE,digits=NA),"\n",sep="")
}
run()
