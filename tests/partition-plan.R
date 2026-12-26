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

p2<-stack_partition_preview(parts,"demo-plan",engine_lane="public-r4-persistent")
stopifnot(identical(p$engine_lane,"phase2"),identical(p2$engine_lane,"public-r4-persistent"),
  identical(p$engine_shas[["fhircore"]],"445b4055b0412a659acb28b5ea611d4a5f8111d2"),
  identical(p2$engine_shas[["fhircore"]],"429a67d2ad7d8d9bf42ba85bcd0937fdb763a607"),
  identical(p2$engine_shas[["fhirbuild"]],"7e722bccce608be7ac301051a728b58601576bc0"),
  identical(p2$engine_shas[["fhiretl"]],"1fc072e74ddd7363a2f4541864dc68d8540ebb32"))
err(stack_partition_preview(parts,"demo-plan",engine_lane="arbitrary"),"unknown_engine_lane")
err(stack_partition_preview(parts,"demo-plan",run=TRUE,expected_engine_shas=p2$engine_shas),"exact_reviewed_engine_pins_required")
