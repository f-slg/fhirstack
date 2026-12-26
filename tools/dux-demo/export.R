args <- commandArgs(trailingOnly=TRUE)
stopifnot(length(args)==1L,!file.exists(args[1L]),as.character(packageVersion("fhirviews"))=="0.6.0")
dir <- args[1L]
# Two fictional sites. Exactly one synthetic record per toy cohort member in this fixture.
status <- c(rep("completed",6),rep("not-done",2),rep("completed",9),"not-done")
site <- c(rep("Location/demo-a",8),rep("Location/demo-b",10))
resources <- lapply(seq_along(site),function(i) list(resourceType="Immunization",id=paste0("synthetic-",i),
  status=status[i], vaccineCode=list(text="Synthetic vaccine"),
  patient=list(reference=paste0("Patient/synthetic-",i)),occurrenceDateTime="2026-12-01",location=list(reference=site[i])))
view <- list(resourceType="ViewDefinition",name="synthetic_immunization_aggregate",status="active",resource="Immunization",
  select=list(list(column=list(list(name="status",path="status",type="code"),
    list(name="site",path="location.reference",type="string")))))
# Round-trip through local synthetically generated NDJSON; do not retain patient-level artifact.
tmp <- tempfile(fileext=".ndjson")
tryCatch({
  writeLines(vapply(resources,jsonlite::toJSON,character(1),auto_unbox=TRUE),tmp)
  output <- list()
  fhirviews::view_run_batches(tmp,view,function(tab,batch) output[[batch]] <<- tab,batch_size=1000L,strict=TRUE)
  projected <- do.call(rbind,output)
  stopifnot(nrow(projected)==18L,identical(sort(names(projected)),c("site","status")),
    all(projected$status %in% c("completed","not-done")))
  den <- c("Location/demo-a"=10L,"Location/demo-b"=12L)
  rows <- do.call(rbind,lapply(names(den),function(s) {
    k <- projected$status[projected$site==s]
    data.frame(site=sub("Location/","",s,fixed=TRUE),eligible=unname(den[s]),
      completed=sum(k=="completed"),not_done=sum(k=="not-done"),unobserved=unname(den[s])-length(k))
  }))
  stopifnot(all(rows$eligible==rows$completed+rows$not_done+rows$unobserved),
            identical(rows$completed,c(6L,9L)),all(rows$unobserved==2L))
  stopifnot(dir.create(dir,recursive=FALSE))
  out <- file.path(dir,"aggregate.csv")
  utils::write.csv(rows,out,row.names=FALSE)
  manifest <- list(synthetic=TRUE,grain="one fictional site",denominator="Independent fictional cohort size",
   numerator="completed records, one per fictional member in this demo",not_done="not administered",
   unobserved="no record, not confirmed non-vaccination",indicator="toy completion ratio, not official coverage",
   fhirviews_version=as.character(packageVersion("fhirviews")),duckdb_version=as.character(packageVersion("duckdb")))
  writeLines(jsonlite::toJSON(manifest,pretty=TRUE,auto_unbox=TRUE),file.path(dir,"indicator-manifest.json"))
  con <- DBI::dbConnect(duckdb::duckdb())
  tryCatch({
    q <- paste("SELECT *, completed / NULLIF(eligible, 0) AS toy_ratio FROM read_csv_auto(",
            DBI::dbQuoteString(con, normalizePath(out,mustWork=TRUE)),") ORDER BY site")
    res <- DBI::dbGetQuery(con,q)
    stopifnot(nrow(res)==2L,all(res$completed==c(6,9)),all(res$eligible==c(10,12)),
              all(res$unobserved==2),all(abs(res$toy_ratio-c(.60,.75))<1e-12))
    print(res)
  },finally=DBI::dbDisconnect(con,shutdown=TRUE))
},finally=unlink(tmp))
