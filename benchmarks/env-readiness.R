main <- function() {
# Experimental environment manifest and optional bounded renv restore.
# No real data, FHIR network operations, artifact uploading or full benchmark.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 1L, args[[1L]] %in% c("A", "B"),
          identical(Sys.getenv("FHIRSTACK_ENV_READINESS"), "true"))
lane <- args[[1L]]
common <- c(fhirviews = "672ada20e29a878cd34ea05a5efcc4d6674c1f09",
            fhirstack = "2a16ac6f7ae01949405e7d096249ab2d73db635e")
direct <- if (lane == "A") c(common,
  fhirbuild = "0b63846e376386d972b1b949d51a46e2ad242637",
  fhiretl = "182bf872ccfc0873a0d487384e7444d93c758f78",
  fhircore = "44a44446e4394f3479cfeb49c63d64090505b1aa") else c(common,
  fhirbuild = "b9336e8c866d26e28945c5294760065b5d10bef8",
  fhircore = "f6ba4d1fa2f8c6d10eb9d6bae46d33879b669fb8")
expected_versions <- c(fhirviews = "0.6.0.9000", fhirstack = "0.0.0.9000",
  fhirbuild = "0.1.0.9001", fhiretl = "0.0.0.9000", fhircore = "0.0.0.9000")
roots <- unique(c(names(direct), if (lane == "A") c("DBI", "RSQLite")))
stopifnot(!any(names(direct) %in% loadedNamespaces()))
field <- function(d, name) {
  val <- d[[name]]
  if (is.null(val) || length(val) != 1L || is.na(val) || !nzchar(val)) NA_character_
  else unname(as.character(val))
}
installed <- utils::installed.packages(noCache = TRUE)
installed <- installed[!duplicated(installed[, "Package"]), , drop = FALSE]
rownames(installed) <- installed[, "Package"]
stopifnot(all(roots %in% rownames(installed)))
deps <- tools::package_dependencies(roots, db = installed,
            which = c("Depends", "Imports", "LinkingTo"), recursive = TRUE)
closure <- sort(unique(c(roots, setdiff(unlist(deps, use.names = FALSE), "R"))))
stopifnot(all(closure %in% rownames(installed)))
rows <- lapply(closure, function(p) {
  d <- utils::packageDescription(p)
  priority <- field(d, "Priority")
  list(package = p, version = field(d, "Version"),
       role = if (p %in% roots) "direct" else "transitive",
       priority = priority, built = field(d, "Built"),
       repository = field(d, "Repository"), remote_type = field(d, "RemoteType"),
       remote_host = field(d, "RemoteHost"), remote_owner = field(d, "RemoteUsername"),
       remote_repo = field(d, "RemoteRepo"), remote_sha = field(d, "RemoteSha"),
       needs_compilation = field(d, "NeedsCompilation"))
})
names(rows) <- closure
for (p in names(direct)) {
  d <- rows[[p]]
  stopifnot(identical(d$version, expected_versions[[p]]),
            identical(d$remote_owner, "f-slg"), identical(d$remote_repo, p),
            identical(d$remote_sha, direct[[p]]))
}
required_apis <- if (lane == "A") list(fhirviews = "fhir_mapping_resources",
  fhirbuild = c("build_graph","build_capabilities"), fhiretl = c("etl_preview_fhir","etl_run"),
  fhircore = c("core_scoped_identity_ledger","core_scoped_reference")) else
  list(fhirviews = "fhir_mapping_resources", fhirbuild = c("build_core_model","build_core_elements"),
       fhircore = c("core_model_open","core_model_elements"))
