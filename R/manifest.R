# A pinned development baseline, not a released stack.
stack_manifest <- function() {
  data.frame(
    package = c("fhirviews", "fhirbuild", "fhiretl", "fhircore"),
    role = c("FHIR client and tabular views", "Resource construction and graphs",
             "Transactional analytics ETL", "Shared version and identity contracts"),
    source = c("cran", "github", "github", "github"),
    version = c("0.5.1", "0.1.0.9000", "0.0.0.9000", "0.0.0.9000"),
    sha = c(NA_character_,
            "e844fce036fe97e4e27c83409303726e1787db97",
            "1b133866718fd2360b0523b0f95a341c8f176661",
            "566d1e37f53fc86b8ea52c3c55ab63e4edc7099d"),
    repository = paste0("https://github.com/f-slg/",
                        c("fhirviews", "fhirbuild", "fhiretl", "fhircore")),
    required = c(TRUE, TRUE, TRUE, FALSE),
    stringsAsFactors = FALSE
  )
}

# Read only installed DESCRIPTION metadata. No namespace loading or network.
.stack_metadata <- function(package, lib.loc) {
  path <- find.package(package, lib.loc = lib.loc, quiet = TRUE)
  if (!length(path)) return(NULL)
  metadata <- tryCatch(read.dcf(file.path(path[[1L]], "DESCRIPTION")),
                       error = function(e) NULL)
  if (is.null(metadata) || nrow(metadata) != 1L) {
    return(list(invalid = TRUE))
  }
  field <- function(name) {
    if (!name %in% colnames(metadata)) return(NA_character_)
    val <- metadata[1L, name]
    if (is.na(val) || !nzchar(trimws(val))) NA_character_ else unname(trimws(val))
  }
  list(package = field("Package"), version = field("Version"),
       sha = field("RemoteSha"), owner = field("RemoteUsername"),
       repo = field("RemoteRepo"))
}

.stack_field <- function(metadata, field) {
  val <- metadata[[field]]
  if (!is.character(val) || length(val) != 1L || is.na(val) ||
      !nzchar(trimws(val))) return(NA_character_)
  unname(trimws(val))
}

.stack_assess <- function(manifest, metadata) {
  rows <- lapply(seq_len(nrow(manifest)), function(i) {
    m <- manifest[i, , drop = FALSE]
    actual <- metadata[[m$package]]
    installed <- .stack_field(actual, "version")
    sha <- .stack_field(actual, "sha")
    owner <- .stack_field(actual, "owner")
    repo <- .stack_field(actual, "repo")
    status <- "pending_pin"
    action <- "Wait for a verified fhircore baseline and a manifest update."
    if (m$source != "pending") {
      if (is.null(actual)) {
        status <- "missing"
        action <- "Install the explicit pinned source from stack_install_plan()."
      } else if (isTRUE(actual$invalid) || is.na(installed) ||
                 !identical(.stack_field(actual, "package"), m$package)) {
        status <- "invalid_metadata"
        action <- "Inspect or reinstall the intended package; DESCRIPTION is inconsistent."
      } else if (!identical(installed, m$version)) {
        status <- "version_mismatch"
        action <- "Use the exact baseline version in an isolated R library."
      } else if (m$source == "cran") {
        status <- "exact_version"
        action <- "Version matches the baseline; content is not cryptographically verified."
      } else if (is.na(sha) || is.na(owner) || is.na(repo)) {
        status <- "unverified_commit"
        action <- "Reinstall the pinned GitHub commit with recorded remote metadata."
      } else if (!identical(tolower(owner), "f-slg") ||
                 !identical(tolower(repo), m$package) ||
                 !identical(tolower(sha), m$sha)) {
        status <- "commit_mismatch"
        action <- "Use the exact repository and commit in stack_install_plan()."
      } else {
        status <- "exact_commit"
        action <- "Recorded installed version and remote commit match the baseline."
      }
    }
    data.frame(package = m$package, required = m$required, source = m$source,
               target_version = m$version, target_sha = m$sha,
               installed_version = installed, installed_sha = sha,
               status = status, ready = status %in% c("exact_version", "exact_commit"),
               action = action, stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

stack_status <- function(lib.loc = .libPaths()) {
  if (!is.character(lib.loc) || anyNA(lib.loc) || !length(lib.loc)) {
    stop("lib.loc must be a nonempty character vector of library directories.",
         call. = FALSE)
  }
  manifest <- stack_manifest()
  metadata <- lapply(manifest$package, .stack_metadata, lib.loc = lib.loc)
  names(metadata) <- manifest$package
  .stack_assess(manifest, metadata)
}

stack_check <- function(lib.loc = .libPaths(), strict = FALSE) {
  if (!is.logical(strict) || length(strict) != 1L || is.na(strict)) {
    stop("strict must be TRUE or FALSE.", call. = FALSE)
  }
  status <- stack_status(lib.loc)
  baseline_ready <- all(status$ready[status$required])
  full_stack_ready <- all(status$ready)
  if (strict && !baseline_ready) {
    failed <- status$package[status$required & !status$ready]
    stop(paste("Baseline not ready:", paste(failed, collapse = ", "),
               "- inspect stack_status() and stack_install_plan()."),
         call. = FALSE)
  }
  list(baseline_ready = baseline_ready, full_stack_ready = full_stack_ready,
       profile = "development-r4-baseline", status = status)
}

# No commands are executed; even commands=TRUE only formats a reviewable plan.
stack_install_plan <- function(commands = FALSE) {
  if (!is.logical(commands) || length(commands) != 1L || is.na(commands)) {
    stop("commands must be TRUE or FALSE.", call. = FALSE)
  }
  plan <- stack_manifest()[, c("package", "source", "version", "sha",
                               "repository", "required")]
  plan$action <- c("Install exact CRAN version", "Install pinned GitHub commit",
                   "Install pinned GitHub commit", "Install pinned GitHub commit")
  if (commands) {
    plan$command <- c(
      'remotes::install_version("fhirviews", version = "0.5.1", upgrade = "never")',
      paste0('remotes::install_github("f-slg/fhirbuild@', plan$sha[2L],
             '", upgrade = "never")'),
      paste0('remotes::install_github("f-slg/fhiretl@', plan$sha[3L],
             '", upgrade = "never")'),
      paste0('remotes::install_github("f-slg/fhircore@', plan$sha[4L],
             '", upgrade = "never")'))
  }
  plan
}
