# Proposed ordinary-release compatibility contract, separate from exact dev pins.
stack_release_manifest <- function(fhirviews_version="0.5.1") {
  if (!is.character(fhirviews_version)||length(fhirviews_version)!=1L||is.na(fhirviews_version)||
      !fhirviews_version %in% c("0.5.1","0.6.0"))
    stop("Select an explicitly reviewed ordinary fhirviews version: 0.5.1 or 0.6.0.",call.=FALSE)
  data.frame(package=c("fhirviews","fhircore","fhirbuild","fhiretl"),
             version=c(fhirviews_version,"0.1.0","0.2.0","0.2.0"),
             availability=c(if(fhirviews_version=="0.5.1")"published_baseline" else "corrective_proposed","proposed","proposed","proposed"),
             repository=paste0("https://github.com/f-slg/",c("fhirviews","fhircore","fhirbuild","fhiretl")),
             stringsAsFactors=FALSE)
}
stack_release_check <- function(strict=FALSE, capabilities=FALSE, lib.loc=.libPaths(), fhirviews_version="0.5.1") {
  if (!is.logical(strict)||length(strict)!=1L||is.na(strict)||
      !is.logical(capabilities)||length(capabilities)!=1L||is.na(capabilities)||
      !is.character(lib.loc)||!length(lib.loc)||anyNA(lib.loc))
    stop("Supply logical strict/capabilities and nonempty library paths.",call.=FALSE)
  m <- stack_release_manifest(fhirviews_version)
  metadata <- lapply(m$package,.stack_metadata,lib.loc=lib.loc)
  installed <- vapply(metadata,.stack_field,character(1),field="version")
  metadata_ready <- vapply(seq_len(nrow(m)),function(i) {
    actual <- metadata[[i]]
    !is.null(actual)&&!isTRUE(actual$invalid)&&
       identical(.stack_field(actual,"package"),m$package[i])&&
       identical(installed[i],m$version[i])
  },logical(1))
  api <- list(fhirviews=c("fhir_desde_tabla","vista_ejecutar_lotes"),
              fhircore=c("core_model_manifest","core_model_open","core_model_elements","core_scoped_identity_ledger"),
              fhirbuild=c("build_mapping","build_source","build_graph","build_write","build_core_model","build_core_catalog"),
              fhiretl=c("etl_run","etl_checkpoint"))
  caps <- rep(FALSE,nrow(m))
  if (all(metadata_ready)&&capabilities) {
    caps <- vapply(m$package,function(p) {
      expected <- find.package(p,lib.loc=lib.loc,quiet=TRUE)
      if(length(expected)!=1L)return(FALSE)
      if (p %in% loadedNamespaces()&&!identical(normalizePath(getNamespaceInfo(asNamespace(p),"path")),normalizePath(expected)))return(FALSE)
      requireNamespace(p,lib.loc=lib.loc,quietly=TRUE)&&
         all(api[[p]] %in% getNamespaceExports(p))
    },logical(1))
  }
  s <- data.frame(package=m$package,target_version=m$version,installed_version=installed,
                  version_matches=metadata_ready,capability_matches=unname(caps),
                  stringsAsFactors=FALSE)
  ready <- all(metadata_ready)&&(!capabilities||all(caps))
  if(strict&&!ready)stop("Proposed release version/API compatibility gate failed.",call.=FALSE)
  list(ready=ready,capabilities_checked=capabilities,status=s,
       scope="explicit ordinary R4 graph and SQLite demo version/API compatibility; not general structural preview, cryptographic attestation or published status")
}

stack_release_demo <- function(run=FALSE,directory_r4=NULL,fhirviews_version="0.5.1") {
  if (!is.logical(run)||length(run)!=1L||is.na(run))stop("run must be TRUE or FALSE.",call.=FALSE)
  selected <- stack_release_manifest(fhirviews_version)
  if (!run)return(list(status="dry_run",remote_writes=FALSE,selected_versions=selected,
      prerequisites=c("Ordinary target companion versions","Local pinned R4 model files","DBI","RSQLite")))
  gate <- stack_release_check(strict=TRUE,capabilities=TRUE,fhirviews_version=fhirviews_version)
  if(!all(vapply(c("DBI","RSQLite"),requireNamespace,logical(1),quietly=TRUE)))stop("Install local demo dependencies.",call.=FALSE)
  if(!is.character(directory_r4)||length(directory_r4)!=1L||!dir.exists(directory_r4))stop("Supply previously verified local R4 model directory.",call.=FALSE)
  fn <- function(p,n)getExportedValue(p,n)
  expected <- "sha256:610c62e18e2a4b1fc332da171113c4a1556c9a64e3320711bc09bfb1e91a8245"
  stopifnot(identical(fn("fhircore","core_model_manifest")(directory_r4)$fingerprint,expected))
  model <- fn("fhirbuild","build_core_model")(directory_r4,"4.0.1",expected_manifest=expected)
  catalog <- fn("fhirbuild","build_core_catalog")(model)
  stopifnot(identical(model$provider_mode,"release"),identical(model$manifest_fingerprint,expected),
            sum(!catalog$abstract)==146L,sum(catalog$category=="row_resource")==143L,
            sum(catalog$category=="special_payload")==3L,sum(catalog$abstract)==2L)
  synthetic <- data.frame(patient_id=c("release-demo-p1","release-demo-p2"),stringsAsFactors=FALSE)
  mapping <- fn("fhirbuild","build_mapping")("Patient",fields=c(id="patient_id"))
  source <- fn("fhirbuild","build_source")(synthetic,mapping)
  graph <- fn("fhirbuild","build_graph")(list(patients=source))
  ndjson <- tempfile("fhirstack-release-",fileext=".ndjson")
  on.exit(unlink(ndjson),add=TRUE)
  fn("fhirbuild","build_write")(graph,ndjson)
  view <- system.file("extdata","patient-id-view.json",package="fhirstack",mustWork=TRUE)
  con <- DBI::dbConnect(RSQLite::SQLite(),":memory:")
  on.exit(DBI::dbDisconnect(con),add=TRUE)
  etl <- fn("fhiretl","etl_run")
  first <- etl(ndjson,view,con,"patients",batch_size=1L)
  rows <- DBI::dbReadTable(con,"patients")
  second <- etl(ndjson,view,con,"patients",batch_size=1L)
  cp <- fn("fhiretl","etl_checkpoint")(con,"patients")
  stopifnot(identical(first$status,"committed"),identical(second$status,"unchanged"),
            nrow(rows)==2L,setequal(rows$id,synthetic$patient_id),cp$rows==2L,cp$resources==2L)
  list(status="verified_synthetic",gate=gate,model_fingerprint=expected,catalog_counts=c(146L,143L,3L,2L),
       first=first$status,repeated=second$status,rows=rows,remote_writes=FALSE)
}
