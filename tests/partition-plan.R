# Base R default check; does not require or load companion packages.
library(fhirstack)
mock <- structure(list(data=data.frame(id="synthetic"),
  mapping=structure(list(),class="fhirbuild_mapping")),class="fhirbuild_source")
parts<-list(first=list(patient=mock),second=list(patient=mock))
p<-stack_partition_preview(parts,"demo-plan")
stopifnot(p$status=="plan",identical(p$partition_order,c("first","second")),
          identical(p$input_rows,c(1L,1L)),p$workers==1L,!p$remote_writes)
err<-function(expr,code) {
  e<-tryCatch(force(expr),error=identity)
  stopifnot(inherits(e,"fhirstack_partition_error"),identical(e$code,code))
}
err(stack_partition_preview(parts,"ordinary"),"explicit_synthetic_scope_required")
err(stack_partition_preview(parts,"demo-plan",max_total_rows=1L),"total_input_limit")
err(stack_partition_preview(parts,"demo-plan",workers=3L),"invalid_workers")
err(stack_partition_preview(parts,"demo-plan",run=TRUE),"exact_reviewed_engine_pins_required")
err(stack_partition_preview(list(first=list(patient=mock)),"demo-plan",workers=2L),
    "two_workers_requires_noninteractive_linux_and_two_partitions")
