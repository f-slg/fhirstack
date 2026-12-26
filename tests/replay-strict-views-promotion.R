suppressPackageStartupMessages(library(fhirviews))
hostns <- Sys.getenv("QA_HOST_NETNS")
ownns <- Sys.readlink("/proc/self/ns/net")
uid <- system2("id","-u",stdout=TRUE,stderr=TRUE)
stopifnot(identical(Sys.getenv("QA_NO_EGRESS"),"1"),nzchar(hostns),nzchar(ownns),
 hostns!=ownns,identical(uid,Sys.getenv("QA_EXPECT_UID")),uid!="0")
cat("NAMESPACE_R,distinct_inode,nonroot\n")

d <- utils::packageDescription("fhirviews")
stopifnot(identical(d$RemoteSha,"48e607453a0512864ef0a8245976af014c448962"),
          identical(d$RemoteUsername,"f-slg"),identical(d$RemoteRepo,"fhirviews"))
cat("STRICT_PIN,",d$Version,",",d$RemoteSha,"\n",sep="")
stopifnot("fhir_resources_strict" %in% getNamespaceExports("fhirviews"))
e <- function(text,reason,...) {
 x <- tryCatch(fhir_resources_strict(text,...),error=identity)
 stopifnot(inherits(x,"fhirviews_error_json_strict"),identical(x$reason,reason))
}
e('{"resourceType":"Patient","id":"first","id":"last"}',"duplicate_member")
e('{"resourceType":"Patient","id":"first","\\u0069d":"last"}',"duplicate_member")
e('{"resourceType":"Observation","valueQuantity":{"value":12.50,"value":99.50}}',"duplicate_member")
cat("STRICT_REPLAY,three_duplicate_forms,PASS\n")
valid <- '{"resourceType":"Patient","id":"qa-a"}'
raw <- c(charToRaw(valid),as.raw(0),charToRaw("junk"))
e(raw,"raw_nul")
p <- tempfile(fileext=".ndjson.gz");con <- gzfile(p,"wb");writeBin(raw,con);close(con)
e(p,"raw_nul",source="file");unlink(p)
e('{"resourceType":"Patient","id":"\\u0000"}',"escaped_nul")
cat("STRICT_REPLAY,raw_gzip_escaped_NUL,PASS\n")
wire <- '{"resourceType":"Observation","id":"qa-d","code":{"text":"Prueba-ñ-患者"},"valueQuantity":{"value":9007199254740993.01}}'
p <- tempfile(fileext=".ndjson")
fhir_write(fhir_resources_strict(wire),p)
stopifnot(identical(enc2utf8(readLines(p,encoding="UTF-8")),enc2utf8(wire)));unlink(p)
cat("STRICT_REPLAY,unicode_decimal_lexical_wire,PASS\n")
stopifnot(length(fhir_resources('{"resourceType":"Patient","id":"first","id":"last"}'))==1L,
 identical(fhir_resources_strict('{"resourceType":"FutureResource","id":"a"}')[[1]]$resourceType,"FutureResource"))
cat("STRICT_REPLAY,generic_compatibility_and_version_neutral_shape,PASS\n")
e('["/tmp/private-path.json"]',"resource_object_required")
e("https://example.invalid/no.json","local_file_required",source="file")
cat("STRICT_REPLAY,explicit_literal_and_file_policy,PASS\n")