for (p in names(required_apis)) {
  stopifnot(requireNamespace(p, quietly = TRUE),
            all(required_apis[[p]] %in% getNamespaceExports(p)))
}
cap <- list(required_exports = required_apis, construction = "not re-executed in readiness gate")
if (lane == "A") {
  c <- fhirbuild::build_capabilities()
  stopifnot(nrow(c) == 143L, sum(c$level == "verified") == 19L, sum(c$level == "general") == 124L)
  cap$mapping_declarations <- as.list(table(c$level))
  cap$scope <- "R4 mixed graph + bounded local ETL previously verified; not clinical validation"
} else {
  cap$scope <- "R4/R5 model metadata only; no ETL or R5 construction"
  for (v in c("4.0.1","5.0.0")) {
    x <- fhirbuild::build_core_observed(v, direct[["fhircore"]])
    cap[[v]] <- as.list(table(x$category))
  }
}
model <- utils::read.csv(system.file("extdata", "model-observed-packages.csv",
  package = "fhircore", mustWork = TRUE), stringsAsFactors = FALSE)
model <- model[model$version %in% c("4.0.1","5.0.0"), ]
stopifnot(nrow(model) == 2L, all(grepl("^[0-9a-f]{64}$", model$archive_sha256)),
  all(grepl("^sha256:[0-9a-f]{64}$", model$manifest_fingerprint)),
  identical(model$archive_sha256[match("4.0.1", model$version)],
            "b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091"),
  identical(model$archive_sha256[match("5.0.0", model$version)],
            "74b27cd1bfce9e80eaceac431edf230b0945a443564fbf5512f82e5fa50a80d4"))
run_command <- function(cmd, args) {
  x <- suppressWarnings(tryCatch(system2(cmd, args, stdout = TRUE, stderr = TRUE),
                                  error = function(e) character()))
  if (!length(x) || !is.null(attr(x,"status"))) return(NA_character_)
  unname(x[[1L]])
}
cfg <- function(name) run_command(file.path(R.home("bin"), "R"), c("CMD", "config", name))
compiler <- function(name) {
  command <- cfg(name)
  program <- if (is.na(command)) "" else strsplit(command, "[[:space:]]+")[[1L]][1L]
  version <- if (nzchar(Sys.which(program))) run_command(program, "--version") else NA_character_
  list(configuration = command, version = version)
}
env <- as.list(Sys.getenv(c("RUNNER_OS","RUNNER_ARCH","RUNNER_ENVIRONMENT",
       "ImageOS","ImageVersion","GITHUB_SHA","GITHUB_RUN_ID","GITHUB_RUN_ATTEMPT"), unset = NA_character_))
# Only selected public OS metadata. Do not emit env dumps, credentials or user paths.
os <- if (file.exists("/etc/os-release")) readLines("/etc/os-release", warn = FALSE) else character()
os <- os[grepl("^(ID|VERSION_ID|PRETTY_NAME)=", os)]
manifest <- list(schema = "fhirstack-environment-readiness-v1", lane = lane,
  previous_matrix = "2a16ac6f7ae01949405e7d096249ab2d73db635e",
  matrix_evidence = "https://github.com/f-slg/fhirstack/actions/runs/51973099457",
  repositories = as.list(direct), roots = roots,
  dependency_edges = deps, packages = unname(rows), r = list(
    version = R.version.string, platform = R.version$platform,
    c = compiler("CC"), cpp = compiler("CXX"), fortran = compiler("FC"),
    blas = cfg("BLAS_LIBS"), lapack = cfg("LAPACK_LIBS")),
  runner = env, os = os, execution_surface = "standard GitHub-hosted VM",
  container_image = NULL, container_image_evidence = "not used/no digest",
  capabilities = cap, observed_models = model,
  model_scope = "observed core package archive/manifest metadata from prior model replay; not downloaded or revalidated here",
  lock_tool = as.character(utils::packageVersion("renv")),
  limits = "R hard dependency closure only; no package binary/source verification, OS package SBOM, or bit-for-bit proof")
real_json <- function(x) jsonlite::toJSON(x, auto_unbox = TRUE, null = "null", na = "null",
                                         dataframe = "rows", pretty = FALSE, digits = NA)
