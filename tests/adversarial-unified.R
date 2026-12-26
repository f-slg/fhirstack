# Deterministic synthetic adversarial QA, exact pins, no network.
suppressPackageStartupMessages({
 library(fhirstack);library(fhircore);library(fhirbuild);library(fhiretl);library(fhirviews)
 library(DBI);library(RSQLite)
})
hostns <- Sys.getenv("QA_HOST_NETNS")
ownns <- Sys.readlink("/proc/self/ns/net")
uid <- system2("id","-u",stdout=TRUE,stderr=TRUE)
stopifnot(identical(Sys.getenv("QA_NO_EGRESS"),"1"),nzchar(hostns),nzchar(ownns),
 hostns!=ownns,identical(uid,Sys.getenv("QA_EXPECT_UID")),uid!="0")
cat("NAMESPACE_R,distinct_inode,nonroot\n")
manifest <- stack_unified_manifest()
pins <- stats::setNames(manifest$sha,manifest$package)
stopifnot(stack_unified_check(strict=TRUE,capabilities=TRUE)$ready)
set.seed(20261226)
results <- list()
record <- function(label, status, detail="-") {
  # All labels and details are fixed synthetic metadata.
  cat("ADVERSARIAL,",label,",",status,",",detail,"\n",sep="")
  results[[length(results)+1L]] <<- data.frame(label,status,detail)
}
attempt <- function(x) tryCatch(force(x),error=identity)
case <- function(label,expr) {
  e <- attempt(expr)
  if(inherits(e,"error")) record(label,"FAIL",class(e)[1L]) else
    if(isTRUE(e)) record(label,"PASS") else record(label,"FAIL","false_assertion")
}
refusal <- function(label,expr,phase=NULL,fragment=NULL) {
  e <- attempt(expr)
  ok <- inherits(e,"error") &&
    (is.null(phase)||identical(e$phase,phase)) &&
    (is.null(fragment)||grepl(fragment,conditionMessage(e),fixed=TRUE))
  if(ok) record(label,"PASS","intentional_refusal") else
    record(label,"FAIL",if(inherits(e,"error")) paste0("unexpected_",class(e)[1L]) else "unexpected_acceptance")
}
gap_probe <- function(label,expr) {
  e <- attempt(expr)
  if(inherits(e,"error")) record(label,"PASS",paste0("refused_",class(e)[1L]))
  else record(label,"GAP","accepted_input_requiring_stricter_boundary")
}
pid <- function(id,version=NULL) {
  x <- list(resourceType="Patient",id=id)
  if(!is.null(version)) x$meta <- list(versionId=version)
  x
}
# 80 deterministic cross-source/history cases, including repeated local ids
# with different exact histories. Never infer patient equivalence.
alphabet <- c(letters,LETTERS,0:9)
for(i in seq_len(80)) {
  id <- paste0("q",paste(sample(alphabet,12,replace=TRUE),collapse=""))
  label <- sprintf("core_scope_%03d",i)
  case(label,{
    l <- core_scoped_identity_ledger(list(pid(id,"v1"),pid(id,"v2"),pid(id,"v1")),
        c("siteA","siteA","siteB"),"4.0.1")
    r <- core_scoped_reference(paste0("Patient/",id,"/_history/v2"),"siteA")
    identical(l$repeated_logical_identity,c(TRUE,TRUE,FALSE)) &&
      all(l$cross_source_local_ambiguity) && !any(l$patient_equivalence_established) &&
      !any(l$repeated_known_resource_version) &&
      identical(r$version_key,l$version_key[[2]]) &&
      is.na(core_scoped_reference(paste0("https://example.invalid/Patient/",id),"siteA")$logical_key)
  })
}
invalid_ids <- c("", "has space","a/b","a_b","a|b","a\n","a\r","ñ","患者",strrep("x",65),NA_character_)
for(i in seq_along(invalid_ids)) {
  x <- invalid_ids[[i]]
  refusal(sprintf("core_bad_id_%02d",i),core_scoped_identity_ledger(list(pid(x)),"siteA"),
      fragment="fhircore_invalid_resource_identity")
  refusal(sprintf("views_bad_id_%02d",i),fhir_from_table(data.frame(id=x),fhir_mapping("Patient",c(id="id"))))
}
# Exact max/small bounds and malformed scope/reference handling.
case("id_boundary_64",identical(core_identity(pid(strrep("a",64)))$id,strrep("a",64)))
refusal("core_unknown_type",core_scoped_identity_ledger(list(list(resourceType="NotFHIR",id="x")),"siteA"),
 fragment="fhircore_unknown_base_resource")
