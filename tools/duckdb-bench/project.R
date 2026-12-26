args <- commandArgs(trailingOnly=TRUE)
stopifnot(length(args)==4L, as.character(packageVersion("fhirviews"))=="0.6.0")
options(scipen=999,digits=17)
view <- args[1L]; input <- args[2L]; output <- args[3L]; engine <- args[4L]
stopifnot(file.exists(view),file.exists(input),!file.exists(output),engine %in% c("v8","duckdb"))
write <- function(tab, first) {
  stopifnot(is.data.frame(tab),identical(names(tab),c("id","subject_reference","quantity")),
            is.character(tab$id),is.character(tab$subject_reference),is.numeric(tab$quantity),
            !anyNA(tab),all(is.finite(tab$quantity)))
  utils::write.table(tab,output,sep=",",quote=TRUE,row.names=FALSE,col.names=first,append=!first,qmethod="double",na="")
}
if (engine=="v8") {
  first <- TRUE; rows <- 0L
  fhirviews::view_run_batches(input,view,function(tab,batch) {
    write(tab,first); first <<- FALSE; rows <<- rows+nrow(tab)
  },batch_size=1000L,strict=TRUE)
  stopifnot(rows>0L)
} else {
  con <- DBI::dbConnect(duckdb::duckdb(), config=list(threads="1"))
  tryCatch({
    DBI::dbExecute(con,"SET autoinstall_known_extensions=false")
    DBI::dbExecute(con,"LOAD json")
    tab <- fhirviews::view_run_duckdb(input,view,con_db=con)
    stopifnot(nrow(tab)>0L)
    write(tab,TRUE)
  }, finally=DBI::dbDisconnect(con,shutdown=TRUE))
}
stopifnot(file.exists(output))
