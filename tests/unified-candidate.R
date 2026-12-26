library(fhirstack)
m <- stack_unified_manifest()
stopifnot(nrow(m)==4L,all(m$required),all(grepl("^[a-f0-9]{40}$",m$sha)),
          identical(stack_demo()$status,"dry_run"),
          identical(stack_unified_demo()$status,"dry_run"),
          !stack_unified_demo()$remote_writes)
empty <- tempfile()
dir.create(empty)
stopifnot(!stack_unified_check(lib.loc=empty)$ready,
          inherits(try(stack_unified_check(strict=TRUE,lib.loc=empty),silent=TRUE),"try-error"))
unlink(empty,recursive=TRUE)
if (identical(Sys.getenv("FHIRSTACK_RUN_UNIFIED"),"true")) {
  gate <- stack_unified_check(capabilities=TRUE)
  print(gate$status[,c("package","target_version","installed_version","status")])
  print(gate$capability_status)
  print(gate$resource_counts)
  stopifnot(gate$ready)
  x <- stack_unified_demo(run=TRUE, directory_r4=Sys.getenv("FHIRSTACK_R4_DIR"),
                          directory_r5=Sys.getenv("FHIRSTACK_R5_DIR"))
  stopifnot(identical(x$status,"verified_synthetic"),
    identical(x$model_versions,c("4.0.1","5.0.0")),
    identical(x$identities,c("Patient/DEMO-A","Patient/DEMO-B")),
    identical(x$analytics_rows$id,c("DEMO-A","DEMO-B")),
    identical(x$analytics_rows$gender,c("unknown","female")),
    identical(x$first,"committed"),identical(x$repeated,"unchanged"),
    identical(x$preview_replay,"identical"),!x$remote_writes,
    length(x$verified_negative_gates)==3L)
  cat("Unified four-package gate verified: 2 unique Patient ids, 2 typed analytics rows,\n",
      "source bytes",x$source_payload_bytes,"; R4/R5 model difference, replay and 3 rejection gates.\n")
}