refusal("core_duplicate_fields",core_scoped_identity_ledger(list(structure(list("Patient","a","b"),names=c("resourceType","id","id"))),"siteA"))
for(i in seq_along(c("site|abc","bad space","1bad","site\n","",NA_character_))) {
  s <- c("site|abc","bad space","1bad","site\n","",NA_character_)[[i]]
  refusal(sprintf("scope_bad_%02d",i),core_scoped_identity_ledger(list(pid("x")),s))
}
for(i in seq_len(20)) {
  id <- paste0("c",i)
  case(sprintf("contained_context_%02d",i),{
    r1 <- core_scoped_reference("#child","siteA",container=pid(id,"1"))
    r2 <- core_scoped_reference("#child","siteA",container=pid(id,"2"))
    r3 <- core_scoped_reference("#child","siteB",container=pid(id,"1"))
    r0 <- core_scoped_reference("#child","siteA",container=pid(id))
    !identical(r1$contained_key,r2$contained_key) && !identical(r1$contained_key,r3$contained_key) &&
      is.na(r0$contained_key) && identical(r0$resolution,"container_version_unknown") &&
      identical(r1$resolution,"contextual_candidate_unresolved")
  })
}
for(i in seq_along(c("Patient/x ","Patient/x\n","Patient/x/","Patient/x?foo","file:///tmp/no-read","https://user@example.invalid/Patient/x","Patient/x/_history/","urn:bad:a"))) {
  ref <- c("Patient/x ","Patient/x\n","Patient/x/","Patient/x?foo","file:///tmp/no-read",
           "https://user@example.invalid/Patient/x","Patient/x/_history/","urn:bad:a")[[i]]
  refusal(sprintf("core_bad_reference_%02d",i),core_scoped_reference(ref,"siteA"))
}
# Unknown field/type, simultaneous choice and missing required constructor.
refusal("mapping_unknown_resource",build_mapping("NotFHIR",c(id="id")))
refusal("mapping_unknown_field",build_mapping("Patient",c(id="id",notARealField="x")))
refusal("mapping_missing_required_observation",{
 m <- build_mapping("Observation",c(id="id"))
 build_graph(list(x=build_source(data.frame(id="q"),m)))
})
refusal("mapping_choice_collision",{
 m <- build_mapping("Observation",c(id="id"),constants=list(status="final","code.text"="Synthetic",
   valueString="a",valueBoolean=TRUE))
 build_graph(list(x=build_source(data.frame(id="q"),m)))
})
# Valid graph local links vs closed/explicit external policy.
pm <- build_mapping("Patient",c(id="id"))
for(i in seq_len(12)) {
  person <- paste0("p",i);obs <- paste0("o",i)
  om <- build_mapping("Observation",c(id="id"),constants=list(status="final","code.text"="Synthetic",
                                        "subject.reference"=paste0("Patient/",person)))
  case(sprintf("graph_local_%02d",i),{
    g <- build_graph(list(a=build_source(data.frame(id=person),pm),
                          b=build_source(data.frame(id=obs),om)))
    m <- build_manifest(g)
    identical(m$references$resolution,"local") && identical(m$references$resolved_key,paste0("Patient/",person))
  })
  refusal(sprintf("graph_closed_missing_%02d",i),build_graph(list(b=build_source(data.frame(id=obs),om))))
}
refusal("graph_duplicate_logical_id",build_graph(list(a=build_source(data.frame(id="same"),pm),
 b=build_source(data.frame(id="same"),pm))))
# External graph policy cannot claim resolved local; no outbound networking.
external <- build_mapping("Observation",c(id="id"),constants=list(status="final","code.text"="Synthetic",
                  "subject.reference"="https://example.invalid/Patient/x"))
