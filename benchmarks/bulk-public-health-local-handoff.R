
# Hermetic fixture-only consumer intake, following the single-resource-type
# export manifest shape of Bulk Data Access IG 4.0.0. No HTTP client.
stopifnot(Sys.getenv("QA_RUN")=="true", Sys.readlink("/proc/self/ns/net")!=Sys.getenv("QA_HOST_NS"),
 Sys.getenv("QA_UID")!="0",identical(system2("id","-u",stdout=TRUE),Sys.getenv("QA_UID")))
pins<-c(fhirviews="8c5f4805699398f66080965fe4de7cf87510d8de",
 fhiretl="1fc072e74ddd7363a2f4541864dc68d8540ebb32")
for(p in names(pins)){d<-packageDescription(p);stopifnot(identical(d$RemoteSha,pins[[p]]),
 identical(d$RemoteUsername,"f-slg"),identical(d$RemoteRepo,p));cat("PIN",p,d$Version,d$RemoteSha,"\n")}
hash<-function(b)digest::digest(b,algo="sha256",serialize=FALSE)
wire<-function(x)charToRaw(paste0(as.character(jsonlite::toJSON(x,auto_unbox=TRUE,null="null")),"\n"))
reject<-function(code)stop(structure(list(message=code,call=NULL,code=code),class=c("qa_bulk_refused","error","condition")))
ensure<-function(ok,code)if(!isTRUE(ok))reject(code)
scalar<-function(x)is.character(x)&&length(x)==1L&&!is.na(x)&&nzchar(x)
whole<-function(x)is.numeric(x)&&length(x)==1L&&!is.na(x)&&is.finite(x)&&x>=1&&x==floor(x)
keys<-function(x,required,optional=character()){
 if(!is.list(x)||is.null(names(x)))return(FALSE)
 all(required%in%names(x))&&!anyDuplicated(names(x))&&all(names(x)%in%c(required,optional))
}
unique_members<-function(x,depth=1L){
 ensure(depth<=16L,"manifest_depth")
 if(is.list(x)){ensure(!anyDuplicated(names(x)),"manifest_duplicate_member")
  for(i in seq_along(x))unique_members(x[[i]],depth+1L)}
}
# These absolute URLs are inert keys for a pre-staged fixture map, never
# downloaded, interpreted as filesystem paths or sent to a server.
urls<-paste0("https://fixture.invalid/export/",c("location.ndjson","device-1.ndjson","device-2.ndjson"))
type<-c("Location","Device","Device")
files<-setNames(list(
 wire(list(resourceType="Location",id="demo-location",status="active",name="Synthetic depot")),
 wire(list(resourceType="Device",id="demo-device-1",status="active",location=list(reference="Location/demo-location"))),
 wire(list(resourceType="Device",id="demo-device-2",status="inactive",location=list(reference="Location/demo-location")))
),urls)
manifest<-list(manifestType="http://hl7.org/fhir/uv/bulkdata/StructureDefinition/BulkDataManifest|4.0.0",
 transactionTime="2026-12-26T12:00:00Z",requiresAccessToken=FALSE,
 outputFormat="application/fhir+ndjson",
 output=lapply(seq_along(urls),function(i)list(url=urls[[i]],type=type[[i]],count=1L,fileSize=length(files[[i]]))))
