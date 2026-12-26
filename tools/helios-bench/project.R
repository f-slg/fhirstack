# Local file-to-file FHIRView projection. No network operations.
args <- commandArgs(trailingOnly=TRUE)
stopifnot(length(args)==3L,as.character(packageVersion("fhirviews"))=="0.6.0")
options(scipen=999,digits=17)
view <- args[1L]
input <- args[2L]
output <- args[3L]
stopifnot(file.exists(view),file.exists(input),!file.exists(output))
first <- TRUE
rows <- 0L
fhirviews::view_run_batches(input,view,function(tab,batch) {
  stopifnot(is.data.frame(tab),identical(names(tab),c("id","subject_reference","quantity")),
            is.character(tab$id),is.character(tab$subject_reference),
            is.numeric(tab$quantity),!anyNA(tab),all(is.finite(tab$quantity)))
  utils::write.table(tab,output,sep=",",quote=TRUE,row.names=FALSE,
                      col.names=first,append=!first,qmethod="double",na="")
  first <<- FALSE
  rows <<- rows+nrow(tab)
},batch_size=1000L,strict=TRUE)
stopifnot(rows>0L,file.exists(output))
