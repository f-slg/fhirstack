# Two installed exact fhirviews lanes: same declared version, different API
# capability. This script never widens the existing strict stack pin gate.
stopifnot(Sys.getenv("QA_RUN")=="true",Sys.readlink("/proc/self/ns/net")!=Sys.getenv("QA_HOST_NS"),
          Sys.getenv("QA_UID")!="0",identical(system2("id","-u",stdout=TRUE),Sys.getenv("QA_UID")))
pin<-Sys.getenv("QA_VIEW_SHA")
head_pin<-"672ada20e29a878cd34ea05a5efcc4d6674c1f09"
strict_pin<-"8c5f4805699398f66080965fe4de7cf87510d8de"
stopifnot(identical(pin,strict_pin))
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

library(fhirviews)
matrix <- read.csv(file.path(Sys.getenv("QA_MATRIX_DIR"),"docs/QA-R4-COVERAGE-PR49.csv"),stringsAsFactors=FALSE)
expected <- matrix$resource[matrix$PR49_row_constructor]
old<-getwd();setwd(Sys.getenv("QA_MATRIX_DIR"))
read_fixture_lines <- function() {
  stream <- gzfile("tests/testthat/ejemplos-r4.ndjson.gz", open = "rt")
  on.exit(close(stream), add = TRUE)
  readLines(stream, encoding = "UTF-8")
}
exact_json <- function(e) {
  targets <- unlist(e$destinos)
  contained_type <- grepl("^contained\\[[0-9]+\\]\\.resourceType$", targets)
  columns <- paste0("c", seq_along(targets))
  rows <- as.data.frame(stats::setNames(e$valores, columns))
  m <- fhir_mapping(e$recurso,
      fields = stats::setNames(columns[!contained_type], targets[!contained_type]),
      constants = stats::setNames(e$valores[contained_type], targets[contained_type]))
  resources <- fhir_from_table(rows, m)
  file <- tempfile(fileext = ".ndjson")
  on.exit(unlink(file), add = TRUE)
  fhir_write(resources, file)
  if (!identical(readLines(file, encoding = "UTF-8"), e$json))
    stop("Normalized fixture mismatch: ", e$archivo, call. = FALSE)
  readLines(file, encoding="UTF-8")
}
fixtures <- read_fixture_lines()
# Bound the existing fixture suite; do not fetch any external resource or expand it.
stopifnot(length(fixtures) == 139L)
parsed_fixtures <- lapply(fixtures,jsonlite::fromJSON,simplifyVector=FALSE)
wire_fixture <- vapply(parsed_fixtures,exact_json,"")
tested <- vapply(parsed_fixtures,function(e)e$recurso,"")
expected_fixture <- matrix$resource[matrix$normalized_HL7_fixture_expected]
stopifnot(length(unique(tested))==135L,setequal(unique(tested),expected_fixture))

# The remaining 8 types had no usable bundled official fixture. Add bounded synthetic
# structural construction cases with domain-specific fields; not clinical data.
gap <- list(
  DeviceMetric = list(constants = list("type.text" = "synthetic metric", category = "measurement"),
                      expected = list(type = list(text = "synthetic metric"), category = "measurement")),
  DeviceUseStatement = list(constants = list(status = "active",
                     "subject.reference" = "Patient/demo-p1",
                     "device.reference" = "Device/demo-device1"),
                     expected = list(status = "active", subject = list(reference = "Patient/demo-p1"),
                                     device = list(reference = "Device/demo-device1"))),
  GuidanceResponse = list(constants = list(moduleUri = "https://example.invalid/demo-guidance",
                                          status = "success"),
                          expected = list(moduleUri = "https://example.invalid/demo-guidance",
                                          status = "success")),
  SubstanceNucleicAcid = list(constants = list("sequenceType.text" = "synthetic sequence",
                                               numberOfSubunits = 2L),
                             expected = list(sequenceType = list(text = "synthetic sequence"),
                                             numberOfSubunits = 2L)),
  SubstancePolymer = list(constants = list("class.text" = "synthetic polymer"),
                          expected = list(class = list(text = "synthetic polymer"))),
  SubstanceProtein = list(constants = list("sequenceType.text" = "synthetic protein",
                                          numberOfSubunits = 1L),
                          expected = list(sequenceType = list(text = "synthetic protein"),
                                          numberOfSubunits = 1L)),
  SubstanceReferenceInformation = list(constants = list(comment = "synthetic reference"),
                                       expected = list(comment = "synthetic reference")),
  SubstanceSourceMaterial = list(constants = list("sourceMaterialClass.text" = "synthetic material"),
                                  expected = list(sourceMaterialClass = list(text = "synthetic material")))
)
verify_gap <- function(type, spec) {
  m <- fhir_mapping(type, c(id = "id"), constants = spec$constants)
  rs <- fhir_from_table(data.frame(id = "qa-example"), m)
  stopifnot(length(rs) == 1L, identical(rs[[1]]$resourceType, type),
            identical(rs[[1]]$id, "qa-example"),
            isTRUE(all.equal(rs[[1]][names(spec$expected)], spec$expected,
                            check.attributes = FALSE)))
  file <- tempfile(fileext = ".ndjson")
  on.exit(unlink(file), add = TRUE)
  fhir_write(rs, file)
  back <- fhir_resources(file)
  stopifnot(length(back) == 1L, identical(back[[1]]$resourceType, type),
            identical(back[[1]]$id, "qa-example"),
            isTRUE(all.equal(back[[1]][names(spec$expected)], spec$expected,
                            check.attributes = FALSE)))
  readLines(file, encoding="UTF-8")
}
stopifnot(setequal(names(gap), matrix$resource[matrix$synthetic_gap_fixture]),
          !any(names(gap) %in% unique(tested)))
