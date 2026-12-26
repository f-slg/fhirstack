args <- commandArgs(trailingOnly=TRUE)
stopifnot(length(args)==4L, as.character(packageVersion("fhirviews"))=="0.6.0")
options(scipen=999,digits=17)
stopifnot(getRversion()=="4.6.2",packageVersion("duckdb")=="2.0.1",packageVersion("DBI")=="1.4.0")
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
    extdir <- Sys.getenv("DUCKDB_BENCH_EXT_DIR")
    stopifnot(nzchar(extdir),dir.exists(extdir))
    DBI::dbExecute(con,paste("SET extension_directory=",DBI::dbQuoteString(con,extdir)))
    stopifnot(identical(DBI::dbGetQuery(con,"SELECT current_setting('extension_directory') AS extension_dir")$extension_dir[[1]],extdir))
    DBI::dbExecute(con,"SET autoinstall_known_extensions=false")
    DBI::dbExecute(con,"LOAD json")
    tab <- tryCatch(fhirviews::view_run_duckdb(input,view,con_db=con),error=function(e) {
      redact <- function(s) gsub(dirname(input),"<synthetic-temp>",s,fixed=TRUE)
      cat("SYNTHETIC_CONDITION_CLASSES=",paste(class(e),collapse=","),"\n",file=stderr(),sep="")
      cat("SYNTHETIC_CONDITION_MESSAGE=",redact(conditionMessage(e)),"\n",file=stderr(),sep="")
      tryCatch({
        sql <- as.character(fhirviews::view_sql(view,input))
        cat("SYNTHETIC_GENERATED_SQL=",redact(sql),"\n",file=stderr(),sep="")
      },error=function(sql_error) cat("SQL_TRANSLATION_CONDITION=",redact(conditionMessage(sql_error)),"\n",file=stderr(),sep=""))
      quit(save="no",status=1,runLast=FALSE)
    })
    stopifnot(nrow(tab)>0L)
    write(tab,TRUE)
  }, finally=DBI::dbDisconnect(con,shutdown=TRUE))
}
stopifnot(file.exists(output))