refusal("graph_closed_external",build_graph(list(a=build_source(data.frame(id="x"),external))))
case("graph_allow_external",{
 g <- build_graph(list(a=build_source(data.frame(id="x"),external)),reference_policy="allow_external")
 r <- build_manifest(g)$references
 identical(r$resolution,"external") && is.na(r$resolved_key)
})
# Exact serialized source preserves lexical decimals, Unicode, and bytes.
for(i in seq_len(30)) {
 scale <- sample(1:6,1)
 decimal <- paste0(i,".",strrep("0",scale))
 s <- paste0('{"resourceType":"Observation","id":"d',i,'","status":"final","code":{"text":"Prueba-ñ-患者"},',
        '"valueQuantity":{"value":',decimal,'}}')
 case(sprintf("wire_decimal_unicode_%02d",i),{
   rs <- fhir_resources(s)
   f <- tempfile(fileext=".ndjson")
   fhir_write(rs,f)
   w <- readLines(f,encoding="UTF-8");unlink(f)
   identical(enc2utf8(w),enc2utf8(s)) &&
     identical(core_wire_fingerprint(s),core_wire_fingerprint(w)) &&
     !identical(core_wire_fingerprint(s),core_wire_fingerprint(paste0(s," ")))
 })
}
# JSON generic parser is not an independent base validator; malformed
# JSON must fail. Duplicate keys at the institutional boundary are unsafe.
for(i in seq_len(12)) refusal(sprintf("malformed_json_%02d",i),
  fhir_resources(paste0('{"resourceType":"Patient","id":"x',i,'"')))
dup <- '{"resourceType":"Patient","id":"first","id":"last","gender":"male"}'
dv <- attempt(fhir_resources(dup))
if(inherits(dv,"error")) record("views_duplicate_json_parse","PASS","intentional_refusal")
else {
 tab <- attempt(view_run(dv,view_create("Patient",c(id="getResourceKey()"))))
 if(inherits(tab,"error")) record("views_duplicate_json_parse","OBSERVED","generic_parser_accepts_projection_refuses")
 else if(nrow(tab)==1L && !identical(dv[[1]]$id,tab$id[[1]]))
   record("views_duplicate_json_parse","GAP","R_and_projection_interpret_id_differently")
 else record("views_duplicate_json_parse","OBSERVED","generic_parser_accepts_duplicate_key")
}
# Fresh local SQLite sinks and temporary NDJSON files only.
# etl_run requires explicit portable primitive types; use same schema as
# unified integration, not inferred columns.
view <- list(resourceType="ViewDefinition",name="adversarial_patient",status="active",
 resource="Patient",select=list(list(column=list(list(name="id",path="getResourceKey()",type="id"),
 list(name="gender",path="gender",type="code")))))
