# Independent exact release-candidate replay, no runtime source changes.
suppressPackageStartupMessages({
 library(fhirviews);library(fhircore);library(fhirbuild);library(fhiretl)
 library(DBI);library(RSQLite)
})
hostns <- Sys.getenv("QA_HOST_NETNS")
ownns <- Sys.readlink("/proc/self/ns/net")
uid <- system2("id","-u",stdout=TRUE,stderr=TRUE)
stopifnot(identical(Sys.getenv("QA_NO_EGRESS"),"1"),nzchar(hostns),nzchar(ownns),
 hostns!=ownns,identical(uid,Sys.getenv("QA_EXPECT_UID")),uid!="0")
cat("NAMESPACE_R,distinct_inode,nonroot\n")

pins <- c(fhirviews="672ada20e29a878cd34ea05a5efcc4d6674c1f09",fhircore="a93e04227ff6086804ff158f37e9ba713858b098",fhirbuild="5daf912fe55df48e7f20b7c8cda103540d83495c",fhiretl="28c54a7c30345c650e18927e180d521fd59e1a1d")
for(p in names(pins)) {
 d <- utils::packageDescription(p)
 stopifnot(identical(d$RemoteSha,unname(pins[[p]])),identical(d$RemoteUsername,"f-slg"),identical(d$RemoteRepo,p))
 cat("PIN,",p,",",d$Version,",",d$RemoteSha,"\n",sep="")
}
# Only focused input-boundary probes skipped in partial CI #51988562014.
results <- list()
record <- function(label,status,detail) {
 cat("REPLAY,",label,",",status,",",detail,"\n",sep="")
 results[[length(results)+1L]] <<- data.frame(label,status,detail)
}
attempt <- function(x) tryCatch(force(x),error=identity)
patient_view <- list(resourceType="ViewDefinition",name="qa_patient",status="active",
 resource="Patient",select=list(list(column=list(
 list(name="id",path="getResourceKey()",type="id"),
 list(name="gender",path="gender",type="code")))))
obs_view <- list(resourceType="ViewDefinition",name="qa_observation",status="active",
 resource="Observation",select=list(list(column=list(list(name="id",path="getResourceKey()",type="id"),
 list(name="value",path="value.ofType(Quantity).value",type="decimal")))))
