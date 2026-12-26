main <- function() {
# Synthetic only, after run.sh checks exact container/image/port and fresh markers.
stopifnot(identical(Sys.getenv("GITHUB_ACTIONS"), "true"))
base <- Sys.getenv("HFS_TEST_BASE")
marker <- Sys.getenv("HFS_TEST_MARKER")
stopifnot(grepl("^http://127\\.0\\.0\\.1:[0-9]{1,5}$",base),
          grepl("^helios-syn-[0-9]+-[0-9]+$",marker),
          as.character(packageVersion("fhirviews"))=="0.6.0",
          as.character(packageVersion("fhiretl"))=="0.0.0.9000")
port <- as.integer(sub(".*:","",base))
stopifnot(port >= 1024L, port <= 65535L)

pids <- paste0(marker,c("-p1","-p2"))
oids <- paste0(marker,c("-o1","-o2"))
decimals <- c("12.50","0.125") # exact wire lexemes, binary-exact numeric values
expected <- as.numeric(decimals)
gender <- c("female","male")
patient <- function(i) sprintf(
  '{"resourceType":"Patient","id":"%s","active":true,"gender":"%s"}',
  pids[i],gender[i])
observation <- function(i) sprintf(
  paste0('{"resourceType":"Observation","id":"%s","status":"final",',
    '"code":{"text":"Synthetic interoperability fixture"},',
    '"subject":{"reference":"Patient/%s"},',
    '"valueQuantity":{"value":%s,"unit":"1","system":"http://unitsofmeasure.org","code":"1"}}'),
  oids[i],pids[i],decimals[i])
entry <- function(resource,path) sprintf(
  '{"resource":%s,"request":{"method":"PUT","url":"%s"}}',resource,path)
bundle <- paste0('{"resourceType":"Bundle","type":"transaction","entry":[',
  paste(c(vapply(1:2,function(i) entry(patient(i),paste0("Patient/",pids[i])),character(1)),
          vapply(1:2,function(i) entry(observation(i),paste0("Observation/",oids[i])),character(1))),
        collapse=","),']}')
parsed <- jsonlite::parse_json(bundle,simplifyVector=FALSE)
stopifnot(length(parsed$entry)==4L,
          all(vapply(parsed$entry,function(e) identical(e$request$method,"PUT"),logical(1))))
con <- fhirviews::fhir_connect(base,pane=FALSE,timeout=20)
on.exit(fhirviews::fhir_disconnect(con))
stopifnot(identical(con$url,base))

response <- fhirviews::fhir_send_request(con,"POST","",body=bundle)
status <- attr(response,"status")
stopifnot(status==200L,identical(response$resourceType,"Bundle"),
          identical(response$type,"transaction-response"),length(response$entry)==4L)
statuses <- vapply(response$entry,function(e) e$response$status,character(1))
stopifnot(all(grepl("^20[01]($| )",statuses)))
cat("Transaction: 4 synthetic PUT entries accepted; statuses ",paste(statuses,collapse=","),"\n",sep="")

read_wire <- function(type,id) {
  x <- fhirviews::fhir_send_request(con,"GET",paste(type,id,sep="/"))
  stopifnot(attr(x,"status")==200L,identical(x$resourceType,type),identical(x$id,id))
  text <- attr(x,"texto")
  stopifnot(is.character(text),length(text)==1L,nzchar(text))
  list(data=jsonlite::parse_json(text,simplifyVector=FALSE),wire=text)
}
patients <- lapply(pids,function(id) read_wire("Patient",id))
observations <- lapply(oids,function(id) read_wire("Observation",id))
stopifnot(identical(vapply(patients,function(x) x$data$id,character(1)),pids),
          identical(vapply(patients,function(x) x$data$gender,character(1)),gender),
          identical(vapply(observations,function(x) x$data$id,character(1)),oids),
          identical(vapply(observations,function(x) x$data$subject$reference,character(1)),
                    paste0("Patient/",pids)),
          identical(vapply(observations,function(x) x$data$valueQuantity$value,numeric(1)),expected))
# Exact wire lexical representation is measured separately from R doubles.
quantity_lexeme <- function(text) {
  m <- regexec('"value"\\s*:\\s*(-?[0-9]+(?:\\.[0-9]+)?(?:[eE][+-]?[0-9]+)?)',
               text,perl=TRUE)
  parts <- regmatches(text,m)[[1]]
  stopifnot(length(parts)==2L)
  parts[2]
}
read_lexemes <- vapply(observations,function(x) quantity_lexeme(x$wire),character(1))
lexical_exact <- identical(read_lexemes,decimals)
cat("Readback: 4/4 ids; 2/2 exact subject references; 2/2 exact numeric decimals.\n")
cat("Decimal wire lexemes expected=",paste(decimals,collapse=","),
    " observed=",paste(read_lexemes,collapse=","),
    " exact=",lexical_exact,"\n",sep="")

column <- function(name,path,type) list(name=name,path=path,type=type)
view <- function(resource,columns,name) list(resourceType="ViewDefinition",
  name=name,status="active",resource=resource,select=list(list(column=columns)))
patient_view <- view("Patient",list(column("id","id","id"),
                  column("gender","gender","code")),"helios_synthetic_patients")
obs_view <- view("Observation",list(column("id","id","id"),
            column("subject_reference","subject.reference","string")),"helios_synthetic_observations")
decimal_view <- view("Observation",list(column("id","id","id"),
            column("subject_reference","subject.reference","string"),
            column("quantity","value.ofType(Quantity).value","decimal")),"helios_synthetic_decimals")
run_local <- function(records,v) {
  resources <- lapply(records,function(x) x$data)
  fhirviews::view_run(fhirviews::fhir_resources(resources),v)
}
# System-level HFS $sql-run uses live data from the isolated server; no
# source parameter, external URL, or inline substitute resource payload.
run_helios <- function(v) {
  out <- fhirviews::fhir_send_request(con,"POST","$sql-run",
    params=list("_format"="application/json"),
    headers=list(Accept="application/fhir+json"),
    body=list(resourceType="Parameters",
              parameter=list(list(name="subjectResource",resource=v))))
  stopifnot(attr(out,"status")==200L)
  text <- attr(out,"texto")
  envelope <- jsonlite::parse_json(text,simplifyVector=FALSE)
  # Pinned REST handler explicitly uses a FHIR Binary envelope when
  # Accept=application/fhir+json and _format selects flat JSON.
  stopifnot(is.list(envelope),!anyDuplicated(names(envelope)),
    setequal(names(envelope),c("resourceType","contentType","data")),
    identical(envelope$resourceType,"Binary"),
    identical(envelope$contentType,"application/json"),
    is.character(envelope$data),length(envelope$data)==1L,
    nchar(envelope$data)<=1048576L,nchar(envelope$data)%%4L==0L,
    grepl("^[A-Za-z0-9+/]+={0,2}$",envelope$data))
  payload <- jsonlite::base64_dec(envelope$data)
  stopifnot(!any(payload==as.raw(0L)))
  json <- rawToChar(payload)
  stopifnot(validUTF8(json))
  rows <- jsonlite::parse_json(json,simplifyVector=FALSE)
  stopifnot(is.list(rows),is.null(names(rows)),length(rows)==2L,
            all(vapply(rows,is.list,logical(1))))
  cat("Verified documented application/json FHIR Binary envelope.\n")
  runner <- attr(out,"headers")[["x-hfs-runner"]]
  cat("Helios SOF runner: ",if(is.null(runner))"not reported" else runner,"\n",sep="")
  rows
}
rows_from_df <- function(x,columns) {
  stopifnot(is.data.frame(x),nrow(x)==2L,setequal(names(x),columns))
  lapply(seq_len(nrow(x)),function(i) {
    setNames(lapply(columns,function(col) x[[col]][[i]]),columns)
  })
}
canonical <- function(rows,columns,types) {
  stopifnot(length(rows)==2L,all(vapply(rows,function(x) {
    is.list(x) && setequal(names(x),columns) && !anyDuplicated(names(x))
  },logical(1))))
  rows <- lapply(rows,function(x) x[columns])
  stopifnot(all(vapply(rows,function(x) all(vapply(seq_along(columns),function(i) {
    val <- x[[i]]
    if (types[i]=="character") is.character(val)&&length(val)==1L&&!is.na(val)
    else is.numeric(val)&&length(val)==1L&&is.finite(val)
  },logical(1))),logical(1))))
  ids <- vapply(rows,function(x)x$id,character(1))
  stopifnot(!anyDuplicated(ids))
  rows[order(ids,method="radix")]
}
compare_strings <- function(records,v,columns,expected_ids,expected_values) {
  local <- canonical(rows_from_df(run_local(records,v),columns),columns,rep("character",length(columns)))
  remote <- canonical(run_helios(v),columns,rep("character",length(columns)))
  expected_rows <- lapply(seq_along(expected_ids),function(i)
    setNames(as.list(c(expected_ids[i],expected_values[i])),columns))
  expected_rows <- canonical(expected_rows,columns,rep("character",length(columns)))
  stopifnot(identical(local,remote),identical(local,expected_rows))
  cat("Exact typed canonical SQL-on-FHIR parity ",v$resource,": ",length(local)," rows.\n",sep="")
}
cols <- c("id","subject_reference","quantity")
local_decimal <- canonical(rows_from_df(run_local(observations,decimal_view),cols),
                            cols,c("character","character","numeric"))
# ETL uses raw server readback text (not re-serialized R numeric data), local
# NDJSON only and in-memory SQLite. Strip physical line breaks only because
# this small controlled fixture has no literal newline payload.
nd <- tempfile(fileext=".ndjson")
on.exit(unlink(nd),add=TRUE)
wire <- vapply(observations,function(x) gsub("[\r\n]","",x$wire),character(1))
stopifnot(identical(lapply(wire,jsonlite::parse_json,simplifyVector=FALSE),
                    lapply(observations,function(x)x$data)))
writeLines(wire,nd,useBytes=TRUE)
db <- DBI::dbConnect(RSQLite::SQLite(),":memory:")
on.exit(DBI::dbDisconnect(db),add=TRUE)
one <- fhiretl::etl_run(nd,decimal_view,db,"helios_observations",batch_size=1L)
again <- fhiretl::etl_run(nd,decimal_view,db,"helios_observations",batch_size=1L)
checkpoint <- fhiretl::etl_checkpoint(db,"helios_observations")
rows <- canonical(rows_from_df(DBI::dbReadTable(db,"helios_observations"),cols),
                  cols,c("character","character","numeric"))
stopifnot(one$status=="committed",again$status=="unchanged",
          checkpoint$rows==2,checkpoint$resources==2,
          identical(rows,local_decimal))
cat("ETL committed then unchanged on replay; resources=2, rows=2; exact typed local/SQLite reconciliation.\n")
compare_strings(patients,patient_view,c("id","gender"),pids,gender)
compare_strings(observations,obs_view,c("id","subject_reference"),oids,paste0("Patient/",pids))

remote_decimal <- run_helios(decimal_view)
ids <- vapply(remote_decimal,function(x)x$id,character(1))
remote_decimal <- remote_decimal[order(ids,method="radix")]
stopifnot(all(vapply(remote_decimal,function(x) setequal(names(x),cols),logical(1))),
          identical(vapply(remote_decimal,function(x)x$id,character(1)),oids),
          identical(vapply(remote_decimal,function(x)x$subject_reference,character(1)),paste0("Patient/",pids)))
remote_values <- lapply(remote_decimal,function(x)x$quantity)
remote_storage <- vapply(remote_values,typeof,character(1))
# Numeric equality is separate from typed canonical parity. If HFS uses
# decimal text, explicitly identify it; never silently claim equal types.
stopifnot(all(vapply(remote_values,function(x)
  (is.numeric(x)&&length(x)==1L&&is.finite(x)) ||
  (is.character(x)&&length(x)==1L&&!is.na(x)&&grepl("^-?[0-9]+(\\.[0-9]+)?$",x)),
  logical(1))))
rv <- vapply(remote_values,as.numeric,numeric(1))
stopifnot(identical(rv,expected),
          identical(vapply(local_decimal,function(x)x$quantity,numeric(1)),expected))
typed_decimal_equal <- all(vapply(remote_values,is.numeric,logical(1))) &&
  identical(local_decimal,canonical(remote_decimal,cols,c("character","character","numeric")))
cat("SQL-on-FHIR decimal numeric parity 2/2; Helios output storage=",
  paste(remote_storage,collapse=","),"; typed canonical parity=",typed_decimal_equal,"\n",sep="")

# Wire precision and SOF decimal storage are reported, not hidden. Fail the
# decimal precision gate if the FHIR resource's original lexical number changed;
# a SQL-on-FHIR output storage-type difference is separately classified.
stopifnot(lexical_exact)
cat("Verified complementary HFS R4 loopback transaction, readback, local ETL and bounded SOF comparisons. No clinical validation.\n")

}
main()
