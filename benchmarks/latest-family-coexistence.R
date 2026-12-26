# Small, independently gated source coexistence regression, no PHI or server.
library(fhirstack)
lane <- Sys.getenv("LANE")
stopifnot(lane %in% c("ordinary","candidate"))
pins <- c(fhircore="0.1.0",fhirbuild="0.2.0",fhiretl="0.2.0")
for(p in names(pins)) {
  desc <- packageDescription(p)
  stopifnot(identical(desc$Version,pins[[p]]),is.null(desc$RemoteSha))
}
r4 <- utils::read.csv(system.file("extdata","model-observed.csv",package="fhircore",mustWork=TRUE),stringsAsFactors=FALSE)
r4 <- r4[r4$version=="4.0.1",,drop=FALSE]
types <- readLines(system.file("extdata","r4-resource-types-143.txt",package="fhiretl",mustWork=TRUE),warn=FALSE)
special <- c("Bundle","Binary","Parameters")
stopifnot(nrow(r4)==148L,length(types)==143L,!anyDuplicated(types),!anyDuplicated(r4$resource_type),
          setequal(r4$resource_type[r4$category=="row_resource"],types),
          setequal(r4$resource_type[r4$category=="special_payload"],special),
          setequal(r4$resource_type[r4$abstract],c("Resource","DomainResource")))
caps <- fhirbuild::build_capabilities()
if(lane=="ordinary") {
  stopifnot(packageVersion("fhirviews")=="0.5.1",
   nrow(caps)==7L,all(caps$level=="legacy"),all(caps$resource %in% types))
  d <- stack_release_demo(run=TRUE,directory_r4=Sys.getenv("FHIRSTACK_RELEASE_MODEL_R4"))
  stopifnot(d$status=="verified_synthetic",d$first=="committed",d$repeated=="unchanged",
    nrow(d$rows)==2L,!d$remote_writes)
  print(d[c("status","model_fingerprint","catalog_counts","first","repeated","rows","remote_writes")])
} else {
  stopifnot(packageVersion("fhirviews")=="0.6.0.9000",nrow(caps)==143L,setequal(caps$resource,types),
      sum(caps$level=="verified")==19L,sum(caps$level=="general")==124L)
  # Candidate lane intentionally bypasses ordinary version gate; exact
  # source checkout verified before installation in this isolated job.
  source <- fhirbuild::build_source(data.frame(id=c("coexist-p1","coexist-p2")),
      fhirbuild::build_mapping("Patient",fields=c(id="id")))
  graph <- fhirbuild::build_graph(list(patients=source))
  file <- tempfile(fileext=".ndjson")
  fhirbuild::build_write(graph,file)
  con <- DBI::dbConnect(RSQLite::SQLite(),":memory:")
  tryCatch({
    view <- system.file("extdata","patient-id-view.json",package="fhirstack",mustWork=TRUE)
    first <- fhiretl::etl_run(file,view,con,"patients",batch_size=1L)
    rows <- DBI::dbReadTable(con,"patients")
    repeat1 <- fhiretl::etl_run(file,view,con,"patients",batch_size=1L)
    stopifnot(first$status=="committed",repeat1$status=="unchanged",
              nrow(rows)==2L,setequal(rows$id,c("coexist-p1","coexist-p2")))
    print(rows)
    cat("CANDIDATE committed / unchanged\n")
  }, finally={DBI::dbDisconnect(con);unlink(file)})
}
# Test only generic mapping declaration refusal (special constructors are
# distinct capabilities), no full all-resource runtime rerun.
for(type in special) {
  x <- tryCatch(fhirbuild::build_mapping(type,fields=c(id="id")),error=identity)
  stopifnot(inherits(x,"error"))
}
input <- tempfile(fileext=".ndjson")
writeLines(c('{"resourceType":"Patient","id":"synthetic-valid"}',
             '{"resourceType":"Patient","id":"synthetic-a","id":"synthetic-b"}'),input)
con <- DBI::dbConnect(RSQLite::SQLite(),":memory:")
tryCatch({
  view <- system.file("extdata","patient-id-view.json",package="fhirstack",mustWork=TRUE)
  error <- tryCatch(fhiretl::etl_run(input,view,con,"blocked",batch_size=1L),error=identity)
  stopifnot(inherits(error,"fhiretl_error"),is.null(fhiretl::etl_checkpoint(con,"blocked")),
      length(DBI::dbListTables(con))==0L)
  cat("STRICT malformed duplicate property after valid row: rejected, no checkpoint or table writes\n")
},finally={DBI::dbDisconnect(con);unlink(input)})
cat("COEXIST lane=",lane," catalog=146 concrete/143 row/3 special/2 abstract; ETL membership=143; engine mapping declarations=",nrow(caps),"; generic special refusal=3; synthetic two-row committed/replay unchanged; no clinical validation\n",sep="")