with_fixture <- function(text, fn, raw=FALSE, gzip=FALSE) {
 f <- tempfile(fileext=if(gzip)".ndjson.gz" else ".ndjson")
 on.exit(unlink(f),add=TRUE)
 if(gzip) {
  con <- gzfile(f,"wb");writeBin(if(raw)text else charToRaw(paste0(paste(text,collapse="\n"),"\n")),con);close(con)
 } else if(raw) writeBin(text,f) else writeLines(text,f,useBytes=TRUE)
 db <- dbConnect(SQLite(),":memory:")
 on.exit(dbDisconnect(db),add=TRUE)
 fn(f,db)
}
# Only safe, fixed synthetic fixture values, status and row count are printed.
probe_etl <- function(label,text,raw=FALSE,expect_refusal=TRUE,gzip=FALSE) {
 with_fixture(text,function(f,db) {
  r <- attempt(etl_run(f,patient_view,db,"patients",batch_size=1L))
  if(inherits(r,"error")) {
    phase <- if(is.null(r$phase)) class(r)[1L] else r$phase
    clean <- !length(dbListTables(db)) && is.null(etl_checkpoint(db,"patients"))
    record(label,if(expect_refusal&&clean&&identical(phase,"input"))"PASS" else "FAIL",
      paste0("refused_phase=",phase,";no_destination_or_checkpoint=",clean,";line=",if(is.null(r$line))"-" else r$line))
  } else {
    tab <- dbGetQuery(db,"SELECT id,gender FROM patients ORDER BY id")
    detail <- paste0("status=",r$status,";source_resources=",r$manifest$resources,
      ";rows=",nrow(tab),";id=",paste(tab$id,collapse="|"),
      ";gender=",paste(tab$gender,collapse="|"))
    record(label,if(expect_refusal)"GAP" else
      if(nrow(tab)==1L&&identical(tab$id,"qa-a")&&identical(tab$gender,"unknown")&&identical(r$manifest$input_contract,"ndjson-r4-literal-unique-utf8-v1"))"PASS" else "FAIL",detail)
  }
 },raw=raw,gzip=gzip)
}
valid <- '{"resourceType":"Patient","id":"qa-a","gender":"unknown"}'
probe_etl("control_valid_patient",valid,expect_refusal=FALSE)
probe_etl("malformed_JSON",'{"resourceType":"Patient"')
probe_etl("JSON_path_string",'"https://example.invalid/no.ndjson"')
dup <- '{"resourceType":"Patient","id":"first","id":"last","gender":"male"}'
parsed <- attempt(fhir_resources(dup))
if(inherits(parsed,"error")) {
 record("views_duplicate_id","PASS","generic_parser_refuses")
} else {
 tab <- attempt(view_run(parsed,view_create("Patient",c(id="getResourceKey()"))))
 if(inherits(tab,"error")) {
   record("views_duplicate_id","OBSERVED","generic_parser_accepts_projection_refuses")
 } else {
   rs_id <- parsed[[1]][["id"]]
   pr_id <- tab$id
   record("views_duplicate_id",if(identical(rs_id,pr_id))"OBSERVED" else "GAP",
     paste0("R_id=",rs_id,";projection_id=",paste(pr_id,collapse="|"),
       ";duplicate_fields=",anyDuplicated(names(parsed[[1]]))>0))
 }
}
probe_etl("etl_duplicate_id_field",dup)
probe_etl("etl_duplicate_resource_type",'{"resourceType":"Patient","resourceType":"Observation","id":"qa-a"}')
probe_etl("etl_duplicate_gender_field",'{"resourceType":"Patient","id":"qa-a","gender":"male","gender":"female"}')
probe_etl("etl_unknown_resource_type",'{"resourceType":"NotFHIR","id":"qa-a"}')
# Duplicate nested members: direct parser and strict Observation projection.
nested <- '{"resourceType":"Observation","id":"qa-d","status":"final","code":{"text":"synthetic"},"valueQuantity":{"value":12.50,"value":99.50}}'
with_fixture(nested,function(f,db) {
 r <- attempt(etl_run(f,obs_view,db,"observations",batch_size=1L))
 if(inherits(r,"error")) {
   clean <- !length(dbListTables(db)) && is.null(etl_checkpoint(db,"observations"))
   record("etl_duplicate_nested_decimal",if(identical(r$phase,"input")&&clean)"PASS" else "FAIL",paste0("refused_phase=",r$phase,";no_destination_or_checkpoint=",clean))
 } else {
   tab <- dbGetQuery(db,"SELECT id, value FROM observations")
   record("etl_duplicate_nested_decimal","GAP",
     paste0("status=",r$status,";rows=",nrow(tab),";value=",paste(tab$value,collapse="|")))
 }
})
probe_etl("etl_raw_NUL_suffix",c(charToRaw(valid),as.raw(0),charToRaw("junk\n")),raw=TRUE)
probe_etl("etl_raw_NUL_mid",c(charToRaw('{"resourceType":"Patient","id":"qa'),as.raw(0),charToRaw('-a","gender":"unknown"}\n')),raw=TRUE)
probe_etl("etl_invalid_utf8",c(charToRaw('{"resourceType":"Patient","id":"'),as.raw(255),charToRaw('"}\n')),raw=TRUE)
probe_etl("etl_duplicate_escaped_id",'{"resourceType":"Patient","id":"qa-a","\\u0069d":"qa-b"}')
probe_etl("etl_gzip_duplicate_id",dup,gzip=TRUE)
probe_etl("etl_gzip_NUL_suffix",c(charToRaw(valid),as.raw(0),charToRaw("junk\n")),raw=TRUE,gzip=TRUE)
probe_etl("control_gzip_valid",valid,expect_refusal=FALSE,gzip=TRUE)
# Precision tests: wire preservation vs intentionally binary64 analytics.
decimal_probe <- function(label,lexeme,expect_refusal=FALSE) {
 text <- paste0('{"resourceType":"Observation","id":"qa-d","status":"final","code":{"text":"synthetic"},"valueQuantity":{"value":',lexeme,'}}')
 with_fixture(text,function(f,db) {
  # fhirviews wire serialization is not an exact R numeric type.
  wire <- attempt({
    rs <- fhir_resources(text); tmp <- tempfile(fileext=".ndjson")
    on.exit(unlink(tmp),add=TRUE)
    fhir_write(rs,tmp)
    identical(readLines(tmp,encoding="UTF-8"),text)
  })
  r <- attempt(etl_run(f,obs_view,db,"observations",batch_size=1L))
  if(inherits(r,"error")) {
   clean <- !dbExistsTable(db,"observations")
   record(label,if(expect_refusal&&clean)"PASS" else "FAIL",
    paste0("wire_exact=",isTRUE(wire),";refused_phase=",r$phase,";clean=",clean))
  } else {
   tab <- dbGetQuery(db,"SELECT typeof(value) AS type, printf('%!.26g',value) AS repr, value FROM observations")
   contract <- identical(r$manifest$decimal_storage,"SQLite REAL (binary64; not exact)")
   finite <- all(is.finite(tab$value)) && length(tab$value)==1L
   detail <- paste0("wire_exact=",isTRUE(wire),";status=",r$status,";storage=",paste(tab$type,collapse="|"),
       ";representation=",paste(tab$repr,collapse="|"),";finite=",finite,
       ";binary64_contract=",contract)
   status <- if(expect_refusal) "GAP" else
     if(isTRUE(wire)&&contract&&finite) "PASS" else "FAIL"
   record(label,status,detail)
  }
 })
}
decimal_probe("decimal_control_12_50","12.50")
decimal_probe("decimal_high_precision_finite","9007199254740993.01")
decimal_probe("decimal_overflow_exponent","1e999",expect_refusal=TRUE)
# Same shape and number of rows: digest must prevent false replay.
with_fixture(c(valid,'{"resourceType":"Patient","id":"qa-b","gender":"female"}'),
 function(f,db) {
 r <- attempt({
   first <- etl_run(f,patient_view,db,"patients",batch_size=1L)
   repeat1 <- etl_run(f,patient_view,db,"patients",batch_size=1L)
   dbExecute(db,"UPDATE patients SET gender='male' WHERE id='qa-a'")
   drift <- attempt(etl_run(f,patient_view,db,"patients",batch_size=1L))
   dbExecute(db,"UPDATE patients SET gender='unknown' WHERE id='qa-a'")
   repeat2 <- etl_run(f,patient_view,db,"patients",batch_size=1L)
   identical(first$status,"committed")&&identical(repeat1$status,"unchanged")&&
     inherits(drift,"fhiretl_error")&&identical(drift$phase,"checkpoint")&&
     identical(repeat2$status,"unchanged")&&identical(first$manifest$content_sha256,repeat2$manifest$content_sha256)
 })
 record("sqlite_same_shape_drift",if(isTRUE(r))"PASS" else "FAIL",
   if(isTRUE(r))"drift_refused_checkpoint_and_restored_replay" else "unexpected_drift_or_replay")
})
# Known nonmatching concrete types remain allowed for resource-specific views.
with_fixture(c(valid,'{"resourceType":"Observation","id":"qa-o","status":"final","code":{"text":"synthetic"}}'),
 function(f,db) {
 r <- attempt(etl_run(f,patient_view,db,"patients",batch_size=1L))
 ok <- !inherits(r,"error")&&identical(r$status,"committed")&&r$manifest$resources==2L&&r$manifest$rows==1L
 record("control_known_nonmatching_type",if(ok)"PASS" else "FAIL",
  if(ok)"two_known_source_resources_one_projected_row" else "unexpected_refusal_or_count")
})
with_fixture(valid,function(f,db) {
 first <- etl_run(f,patient_view,db,"patients",batch_size=1L)
 invalid <- tempfile(fileext=".ndjson");on.exit(unlink(invalid),add=TRUE);writeLines(dup,invalid)
 bad <- attempt(etl_run(invalid,patient_view,db,"patients",batch_size=1L,replace=TRUE))
 cp <- etl_checkpoint(db,"patients")
 tab <- dbGetQuery(db,"SELECT id,gender FROM patients")
 ok <- inherits(bad,"fhiretl_error")&&identical(bad$phase,"input")&&
  identical(cp$run_id,first$manifest$run_id)&&identical(tab$id,"qa-a")&&identical(tab$gender,"unknown")&&
  !dbExistsTable(db,"_fhiretl_stage")
 record("invalid_replace_preserves_existing_checkpoint",if(ok)"PASS" else "FAIL",
  if(ok)"input_refused_existing_checkpoint_and_row_intact" else "unexpected_replacement")
})

res <- do.call(rbind,results)
cat("REPLAY_SUMMARY\n");print(table(res$status))
if(any(res$status %in% c("FAIL","GAP"))) stop("Focused institutional input audit identified unresolved boundaries.")
