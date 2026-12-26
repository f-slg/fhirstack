# Exact unified candidate cross-package catalogue agreement; no resource generation.
main <- function() {
  args <- commandArgs(trailingOnly = TRUE)
  stopifnot(identical(Sys.getenv("FHIRSTACK_RESOURCE_COVERAGE"), "true"), length(args) == 1L,
            file.exists(args[[1L]]))
  library(fhirstack)
  expected <- c(fhirviews = "672ada20e29a878cd34ea05a5efcc4d6674c1f09",
    fhircore = "05c2a73b8d82678a2fbaabf9ca66baee63d4e351",
    fhirbuild = "aaf806d2fed32e33661aeb9c75aa7b5ccb1df7a3",
    fhiretl = "9b26861cccd4f8d8022851e7b53f5c5ad8290c42")
  stopifnot(identical(utils::packageDescription("fhirstack")$Version, "0.0.0.9001"),
            identical(utils::packageDescription("fhirstack")$RemoteSha, "837dfc3b18241357a564b2faa5ee6713e6b00464"))
  manifest <- stack_unified_manifest()
  stopifnot(identical(stats::setNames(manifest$sha, manifest$package), expected))
  gate <- stack_unified_check(strict = TRUE, capabilities = TRUE)
  stopifnot(gate$ready, gate$metadata_ready, gate$capability_ready)
  core <- fhircore::core_observed_model_catalog("4.0.1")
  adapter <- fhirbuild::build_core_observed("4.0.1", expected[["fhircore"]])
  views <- fhirviews::fhir_mapping_resources()
  build <- fhirbuild::build_capabilities()
  registry <- readLines(system.file("extdata","r4-resource-types-143.txt",
    package = "fhiretl", mustWork = TRUE), warn = FALSE)
  qa <- utils::read.csv(args[[1L]], stringsAsFactors = FALSE)
  official <- utils::read.csv(system.file("extdata","model-observed-packages.csv",
    package = "fhircore", mustWork = TRUE), stringsAsFactors = FALSE)
  official <- official[official$version == "4.0.1", , drop = FALSE]
  stopifnot(nrow(official) == 1L,
    identical(official$archive_sha256, "b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091"),
    identical(official$manifest_fingerprint, "sha256:610c62e18e2a4b1fc332da171113c4a1556c9a64e3320711bc09bfb1e91a8245"))
  assert <- function(ok, msg) if (!isTRUE(ok)) stop(paste("Coverage agreement:", msg), call. = FALSE)
  unique_set <- function(x) is.character(x) && !anyNA(x) && !anyDuplicated(x) && all(nzchar(x))
  ordered <- function(x) {
    x <- x[order(x$resource_type, method = "radix"), c("resource_type","abstract","category")]
    row.names(x) <- NULL
    x
  }
  compare <- function(core, adapter, views, build, registry, qa) {
    assert(unique_set(core$resource_type) && unique_set(adapter$resource_type), "duplicate model types")
    assert(identical(ordered(core), ordered(adapter)), "core/shared-adapter category or type mismatch")
    assert(sum(!core$abstract) == 146L && sum(core$abstract) == 2L, "official inventory count mismatch")
    regular <- core$resource_type[core$category == "row_resource" & !core$abstract]
    special <- core$resource_type[core$category == "special_payload" & !core$abstract]
    abs <- core$resource_type[core$abstract]
    assert(length(regular) == 143L, "row type count mismatch")
    assert(setequal(special, c("Bundle","Parameters","Binary")), "special type set mismatch")
    assert(setequal(abs,c("Resource","DomainResource")), "abstract type set mismatch")
    assert(unique_set(views$resource) && unique_set(build$resource) && unique_set(registry),
           "duplicate declaration or registry types")
    assert(setequal(views$resource, regular), "fhirviews row declaration membership mismatch")
    assert(setequal(build$resource, regular), "fhirbuild row declaration membership mismatch")
    assert(setequal(registry, regular), "fhiretl common-element registry membership mismatch")
    lv <- stats::setNames(views$level, views$resource)
    lb <- stats::setNames(build$level, build$resource)
    assert(identical(unname(lv[regular]), unname(lb[regular])), "declared capability level mismatch")
    assert(sum(lv == "verified") == 19L && sum(lv == "general") == 124L,
           "verified/general level count mismatch")
    assert(unique_set(qa$resource) && setequal(qa$resource, core$resource_type),
           "separately tested fhirviews QA type set mismatch")
    qa <- qa[match(core$resource_type, qa$resource), , drop = FALSE]
    assert(identical(as.character(qa$category), core$category) &&
           identical(qa$abstract, core$abstract), "QA special/abstract classification mismatch")
    qa_lv <- stats::setNames(qa$upstream_level, qa$resource)
    assert(identical(unname(qa_lv[regular]), unname(lv[regular])),
           "QA declaration level mismatch")
    row_qa <- qa[qa$category == "row_resource", , drop = FALSE]
    assert(sum(row_qa$positive_or_special_scope == "normalized_HL7_fixture_pass") == 135L &&
           sum(row_qa$positive_or_special_scope == "synthetic_gap_fixture_pass") == 8L &&
           sum(row_qa$normalized_fixture_count) == 139L &&
           all(row_qa$common_row_negatives == "PASS"), "QA normalized/gap/negative evidence count mismatch")
    assert(all(qa$run_id == 51982356761) &&
           all(qa$tested_commit == "852da6109691a8675ff011e00dcfef13ccafbfea"),
           "QA evidence provenance mismatch")
    assert(all(qa$independent_profile_validation == "not_run_in_this_gate"),
           "unexpected independent-profile evidence")
    special_qa <- qa[qa$category == "special_payload", , drop = FALSE]
    assert(all(special_qa$special_or_abstract_row_exclusion == "PASS") &&
           identical(special_qa$positive_or_special_scope[special_qa$resource=="Bundle"], "separate_bundle_api_pass") &&
           all(special_qa$positive_or_special_scope[special_qa$resource!="Bundle"] == "generic_parse_write_view_pass"),
           "special QA API evidence mismatch")
    assert(all(qa$positive_or_special_scope[qa$abstract] == "row_mapping_rejected") &&
           all(qa$special_or_abstract_row_exclusion[qa$abstract] == "PASS"),
           "abstract QA rejection evidence mismatch")
    out <- data.frame(resource_type = core$resource_type, category = core$category,
      abstract = core$abstract, model_metadata = "observed_official_R4_catalogue",
      fhirviews_declaration = ifelse(core$resource_type %in% regular, lv[core$resource_type], "not_row_declared"),
      fhirbuild_declaration = ifelse(core$resource_type %in% regular, lb[core$resource_type], "not_row_declared"),
      fhiretl_registry = ifelse(core$resource_type %in% registry, "in_common_element_registry", "not_in_row_registry"),
      fhiretl_evidence_scope = ifelse(core$resource_type %in% registry,
        "prior_common_id_meta_versionId_projection_SQLite_replay", "no_row_projection_claim_in_this_gate"),
      separate_fhirviews_QA_scope = qa$positive_or_special_scope,
      separate_fhirviews_QA_normalized_fixture_count = qa$normalized_fixture_count,
      separate_fhirviews_QA_negative_scope = ifelse(qa$category == "row_resource",
        qa$common_row_negatives, qa$special_or_abstract_row_exclusion),
      independent_profile_validation = "not_run",
      stringsAsFactors = FALSE)
    out[order(out$resource_type, method = "radix"), ]
  }
  out <- compare(core, adapter, views, build, registry, qa)
  fails <- function(expr, message) tryCatch({force(expr); FALSE},
    error = function(e) grepl(message, conditionMessage(e), fixed = TRUE))
  assert(fails(compare(core, adapter, views[-1L, ], build, registry, qa), "fhirviews row declaration membership mismatch"),
         "missing declaration did not fail closed")
  assert(fails(compare(core, adapter, views, build, c(registry[-1L], "Bundle"), qa), "fhiretl common-element registry membership mismatch"),
         "special payload in row registry did not fail closed")
  altered <- build; altered$level[1L] <- if (altered$level[1L] == "general") "verified" else "general"
  assert(fails(compare(core, adapter, views, altered, registry, qa), "declared capability level mismatch"),
         "level mismatch did not fail closed")
  evidence <- list(schema = "fhirstack-R4-coverage-agreement-v1", release = "4.0.1",
    tested_fhirstack = "837dfc3b18241357a564b2faa5ee6713e6b00464",
    exact_companions = as.list(expected),
    unified_evidence = "https://github.com/f-slg/fhirstack/actions/runs/51981723895",
    official_catalogue = official,
    fhiretl_prior_common_test = "https://github.com/f-slg/fhiretl/blob/9b26861cccd4f8d8022851e7b53f5c5ad8290c42/tests/testthat/test-r4-registry.R",
    fhiretl_prior_regression = "https://github.com/f-slg/fhiretl/actions/runs/51979694027",
    separate_fhirviews_qa_source = "https://github.com/f-slg/fhirviews/blob/7ce8d49ed74cde99012b323e290e39cee03aa6e0/docs/QA-R4-OBSERVED-51982356761.csv",
    separate_fhirviews_qa_tested_commit = "852da6109691a8675ff011e00dcfef13ccafbfea",
    separate_fhirviews_qa_evidence = "https://github.com/f-slg/fhirviews/actions/runs/51982356761",
    counts = list(concrete = 146L, row_resource = 143L, special_payload = 3L, abstract = 2L,
      verified_declaration = 19L, general_declaration = 124L, normalized_fixture_reconstructions = 139L,
      normalized_types = 135L, synthetic_gap_types = 8L),
    negative_agreement_tests = "PASS: missing declaration, special in row registry, capability level mismatch",
    limits = "Catalogue/declaration/registry agreement only. Prior fhirviews QA fixtures use a separately tested commit, not unified binary evidence. Prior ETL tests cover common elements; no new per-type clinical construction, independent profile validation, or special-payload ETL acceptance/rejection claim.",
    resources = out)
  cat("FHIRSTACK_COVERAGE_JSON=", jsonlite::toJSON(evidence, auto_unbox = TRUE,
    dataframe = "rows", null = "null", na = "null", pretty = FALSE), "\n", sep = "")
  cat("COVERAGE AGREEMENT PASS: 146 concrete = 143 row + 3 special, 2 abstract; exact model/declaration/registry/QA membership; 19 verified + 124 general declaration levels; separate QA 139 normalized reconstructions across 135 + 8 synthetic gap types; three mismatches fail closed; no clinical validation.\n")
}
main()