emit <- function(marker, json) {
  stopifnot(nchar(json, type = "bytes") < 100000L,
            !grepl("https?://[^/[:space:]]+@", json),
            !grepl('"[^"]*(token|password|secret|credential)[^"]*"\\s*:', json, ignore.case = TRUE))
  cat(marker, json, "\n", sep = "")
}
# Real renv snapshot of installed lane roots and recursive hard dependencies.
work <- tempfile("fhirstack-readiness-")
dir.create(work, mode = "0700")
on.exit(unlink(work, recursive = TRUE), add = TRUE)
lockfile <- file.path(work, "renv.lock")
renv::snapshot(project = work, library = .libPaths(), packages = roots,
               lockfile = lockfile, force = TRUE, prompt = FALSE)
lock <- jsonlite::fromJSON(lockfile, simplifyVector = FALSE)
stopifnot(is.list(lock$Packages))
# renv intentionally does not lock base/recommended packages supplied with R.
nonbase <- closure[!vapply(rows, function(x) identical(x$priority, "base"), logical(1))]
# Recommended packages may be excluded if tied to R. Record these in the manifest
# and demand exact version for any such record present.
must_lock <- nonbase[!vapply(rows[nonbase], function(x) identical(x$priority, "recommended"), logical(1))]
stopifnot(all(must_lock %in% names(lock$Packages)))
for (p in intersect(closure, names(lock$Packages))) {
  stopifnot(identical(lock$Packages[[p]]$Version, rows[[p]]$version))
}
for (p in names(direct)) {
  stopifnot(identical(lock$Packages[[p]]$RemoteSha, direct[[p]]))
}
manifest$renv <- list(records = length(lock$Packages), required_records = length(must_lock),
                      package_records_validated = TRUE, restore_scope = "not yet run")
# Opt-in small restore of fhircore and its recursive dependencies only. No full
# lane restore claim; exact checkout retrieval and smoke validation are measured.
if (identical(Sys.getenv("FHIRSTACK_TEST_RESTORE"), "true")) {
  restored <- file.path(work, "restored")
  dir.create(restored, mode = "0700")
  Sys.setenv(RENV_CONFIG_CACHE_ENABLED = "FALSE")
  renv::restore(project = work, library = restored, lockfile = lockfile,
                packages = "fhircore", clean = TRUE, prompt = FALSE, strict = TRUE)
  smoke <- file.path(work, "verify.R")
  writeLines(c(
    'a <- commandArgs(trailingOnly = TRUE)',
    '.libPaths(c(a[[1L]], .Library), include.site = FALSE)',
    'd <- utils::packageDescription("fhircore", lib.loc = a[[1L]])',
    'stopifnot(identical(d$Version, "0.0.0.9000"), identical(d$RemoteSha, a[[2L]]))',
    'i <- fhircore::core_identity(list(resourceType = "Patient", id = "synthetic"), version = "4.0.1")',
    'stopifnot(identical(i$local_key, "Patient/synthetic"))',
    'cat("RESTORED CORE PIN AND R4 SYNTHETIC IDENTITY PASS\\n")'), smoke)
  status <- system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(smoke), shQuote(restored), direct[["fhircore"]]))
  stopifnot(status == 0L)
  # Check all hard non-base dependencies of the restored subset in the new lib.
  core_deps <- unique(c("fhircore", deps[["fhircore"]]))
  core_deps <- intersect(core_deps, must_lock)
  actual <- utils::installed.packages(lib.loc = restored, noCache = TRUE)
  stopifnot(all(core_deps %in% rownames(actual)))
  for (p in core_deps) stopifnot(identical(unname(actual[p,"Version"]), rows[[p]]$version))
  manifest$renv$restore_scope <- "PASS: fhircore and recursive hard non-base dependencies only"
  manifest$renv$restored_packages <- as.list(core_deps)
}
emit("FHIRSTACK_ENV_JSON=", real_json(manifest))
emit("FHIRSTACK_RENV_JSON=", real_json(lock))
cat("READINESS PASS: exact lane pins, installed dependency closure, environment and renv lock verified; no full restore/SBOM/bit-for-bit claim.\n")

}
main()