wire_gap <- vapply(names(gap),function(type)verify_gap(type,gap[[type]]),"")

setwd(old)
kind<-c(tested,names(gap)); wire<-unname(c(wire_fixture,wire_gap))
stopifnot(length(wire)==147L,length(kind)==147L,setequal(kind,expected),!anyNA(wire))
# Independent normalized fixture equality already checked byte-for-byte.
# Strict parse each original input individually to preserve example identities
# (not a closed graph, some external/contained references intentionally present).
strict <- lapply(wire,function(w){
  r<-fhirviews::fhir_resources_strict(charToRaw(enc2utf8(w)),source="text")
  stopifnot(length(r)==1L)
  r[[1L]]
})
getid<-function(x) x$id
getver<-function(x) if(is.null(x$meta$versionId)) NA_character_ else x$meta$versionId
id<-vapply(strict,getid,""); ver<-vapply(strict,getver,"")
stopifnot(identical(vapply(strict,function(r)r$resourceType,""),kind),!anyNA(id),all(nzchar(id)))
# Check parsed object equality independently, canonical JSON wire digest is
# the source fingerprint; no decimal lexeme reserialization across readers.
stopifnot(all(vapply(seq_along(wire),function(i)isTRUE(all.equal(strict[[i]],jsonlite::parse_json(wire[[i]]),check.attributes=FALSE)),logical(1))))
cat("FIXTURE_MULTISETS",length(wire),length(unique(kind)),"identity_duplicate_rows",sum(duplicated(paste(kind,id,sep="/"))),"versions_present",sum(!is.na(ver)),"\n")
for(i in seq_along(wire_gap))cat("GAP_WIRE",names(gap)[[i]],digest::digest(charToRaw(enc2utf8(paste0(wire_gap[[i]],"\n"))),algo="sha256",serialize=FALSE),"\n")
# Individual per-type managed transactions: no all-schema/global transaction
# claim, source contains no assumed closed graph or invented FK. Preserve
# original row multiplicity/versions (including missing) without re-keying.
local({
con<-DBI::dbConnect(RSQLite::SQLite(),":memory:")
on.exit(DBI::dbDisconnect(con),add=TRUE)
tmp<-tempfile(fileext=".ndjson");on.exit(unlink(tmp),add=TRUE)
view<-function(t)list(resourceType="ViewDefinition",status="active",resource=t,
 select=list(list(column=list(list(name="id",path="id",type="id"),
 list(name="version_id",path="meta.versionId",type="id")))))
started<-proc.time()[["elapsed"]]
lines<-vector("list",length(expected))
check_same<-function(actual,want) {
  a<-paste(actual$id,ifelse(is.na(actual$version_id),"<missing>",actual$version_id),sep="|")
  b<-paste(want$id,ifelse(is.na(want$version_id),"<missing>",want$version_id),sep="|")
  identical(sort(a,method="radix"),sort(b,method="radix"))
}
for(i in seq_along(expected)){
  t<-expected[[i]]; idx<-which(kind==t); table<-sprintf("r4_%03d",i)
  writeBin(charToRaw(enc2utf8(paste0(paste(wire[idx],collapse="\n"),"\n"))),tmp)
  hash<-digest::digest(tmp,file=TRUE,algo="sha256")
  want<-data.frame(id=id[idx],version_id=ver[idx],stringsAsFactors=FALSE)
  a<-fhiretl::etl_run(tmp,view(t),con,table,batch_size=4L)
  rows<-DBI::dbReadTable(con,table); cp<-fhiretl::etl_checkpoint(con,table)
  stopifnot(a$status=="committed",a$manifest$resources==length(idx),a$manifest$rows==length(idx),
    nrow(rows)==length(idx),check_same(rows,want),identical(cp$run_id,a$manifest$run_id),
    identical(cp$fhirviews_git_sha,pin),identical(unname(cp$source_sha256),hash))
  b<-fhiretl::etl_run(tmp,view(t),con,table,batch_size=4L)
  stopifnot(b$status=="unchanged",identical(b$manifest$run_id,cp$run_id),
            identical(rows,DBI::dbReadTable(con,table)),identical(cp,fhiretl::etl_checkpoint(con,table)))
  lines[[i]]<-paste("TYPE",t,length(idx),sum(!is.na(ver[idx])),hash,cp$content_sha256,cp$run_id,"PASS",sep="|")
}
stopifnot(sum(vapply(expected,function(t)sum(kind==t),integer(1)))==147L,
  sum(grepl("^r4_[0-9]{3}$",DBI::dbListTables(con)))==143L,
  !"_fhiretl_stage"%in%DBI::dbListTables(con))
cat(paste(unlist(lines),collapse="\n"),"\n")
cat("ETL_ALL_TYPES_PASS",length(expected),"types",length(wire),"rows",proc.time()[["elapsed"]]-started,"seconds\n")
# Decimal wire precision is lexical, SQLite REAL is binary64. Exact lexical
# construction/readback and one exactly representable value projection only.
dec<-fhirviews::fhir_from_table(data.frame(id="demo-dec",value="12.50"),
 fhirviews::fhir_mapping("Observation",c(id="id","valueQuantity.value"="value"),
 constants=list(status="final","code.text"="synthetic","valueQuantity.unit"="toy")))
fhirviews::fhir_write(dec,tmp)
dw<-readLines(tmp)
stopifnot(grepl('"value":12[.]50',dw),length(fhirviews::fhir_resources_strict(dw,source="text"))==1L)
dv<-list(resourceType="ViewDefinition",status="active",resource="Observation",
 select=list(list(column=list(list(name="id",path="id",type="id"),
 list(name="quantity",path="value.ofType(Quantity).value",type="decimal")))))
a<-fhiretl::etl_run(tmp,dv,con,"decimal_demo",batch_size=1L)
cp<-fhiretl::etl_checkpoint(con,"decimal_demo"); dr<-DBI::dbReadTable(con,"decimal_demo")
stopifnot(a$status=="committed",identical(dr$id,"demo-dec"),isTRUE(all.equal(dr$quantity,12.5)))
# Duplicate JSON member and malformed raw UTF-8: strict reader and ETL refuse;
# committed table/checkpoint unchanged. Explicit wrong exact pin refused.
for(bad in list(charToRaw('{"resourceType":"Observation","id":"a","id":"b"}'),
                c(charToRaw('{"resourceType":"Observation","id":"'),as.raw(255),charToRaw('"}')))){
  e<-tryCatch(fhirviews::fhir_resources_strict(bad,source="text"),error=identity)
  stopifnot(inherits(e,"error"))
  writeBin(c(bad,as.raw(10)),tmp)
  e<-tryCatch(fhiretl::etl_run(tmp,dv,con,"decimal_demo",batch_size=1L,replace=TRUE),error=identity)
  stopifnot(inherits(e,"fhiretl_error"),identical(dr,DBI::dbReadTable(con,"decimal_demo")),
    identical(cp,fhiretl::etl_checkpoint(con,"decimal_demo")))
}
for(t in c("Binary","Bundle","Parameters")){
  # Use valid literal wire to ensure category refusal, not malformed input.
  writeLines('{"resourceType":"Patient","id":"demo"}',tmp,useBytes=TRUE)
  e<-tryCatch(fhiretl::etl_run(tmp,view(t),con,"special_demo",batch_size=1L),error=identity)
  stopifnot(inherits(e,"fhiretl_error"),identical(e$phase,"schema"),!"special_demo"%in%DBI::dbListTables(con))
}
db<-DBI::dbConnect(RSQLite::SQLite(),":memory:")
DBI::dbWriteTable(db,"src",data.frame(id="demo"))
badpins<-pins[c("fhirviews","fhirbuild")];badpins[["fhirviews"]]<-head_pin
e<-tryCatch(fhiretl::etl_preview_fhir(db,"SELECT id FROM src",fhirbuild::build_mapping("Patient",c(id="id")),
 dry_run=FALSE,max_rows=1L,expected_engine_shas=badpins),error=identity)
stopifnot(inherits(e,"fhiretl_error"));DBI::dbDisconnect(db)
cat("DECIMAL_WIRE_PASS lexical12.50; projection12.5 binary64 contract; duplicates, invalid raw UTF8, special category, wrong engine pin refused; prior committed target unchanged\n")
cat("BROAD_STRICT_ETL_PASS 143 types 147 fixtures; independent per-table transactions, not closed-reference or clinical validation\n")

})