files <- character()
make_file <- function(x,raw=FALSE) {
 p <- tempfile(fileext=".ndjson")
 if(raw) writeBin(x,p) else writeLines(x,p,useBytes=TRUE)
 files <<- c(files,p)
 p
}
with_sink <- function(f) {
 con <- dbConnect(SQLite(),":memory:");on.exit(dbDisconnect(con),add=TRUE)
 f(con)
}
load_one <- function(p) with_sink(function(db) etl_run(p,view,db,"patients",batch_size=1L))
valid <- '{"resourceType":"Patient","id":"qa-a","gender":"unknown"}'
path_json <- make_file(valid)
for(i in seq_along(c('{"resourceType":"Patient"', '"https://example.invalid/no.ndjson"', '["/tmp/no.ndjson"]','[]','{"resourceType":"Bundle","entry":[]}'))) {
 s <- c('{"resourceType":"Patient"', '"https://example.invalid/no.ndjson"', '["/tmp/no.ndjson"]','[]',
        '{"resourceType":"Bundle","entry":[]}')[[i]]
 refusal(sprintf("etl_literal_refusal_%02d",i),load_one(make_file(s)),phase="input")
}
refusal("etl_json_path_string",load_one(make_file(as.character(jsonlite::toJSON(path_json,auto_unbox=TRUE)))),phase="input")
refusal("etl_url_filename",load_one("https://example.invalid/no.ndjson"),phase="input")
# These are stronger institutional safety assertions than a generic JSON
# parser contract. A success is a documented GAP, not a passed test.
gap_probe("etl_duplicate_id_field",load_one(make_file(dup)))
gap_probe("etl_duplicate_resource_type",load_one(make_file('{"resourceType":"Patient","resourceType":"Observation","id":"x"}')))
gap_probe("etl_duplicate_gender_field",load_one(make_file('{"resourceType":"Patient","id":"x","gender":"male","gender":"female"}')))
gap_probe("etl_unknown_resource_type",load_one(make_file('{"resourceType":"NotFHIR","id":"x"}')))
gap_probe("etl_nul_suffix",load_one(make_file(c(charToRaw(valid),as.raw(0),charToRaw("junk\n")),raw=TRUE)))
gap_probe("etl_invalid_utf8",load_one(make_file(c(charToRaw('{"resourceType":"Patient","id":"'),as.raw(255),charToRaw('"}\n')),raw=TRUE)))
# Same schema/row count tampering vs multiset-preserving physical reorder.
case("etl_same_shape_drift_replay",with_sink(function(db) {
 s <- vapply(seq_len(30),function(i) paste0('{"resourceType":"Patient","id":"q',i,'","gender":"unknown"}'),"")
 p <- make_file(s)
 first <- etl_run(p,view,db,"patients",batch_size=7L)
 again <- etl_run(p,view,db,"patients",batch_size=7L)
 stopifnot(first$status=="committed",again$status=="unchanged")
 dbExecute(db,"UPDATE patients SET gender='female' WHERE id='q1'")
 e <- attempt(etl_run(p,view,db,"patients",batch_size=7L))
 stopifnot(inherits(e,"fhiretl_error"),e$phase=="checkpoint")
 dbExecute(db,"UPDATE patients SET gender='unknown' WHERE id='q1'")
 unchanged <- etl_run(p,view,db,"patients",batch_size=7L)
 rows <- dbGetQuery(db,"SELECT * FROM patients ORDER BY id DESC")
 dbExecute(db,"DELETE FROM patients");dbAppendTable(db,"patients",rows)
 final <- etl_run(p,view,db,"patients",batch_size=7L)
 identical(unchanged$status,"unchanged")&&identical(final$status,"unchanged")&&
   identical(first$manifest$content_sha256,final$manifest$content_sha256)
}))
# Dry-run cannot touch source SQL, callback, filesystem or network. A query
# referencing a nonexistent table must still generate only the redacted plan.
case("dry_run_no_query",with_sink(function(db) {
 called <- FALSE
 plan <- etl_stream_dbi(db,"SELECT x FROM absent_source_table",
   callback=function(...)called<<-TRUE,dry_run=TRUE)
 !called && identical(plan$status,"dry-run") &&
   !"query" %in% names(plan) && !"params" %in% names(plan)
}))
case("dry_run_stack_no_paths",identical(stack_unified_demo(run=FALSE,
 directory_r4="https://example.invalid/model",directory_r5="/no-read")$status,"dry_run"))
# Exact wrong SHA fails before any SQL execution and never reads a remote source.
case("wrong_preview_pin_before_sql",with_sink(function(db) {
 wrong <- pins[c("fhirviews","fhirbuild")];wrong[["fhirbuild"]] <- strrep("0",40)
 e <- attempt(etl_preview_fhir(db,"SELECT x FROM absent_source_table",pm,dry_run=FALSE,
  expected_engine_shas=wrong))
 inherits(e,"fhiretl_error") && e$phase=="preview" &&
   grepl("SHA does not match",conditionMessage(e),fixed=TRUE)
}))
# UTF-8 bytes, exact upper limit, field/document/batch/total refusal.
case("preview_utf8_boundary_budgets",with_sink(function(db) {
 dbWriteTable(db,"src",data.frame(id=c("a","b"),label=c("ñ","患者")))
 dbExecute(db,"PRAGMA query_only=ON")
 map <- build_mapping("Patient",c(id="id","name[0].text"="label"))
 limits <- c(field=6L,document=7L,batch=10L,total=10L)
 q <- "SELECT id,label FROM src ORDER BY id"
 engines <- pins[c("fhirviews","fhirbuild")]
 got <- etl_preview_fhir(db,q,map,dry_run=FALSE,batch_size=2L,max_rows=2L,
    byte_limits=limits,expected_engine_shas=engines)
 stopifnot(got$source_payload_bytes==10L)
 for(k in names(limits)) {
  small <- limits;small[[k]] <- limits[[k]]-1L
  e <- attempt(etl_preview_fhir(db,q,map,dry_run=FALSE,batch_size=2L,max_rows=2L,
    byte_limits=small,expected_engine_shas=engines))
  stopifnot(inherits(e,"fhiretl_error"),e$phase=="budget")
 }
 TRUE
}))
unlink(files)
res <- do.call(rbind,results)
cat("ADVERSARIAL_SUMMARY\n"); print(table(res$status))
# Fail closed for unexpected errors AND named safety gaps. The evidence still
# records every case; CI red is a useful result, not a suppressed failure.
if(any(res$status %in% c("FAIL","GAP"))) stop("Adversarial audit identified unresolved cases; review exact labels.")