expected<-data.frame(url=urls,type=type,count=rep(1L,3L),sha=vapply(files,hash,""),stringsAsFactors=FALSE,row.names=NULL)
manifest_raw<-wire(manifest)
# Expires HTTP metadata captured separately; injected clock fixed for replay.
now<-"2026-12-26T13:00:00Z";expiry<-"2026-12-26T14:00:00Z"
instant<-function(x){
 ensure(scalar(x)&&grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$",x),"instant_required")
 t<-as.POSIXct(x,format="%Y-%m-%dT%H:%M:%SZ",tz="UTC")
 ensure(!is.na(t)&&identical(format(t,"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),x),"instant_required");t
}
intake<-function(raw_manifest,staged,expected,expires,clock){
 ensure(is.raw(raw_manifest)&&length(raw_manifest)<=8192L&&!any(raw_manifest==as.raw(0L)),"manifest_bytes")
 text<-rawToChar(raw_manifest);Encoding(text)<-"UTF-8"
 ensure(validUTF8(text)&&isTRUE(jsonlite::validate(text)),"manifest_json")
 # Bound recursion AFTER small fixed byte cap; no general parser-security claim.
 m<-tryCatch(jsonlite::parse_json(text,simplifyVector=FALSE),error=function(e)reject("manifest_json"))
 unique_members(m)
 ensure(keys(m,c("manifestType","transactionTime","requiresAccessToken","outputFormat","output"),
  c("outcome","error","deleted","link")),"manifest_shape")
 ensure(identical(m$manifestType,"http://hl7.org/fhir/uv/bulkdata/StructureDefinition/BulkDataManifest|4.0.0"),"manifest_version")
 ensure(identical(m$outputFormat,"application/fhir+ndjson")&&identical(m$requiresAccessToken,FALSE),"format_or_auth")
 ensure(instant(m$transactionTime)<=instant(clock)&&instant(expires)>instant(clock),"expired_or_future")
 for(k in c("outcome","error","deleted","link"))ensure(is.null(m[[k]])||(is.list(m[[k]])&&is.null(names(m[[k]]))&&length(m[[k]])==0L),"review_required")
 ensure(is.list(m$output)&&is.null(names(m$output))&&length(m$output)==3L,"output_shape")
 ensure(is.list(staged)&&identical(names(staged),expected$url)&&identical(expected$url,urls)&&
  identical(expected$type,type)&&all(expected$count==1L)&&!anyNA(expected$sha)&&
  all(grepl("^[a-f0-9]{64}$",expected$sha)),"fixture_receipt")
 ensure(sum(lengths(staged))<=32768L,"aggregate_byte_limit")
 parsed<-vector("list",3L); seen<-character()
 for(i in seq_along(m$output)){
  o<-m$output[[i]]
  ensure(keys(o,c("url","type","count","fileSize")),"output_item")
  ensure(scalar(o$url)&&identical(o$url,expected$url[[i]]),"url_not_pre_staged")
  ensure(identical(o$type,expected$type[[i]])&&whole(o$count)&&o$count==expected$count[[i]]&&whole(o$fileSize),"output_type_or_count")
  b<-staged[[i]]
  ensure(is.raw(b)&&length(b)>0L&&length(b)<=8192L&&length(b)==o$fileSize,"file_bytes")
  ensure(identical(hash(b),expected$sha[[i]]),"file_digest")
  # Require exactly one direct resource JSON line in this narrow fixture;
  # reject resource arrays/Bundle flattening even if the generic reader permits them.
  ensure(tail(b,1L)==as.raw(10L)&&sum(b==as.raw(10L))==1L&&!any(b==as.raw(13L))&&
    head(b,1L)==as.raw(123L),"ndjson_line_shape")
  rs<-tryCatch(fhirviews::fhir_resources_strict(b,source="text",max_bytes=8192L),error=function(e)reject("strict_wire"))
  ensure(length(rs)==o$count,"row_count")
  direct<-rs[[1L]]
  ensure(identical(direct$resourceType,o$type)&&scalar(direct$id)&&grepl("^demo-[A-Za-z0-9-]+$",direct$id),"resource_type_or_id")
  key<-paste(direct$resourceType,direct$id,sep="/")
  ensure(!key%in%seen,"duplicate_identity")
  seen<-c(seen,key);parsed[[i]]<-direct
 }
 loc<-parsed[[1L]]
 for(i in 2:3) ensure(identical(parsed[[i]]$location$reference,paste0("Location/",loc$id)),"closed_fixture_reference")
 list(manifest_sha256=hash(raw_manifest),receipt=expected,parsed=parsed,identity=seen,bytes=staged)
}
# The preflight is pure. No DB connection before whole-manifest checks succeed.
accepted<-intake(manifest_raw,files,expected,expiry,now)
stopifnot(length(accepted$parsed)==3L,identical(accepted$identity,c("Location/demo-location","Device/demo-device-1","Device/demo-device-2")))
# Mutate one element without leaking payload or addresses to output.
refused<-character()
check<-function(code,m=manifest,staged=files,receipt=expected,exp=expiry,clock=now,raw=NULL){
 if(is.null(raw))raw<-wire(m)
 e<-tryCatch(intake(raw,staged,receipt,exp,clock),error=identity)
 stopifnot(inherits(e,"qa_bulk_refused"),identical(e$code,code))
 refused<<-c(refused,code)
}
m<-manifest;m$output[[1]]$url<-"https://external.invalid/export/location.ndjson";check("url_not_pre_staged",m)
m<-manifest;m$output[[1]]$url<-"file:///tmp/location.ndjson";check("url_not_pre_staged",m)
m<-manifest;m$output[[1]]$count<-2L;check("output_type_or_count",m)
m<-manifest;m$output[[1]]$type<-"Device";check("output_type_or_count",m)
m<-manifest;m$output[[1]]$fileSize<-999L;check("file_bytes",m)
m<-manifest;m$manifestType<-"http://hl7.org/fhir/uv/bulkdata/StructureDefinition/BulkDataManifest|3.0.0";check("manifest_version",m)
m<-manifest;m$requiresAccessToken<-TRUE;check("format_or_auth",m)
check("expired_or_future",exp=now)
check("expired_or_future",clock="2026-12-26T11:00:00Z")
for(k in c("outcome","error","deleted","link")){m<-manifest;m[[k]]<-list(list(url="https://fixture.invalid/review.ndjson"));check("review_required",m)}
check("manifest_duplicate_member",raw=charToRaw(sub('"requiresAccessToken":false','"requiresAccessToken":false,"requiresAccessToken":false',rawToChar(manifest_raw),fixed=TRUE)))
f<-files;f[[1]][10]<-as.raw(32L);check("file_digest",staged=f)
f<-files[-3L];check("fixture_receipt",staged=f)
# Rebind receipt deliberately for malformed bytes to test parser rather than
# checksum. These adversarial cases do NOT characterize real signatures.
mutate<-function(i,b,code){
 f<-files;f[[i]]<-b;m<-manifest;m$output[[i]]$fileSize<-length(b)
 e<-expected;e$sha[[i]]<-hash(b)
 check(code,m,staged=f,receipt=e)
}
mutate(1L,charToRaw('{"resourceType":"Location","id":"demo-a","id":"demo-b"}\n'),"strict_wire")
mutate(1L,wire(list(resourceType="Device",id="demo-x")),"resource_type_or_id")
mutate(3L,files[[2L]],"duplicate_identity")
mutate(3L,wire(list(resourceType="Device",id="demo-missing",location=list(reference="Location/demo-missing"))),"closed_fixture_reference")
mutate(1L,charToRaw('[{"resourceType":"Location","id":"demo-x"}]\n'),"ndjson_line_shape")
mutate(1L,c(charToRaw('{"resourceType":"Location","id":"demo-'),as.raw(255),charToRaw('"}\n')),"strict_wire")
cat("REFUSALS",length(refused),paste(refused,collapse=","),"\n")
# Actual strict NDJSON and local SQLite projection. The result is returned
# only after all managed tables/checkpoints/replays and the toy reference
# equality pass. Destination is private in-memory, never an external sink.
local({
 dest<-DBI::dbConnect(RSQLite::SQLite(),":memory:");on.exit(DBI::dbDisconnect(dest),add=TRUE)
 dir<-tempfile("bulk-fixture-");stopifnot(dir.create(dir,mode="0700"));on.exit(unlink(dir,recursive=TRUE),add=TRUE)
 paths<-file.path(dir,paste0("staged-",1:3,".ndjson"))
 for(i in seq_along(paths)){
   writeBin(accepted$bytes[[i]],paths[[i]])
   stopifnot(identical(digest::digest(paths[[i]],file=TRUE,algo="sha256"),expected$sha[[i]]))
 }
 make_view<-function(t,columns)list(resourceType="ViewDefinition",status="active",resource=t,select=list(list(column=columns)))
 col<-function(n,p,t="string")list(name=n,path=p,type=t)
 lv<-make_view("Location",list(col("id","id","id"),col("name","name")))
 dv<-make_view("Device",list(col("id","id","id"),col("status","status","code"),col("location_ref","location.reference")))
 a<-fhiretl::etl_run(paths[1L],lv,dest,"locations",batch_size=1L)
 b<-fhiretl::etl_run(paths[2:3],dv,dest,"devices",batch_size=1L)
 stopifnot(a$status=="committed",b$status=="committed",a$manifest$rows==1L,b$manifest$rows==2L,
   identical(a$manifest$fhirviews_git_sha,pins[["fhirviews"]]),identical(b$manifest$fhirviews_git_sha,pins[["fhirviews"]]),
   identical(unname(a$manifest$source_sha256),expected$sha[1L]),identical(unname(b$manifest$source_sha256),expected$sha[2:3]))
 loc<-DBI::dbReadTable(dest,"locations");dev<-DBI::dbReadTable(dest,"devices")
 stopifnot(identical(loc$id,"demo-location"),identical(sort(dev$id),c("demo-device-1","demo-device-2")),
   identical(sort(dev$status),c("active","inactive")),all(dev$location_ref==paste0("Location/",loc$id)))
 stopifnot(fhiretl::etl_run(paths[1L],lv,dest,"locations",batch_size=1L)$status=="unchanged",
   fhiretl::etl_run(paths[2:3],dv,dest,"devices",batch_size=1L)$status=="unchanged")
 cp<-fhiretl::etl_checkpoint(dest,"devices")
 # A direct ETL malformed replacement after prior commit must preserve table.
 bad<-file.path(dir,"bad.ndjson");writeLines('{"resourceType":"Device","id":"demo-a","id":"demo-b"}',bad,useBytes=TRUE)
 e<-tryCatch(fhiretl::etl_run(c(paths[2L],bad),dv,dest,"devices",batch_size=1L,replace=TRUE),error=identity)
 stopifnot(inherits(e,"fhiretl_error"),identical(dev,DBI::dbReadTable(dest,"devices")),
   identical(cp,fhiretl::etl_checkpoint(dest,"devices")),!"_fhiretl_stage"%in%DBI::dbListTables(dest))
 cat("BULK_FIXTURE_PASS 3 files 3 resources 2 types 2 known fixture references; committed and replayed two managed tables; malformed replace rollback\n")
 cat("MANIFEST_SHA",accepted$manifest_sha256,"\n")
 for(i in seq_along(urls))cat("FILE",expected$type[[i]],expected$count[[i]],length(files[[i]]),expected$sha[[i]],"\n")
 cat("TABLE_DIGESTS",a$manifest$content_sha256,b$manifest$content_sha256,"\n")
})
