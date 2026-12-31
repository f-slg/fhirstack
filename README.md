# fhirstack <img src="man/figures/logo.png" align="right" height="120" alt="fhirstack hexagonal logo" />

**Says which versions of the FHIR packages for R were tested together, checks the ones you have installed, and tests them with fictitious data.**

[Español](README.es.md) · [Security](SECURITY.md) · [News](NEWS.md) · [Roadmap](ROADMAP.md) · [Technical evidence](docs/EVIDENCE.md) · [MIT license](LICENSE.md)

> **Development version 0.0.0.9000; not on CRAN.** Use only fictitious data. It is
> not a FHIR® server, a clinical validator or an automatic installer: it shows
> you the installation commands and you decide whether to run them.

## Contents

- [What problem it solves](#what-problem-it-solves)
- [Basic concepts](#basic-concepts)
- [The seven packages](#the-seven-packages)
- [Installation](#installation)
- [First steps](#first-steps)
- [How to read the version diagnosis](#how-to-read-the-version-diagnosis)
- [Complete walkthrough](#complete-walkthrough)
- [Function reference](#function-reference)
- [Input and output formats](#input-and-output-formats)
- [Common errors](#common-errors)
- [Frequently asked questions](#frequently-asked-questions)
- [Security, privacy and limits](#security-privacy-and-limits)
- [Status and evidence](#status-and-evidence)
- [Development, citation and license](#development-citation-and-license)

## What problem it solves

Imagine buying the parts of a piece of furniture separately. Each part is fine,
but you need to know which screw goes with which board. The same happens with
seven packages in development: each one changes at its own pace, and several
different revisions can carry the same version number.

fhirstack answers four questions:

1. **Which versions were tested together?** It keeps them in a list, the manifest.
2. **What do I have installed?** It compares your computer with that list.
3. **Which commands do I need?** It writes them for you to review. It does not run them.
4. **Do they work together on my computer?** It runs a small test with fictitious data.

| Use it to | Do not use it to |
|---|---|
| Install a tested, repeatable set | Process your own data: the tests do not accept them |
| Find out why something fails on one computer and not on another | Prove that a system is secure or clinically valid |
| Record the exact versions behind an analysis | Update packages automatically |

If you need only one of the packages, you do not have to install fhirstack.

## Basic concepts

| Term | What it means here |
|---|---|
| **FHIR R4** | An HL7 standard for exchanging health data. R4 is one of its versions |
| **Resource** | A record in JSON: a patient (`Patient`), a visit (`Encounter`), a measurement (`Observation`) |
| **NDJSON** | A text file with one JSON resource on each line |
| **ViewDefinition** | A recipe in JSON that says which columns to take from the resources |
| **Commit** | An exact revision of the code on GitHub. Its name is a 40-character code, also called SHA |
| **Pinning a version** | Asking for a specific commit, so that everyone installs the same code |
| **Manifest** | The list of packages, versions and commits tested together |
| **R library** | The folder where R installs packages. You can have several |
| **OMOP CDM** | A common table model for health research |
| **Checkpoint** | The record of the last completed load. It allows repeating it without duplicating data |
| **Rollback** | Going back to the previous state when a load fails |

## The seven packages

| Package | What it does | In the manifest |
|---|---|---|
| [fhirviews](https://github.com/f-slg/fhirviews) | Reads FHIR resources and turns them into tables | Required |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Builds FHIR resources from tables | Required |
| [fhiretl](https://github.com/f-slg/fhiretl) | Loads the results into SQLite without leaving partial loads | Required |
| [fhircore](https://github.com/f-slg/fhircore) | Shared rules on versions, identities and references | Optional |
| [fhirsafe](https://github.com/f-slg/fhirsafe) | Pseudonymizes and measures the risk. Not yet for real data | Optional |
| [fhircdm](https://github.com/f-slg/fhircdm) | Previews of OMOP tables | Optional |
| **fhirstack** | Diagnoses the versions and tests the set | It does not include itself |

"Required" means that `stack_demo()` needs it. `stack_verify_local()` uses them all.

```mermaid
flowchart LR
    B["fhirbuild: build"] --> N["NDJSON resources"]
    N --> F["fhirsafe: pseudonymize"]
    N --> O["fhircdm: OMOP test tables"]
    F --> E["fhiretl: load"]
    V["fhirviews: read and query"] --> E
    E --> Q["SQLite in memory"]
    C["fhircore: identities"] -.-> N
    S["fhirstack: versions and test"] -.-> B
    S -.-> E
```

## Installation

You need **R 4.1.0 or later**. fhirstack does not force you to install any other
package. The tests need the six packages of the family, `DBI` and `RSQLite`.

### Step 1. Prepare a separate library

This way you do not change the packages you already use:

```r
library_folder <- file.path(path.expand("~"), "R", "fhir-seven-packages")
dir.create(library_folder, recursive = TRUE)
.libPaths(c(library_folder, .libPaths()))
install.packages(c("remotes", "DBI", "RSQLite"))
```

`.libPaths()` lasts only for that session. In each new session, repeat the line
before loading the packages.

### Step 2. Install fhirstack at its exact revision

```r
remotes::install_github("f-slg/fhirstack@c203025aac6ab2d2ba5d246a8e3e4d74382c2280",
                        upgrade = "never")
```

Give the commit. On 31 December 2026 the `main` branch was older: it did not have
`stack_verify_local()` and it pinned other commits.

### Step 3. Look at the plan for the other six

```r
library(fhirstack)
plan <- stack_install_plan(commands = TRUE)
writeLines(plan$command)
#> remotes::install_version("fhirviews", version = "0.5.1", upgrade = "never")
#> remotes::install_github("f-slg/fhirbuild@688adcf3f4b74baa3fc916af83cb3159dd541e90", upgrade = "never")
#> remotes::install_github("f-slg/fhiretl@499b11e233c09a21c13efea2b0cfe63a7caff3c9", upgrade = "never")
#> remotes::install_github("f-slg/fhircore@c3bb58d919b33a1e81cce231716aa91d72364b65", upgrade = "never")
#> remotes::install_github("f-slg/fhirsafe@4be6c083b078629d7af7fabc54b183741c96a78d", upgrade = "never")
#> remotes::install_github("f-slg/fhircdm@5f1212e9e067aae4b076e709cfcd60110ee93aad", upgrade = "never")
```

| Package | Version | Pinned commit |
|---|---|---|
| fhirviews | 0.5.1 (CRAN) | None: it is the oldest tested version |
| fhirbuild | 0.1.0.9000 | [`688adcf3f4b74baa3fc916af83cb3159dd541e90`](https://github.com/f-slg/fhirbuild/tree/688adcf3f4b74baa3fc916af83cb3159dd541e90) |
| fhiretl | 0.0.0.9000 | [`499b11e233c09a21c13efea2b0cfe63a7caff3c9`](https://github.com/f-slg/fhiretl/tree/499b11e233c09a21c13efea2b0cfe63a7caff3c9) |
| fhircore | 0.0.0.9000 | [`c3bb58d919b33a1e81cce231716aa91d72364b65`](https://github.com/f-slg/fhircore/tree/c3bb58d919b33a1e81cce231716aa91d72364b65) |
| fhirsafe | 0.1.0.9000 | [`4be6c083b078629d7af7fabc54b183741c96a78d`](https://github.com/f-slg/fhirsafe/tree/4be6c083b078629d7af7fabc54b183741c96a78d) |
| fhircdm | 0.0.1.9000 | [`5f1212e9e067aae4b076e709cfcd60110ee93aad`](https://github.com/f-slg/fhircdm/tree/5f1212e9e067aae4b076e709cfcd60110ee93aad) |

### Step 4. Install the six

Copy the six commands one by one. Or, after reading them, run them in order:

```r
for (command in plan$command) eval(parse(text = command))
```

Keep the order: fhirbuild and fhiretl need fhirviews.

| System | What may be needed |
|---|---|
| **Windows and macOS** | CRAN usually offers the dependencies with C or C++ code (`V8`, `RSQLite`, `openssl`) already compiled. The seven packages have no code to compile |
| **Linux** | If those dependencies are compiled on your computer, on Debian and Ubuntu they usually need `libcurl4-openssl-dev`, `libssl-dev` and `libnode-dev` |

### Step 5. Check the result

Restart R, repeat `.libPaths()` and run:

```r
library(fhirstack)
state <- stack_check()
state$full_stack_exact
#> [1] TRUE
```

`TRUE` means that the six packages declare the version and commit in the
manifest. With `FALSE`, follow [how to read the diagnosis](#how-to-read-the-version-diagnosis).

## First steps

These functions install nothing, do not use the internet and do not load the other packages:

```r
library(fhirstack)
manifest <- stack_manifest()
manifest[, c("package", "version", "required")]
#>     package    version required
#> 1 fhirviews      0.5.1     TRUE
#> 2 fhirbuild 0.1.0.9000     TRUE
#> 3   fhiretl 0.0.0.9000     TRUE
#> 4  fhircore 0.0.0.9000    FALSE
#> 5  fhirsafe 0.1.0.9000    FALSE
#> 6   fhircdm 0.0.1.9000    FALSE
```

```r
stack_status()[, c("package", "installed_version", "status", "ready")]
#>     package installed_version        status ready
#> 1 fhirviews             0.5.1 exact_version  TRUE
#> 2 fhirbuild        0.1.0.9000  exact_commit  TRUE
#> 3   fhiretl        0.0.0.9000  exact_commit  TRUE
#> 4  fhircore        0.0.0.9000  exact_commit  TRUE
#> 5  fhirsafe        0.1.0.9000  exact_commit  TRUE
#> 6   fhircdm        0.0.1.9000  exact_commit  TRUE
```

This is the output with the six packages installed as in the previous section.
Without them you will see `missing`.

## How to read the version diagnosis

`stack_status()` gives one row per package. Read `status` first and then `action`:

| `status` | What it means | `ready` | What to do |
|---|---|---|---|
| `exact_version` | fhirviews has version 0.5.1 | `TRUE` | Nothing |
| `exact_commit` | A GitHub package declares the pinned version, repository and commit | `TRUE` | Nothing |
| `newer_version` | fhirviews is later than 0.5.1 | `TRUE` | It serves, but it does not repeat the tested set exactly |
| `missing` | It was not found in the libraries searched. It also appears when R cannot recognise its `DESCRIPTION` | `FALSE` | Install it with the plan or check `.libPaths()`. If the folder exists, reinstall the package |
| `version_mismatch` | The version number is another one | `FALSE` | Install the version in the plan |
| `commit_mismatch` | The version matches, but the commit or the repository does not | `FALSE` | Install the commit in the plan |
| `unverified_commit` | The version matches, but there is no record of which commit it came from | `FALSE` | Normal if you installed from a local folder. Reinstall from GitHub if you need to confirm it |
| `invalid_metadata` | R finds the package, but its `DESCRIPTION` is inconsistent, for example with an impossible version number | `FALSE` | Reinstall the package |

Only fhirviews accepts later versions. A GitHub package newer than the pinned
one appears as `version_mismatch` or `commit_mismatch`.

### Practise with a make-believe library

This example creates `DESCRIPTION` files in a temporary folder. It installs nothing:

```r
fake <- tempfile("library-")
dir.create(fake)
put <- function(package, version, commit = NULL) {
  dir.create(file.path(fake, package), showWarnings = FALSE)
  writeLines(c(paste("Package:", package), paste("Version:", version),
               if (length(commit)) c("RemoteUsername: f-slg", paste("RemoteRepo:", package),
                                     paste("RemoteSha:", commit))),
             file.path(fake, package, "DESCRIPTION"))
}
sha <- setNames(manifest$sha, manifest$package)

put("fhirviews", "0.6.0")                                # later than the tested one
put("fhirbuild", "0.1.0.9000", sha[["fhirbuild"]])       # exact
put("fhiretl", "0.0.0.9000")                             # installed from a folder
put("fhircore", "0.0.0.9000", strrep("0", 40))           # another commit
put("fhirsafe", "9.0.0", sha[["fhirsafe"]])              # another version
                                                         # fhircdm is not there
practice <- stack_status(fake)
practice[, c("package", "installed_version", "status", "ready")]
#>     package installed_version            status ready
#> 1 fhirviews             0.6.0     newer_version  TRUE
#> 2 fhirbuild        0.1.0.9000      exact_commit  TRUE
#> 3   fhiretl        0.0.0.9000 unverified_commit FALSE
#> 4  fhircore        0.0.0.9000   commit_mismatch FALSE
#> 5  fhirsafe             9.0.0  version_mismatch FALSE
#> 6   fhircdm              <NA>           missing FALSE
practice$action[practice$package == "fhiretl"]
#> [1] "Reinstall the pinned GitHub commit with recorded remote metadata."

put("fhircdm", "999999999999999.1")                      # impossible version number
stack_status(fake)$status[6]
#> [1] "invalid_metadata"
put("fhircdm", "no-version")                             # R does not even recognise it
stack_status(fake)$status[6]
#> [1] "missing"
```

`stack_check()` summarises the table in four answers:

| Element | Question it answers |
|---|---|
| `baseline_ready` | Are the three required packages ready? |
| `full_stack_ready` | Are the six ready? |
| `baseline_exact` | Are the three required packages exactly those in the manifest? |
| `full_stack_exact` | Are the six exactly those in the manifest? |

```r
put("fhiretl", "0.0.0.9000", sha[["fhiretl"]])           # fhiretl is corrected
r <- stack_check(fake)
unlist(r[c("baseline_ready", "full_stack_ready", "baseline_exact", "full_stack_exact")])
#>   baseline_ready full_stack_ready   baseline_exact full_stack_exact 
#>             TRUE            FALSE            FALSE            FALSE
unlink(fake, recursive = TRUE)
```

The three required packages are ready (`baseline_ready`), but they are not exact
because fhirviews is later. To repeat a result, require `*_exact`. To work,
`*_ready` may be enough.

The diagnosis reads what each package **declares**. It does not verify its content cryptographically.

## Complete walkthrough

### Step 1. The demonstration with three packages

`stack_demo()` without arguments only says what it would do:

```r
stack_demo()$stages
#> [1] "Construct two synthetic Patient resources"      
#> [2] "Check resource identity graph"                  
#> [3] "Write temporary NDJSON"                         
#> [4] "Project a ViewDefinition into in-memory SQLite" 
#> [5] "Verify committed snapshot and idempotent repeat"
```

With `run = TRUE` it does it. It requires `baseline_ready` to be `TRUE`:

```r
demo <- stack_demo(run = TRUE)
demo[c("status", "first", "repeated", "rows", "remote_writes")]
#> $status
#> [1] "verified_synthetic"
#> 
#> $first
#> [1] "committed"
#> 
#> $repeated
#> [1] "unchanged"
#> 
#> $rows
#>              id
#> 1 stack-demo-p1
#> 2 stack-demo-p2
#> 
#> $remote_writes
#> [1] FALSE
```

What happened:

1. fhirbuild created two fictitious patients and saved them in a temporary NDJSON.
2. fhiretl and fhirviews took the `id` column and loaded it into SQLite in memory.
3. The first load was saved (`committed`). The second, identical one changed nothing (`unchanged`).
4. At the end the file was deleted and the database closed.

```r
demo$checkpoint[c("table", "resources", "rows", "fhirviews_version", "fhiretl_version")]
#> $table
#> [1] "patients"
#> 
#> $resources
#> [1] 2
#> 
#> $rows
#> [1] 2
#> 
#> $fhirviews_version
#> [1] "0.5.1"
#> 
#> $fhiretl_version
#> [1] "0.0.0.9000"
```

`checkpoint` is the record of the load. It also keeps SHA-256 fingerprints of the
data and the view, the time zone and the time.

### Step 2. The test with the seven packages

First, the plan:

```r
local_plan <- stack_verify_local()
local_plan$prerequisites
#> [1] "fhirviews" "fhirbuild" "fhiretl"   "fhircore"  "fhirsafe"  "fhircdm"   "DBI"      
#> [8] "RSQLite"
local_plan$stages
#> [1] "Build a linked synthetic Patient, Encounter and Observation"       
#> [2] "Compare resource identities and references after NDJSON round-trip"
#> [3] "Check three related synthetic OMOP table previews"                 
#> [4] "Pseudonymize resources and check the same links in SQLite"         
#> [5] "Verify replay and rollback after a checkpoint write failure"       
#> [6] "Retry the changed measurement and reject malformed input"
```

Then, the test. It takes a few seconds and does not need the internet:

```r
result <- stack_verify_local(run = TRUE)
result$status
#> [1] "verified_local"
result$resources
#> [1] 3
result$references
#> [1] 3
result$cdm_rows
#>           PERSON VISIT_OCCURRENCE      MEASUREMENT 
#>                1                1                1
str(result$sqlite)
#> List of 5
#>  $ first         : chr "committed"
#>  $ repeated      : chr "unchanged"
#>  $ rows          : int 1
#>  $ rollback      : logi TRUE
#>  $ input_rejected: logi TRUE
```

| Result | What was checked |
|---|---|
| `resources = 3`, `references = 3` | One patient, one visit and one observation, with three links that survive writing and reading the NDJSON |
| `cdm_rows` | fhircdm gives one row in each of three OMOP test tables, with matching keys |
| `sqlite$first` | The resources, already pseudonymized by fhirsafe, are loaded with the value 12 |
| `sqlite$repeated` | Repeating the load neither duplicates nor changes anything |
| `sqlite$rollback` | A failure is forced when changing 12 to 13. The database keeps the 12. Without the failure, the 13 is saved |
| `sqlite$input_rejected` | A damaged line of JSON is rejected and the 13 stays intact |

### Step 3. Put both results together

`verified_local` says that those operations work. It does not say that the
versions are the pinned ones. That is in `metadata`:

```r
result$metadata$full_stack_exact
#> [1] TRUE
result$metadata$status[, c("package", "installed_version", "status")]
#>     package installed_version        status
#> 1 fhirviews             0.5.1 exact_version
#> 2 fhirbuild        0.1.0.9000  exact_commit
#> 3   fhiretl        0.0.0.9000  exact_commit
#> 4  fhircore        0.0.0.9000  exact_commit
#> 5  fhirsafe        0.1.0.9000  exact_commit
#> 6   fhircdm        0.0.1.9000  exact_commit
```

| Local test | `full_stack_exact` | Reading |
|---|---|---|
| Passes | `TRUE` | It works and declares the pinned set |
| Passes | `FALSE` | It works, but with other versions or without a recorded commit |
| Fails | `TRUE` | Check the system and the dependencies. Report the error |
| Fails | `FALSE` | First install the versions in the plan |

## Function reference

The package exports six functions.

| Function | What it is for | Does it change anything on your computer? |
|---|---|---|
| [`stack_manifest()`](#stack_manifest) | Shows the tested set | No |
| [`stack_status()`](#stack_status) | Compares what is installed, package by package | No |
| [`stack_check()`](#stack_check) | Summarises whether the set is ready | No |
| [`stack_install_plan()`](#stack_install_plan) | Writes the installation commands | It does not run them |
| [`stack_demo()`](#stack_demo) | Tests three packages with two fictitious patients | With `run = TRUE`, a temporary file that is deleted |
| [`stack_verify_local()`](#stack_verify_local) | Tests the seven with three fictitious resources | With `run = TRUE`, temporary files that are deleted |

### stack_manifest()

No arguments. It returns a table of six rows:

| Column | Content |
|---|---|
| `package`, `role` | Name and role of the package |
| `source` | `cran` or `github` |
| `version` | Tested version. For fhirviews, the oldest one tested |
| `sha` | Pinned commit. `NA` for fhirviews |
| `repository` | GitHub address |
| `required` | `TRUE` for those that `stack_demo()` needs |

```r
manifest[manifest$package == "fhirbuild", c("role", "source", "sha")]
#>                               role source                                      sha
#> 2 Resource construction and graphs github 688adcf3f4b74baa3fc916af83cb3159dd541e90
```

### stack_status()

| Argument | What it accepts | Default |
|---|---|---|
| `lib.loc` | R library folders, in search order | `.libPaths()` |

It returns one row per package with `package`, `required`, `source`,
`target_version`, `target_sha`, `installed_version`, `installed_sha`, `status`,
`ready` and `action`. It only reads `DESCRIPTION` files.

```r
stack_status(tempdir())$status       # a folder without packages
#> [1] "missing" "missing" "missing" "missing" "missing" "missing"
```

### stack_check()

| Argument | What it accepts | Default |
|---|---|---|
| `lib.loc` | R library folders | `.libPaths()` |
| `strict` | `TRUE` stops with an error when a required package is not ready | `FALSE` |

It returns a list with `baseline_ready`, `full_stack_ready`, `profile`, `status`
(the table), `baseline_exact` and `full_stack_exact`. Use `strict = TRUE` at the
start of a script so as not to go on with an incorrect set:

```r
invisible(stack_check(strict = TRUE))          # says nothing: everything is ready
tryCatch(stack_check(tempdir(), strict = TRUE),
         error = function(e) writeLines(strwrap(conditionMessage(e), 80)))
#> Baseline not ready: fhirviews, fhirbuild, fhiretl - inspect stack_status() and
#> stack_install_plan().
```

`strict` looks at `baseline_ready`, not at exactness. To require that:

```r
stopifnot(stack_check()$full_stack_exact)
```

### stack_install_plan()

| Argument | What it accepts | Default |
|---|---|---|
| `commands` | `TRUE` adds the column `command` with the command as text | `FALSE` |

It returns a table with `package`, `source`, `version`, `sha`, `repository`,
`required` and `action`. **It never runs the commands.**

```r
stack_install_plan()[, c("package", "action")]
#>     package                       action
#> 1 fhirviews   Install exact CRAN version
#> 2 fhirbuild Install pinned GitHub commit
#> 3   fhiretl Install pinned GitHub commit
#> 4  fhircore Install pinned GitHub commit
#> 5  fhirsafe Install pinned GitHub commit
#> 6   fhircdm Install pinned GitHub commit
```

### stack_demo()

| Argument | What it accepts | Default |
|---|---|---|
| `run` | `FALSE` returns the plan; `TRUE` runs the test | `FALSE` |

It needs fhirviews, fhirbuild, fhiretl, `DBI` and `RSQLite`. It **requires** the
pinned commits of fhirbuild and fhiretl. An installation from a local folder does
not serve: use `stack_verify_local()`.

When run, it returns `status` (`"verified_synthetic"`), `first`, `repeated`,
`rows`, `checkpoint` and `remote_writes`. If something does not match, it stops with an error.

### stack_verify_local()

| Argument | What it accepts | Default |
|---|---|---|
| `run` | `FALSE` returns the plan; `TRUE` runs the test | `FALSE` |

It needs the six packages, `DBI` and `RSQLite`. It **does not require** the pinned
commits: it reports them in `metadata`. It does not accept your data.

When run, it returns `status` (`"verified_local"`), `resources`, `references`,
`cdm_rows`, `sqlite`, `metadata` and `remote_writes`. It does not include the key or the pseudonyms.

| | `stack_demo()` | `stack_verify_local()` |
|---|---|---|
| Packages of the family | fhirstack and the 3 required ones | All 7 |
| Fictitious resources | 2 patients | 1 patient, 1 visit, 1 observation |
| Requires pinned commits | Yes | No, it reports them |
| Tests links, pseudonyms and OMOP | No | Yes |
| Tests a failure in the middle of a load | No | Yes |

## Input and output formats

fhirstack does not take files of yours. Its results are R tables and lists. You
can save the diagnosis next to an analysis:

```r
file <- tempfile(fileext = ".csv")
write.csv(stack_status()[, c("package", "installed_version", "installed_sha", "status")],
          file, row.names = FALSE)
cat(readLines(file), sep = "\n")
#> "package","installed_version","installed_sha","status"
#> "fhirviews","0.5.1",NA,"exact_version"
#> "fhirbuild","0.1.0.9000","688adcf3f4b74baa3fc916af83cb3159dd541e90","exact_commit"
#> "fhiretl","0.0.0.9000","499b11e233c09a21c13efea2b0cfe63a7caff3c9","exact_commit"
#> "fhircore","0.0.0.9000","c3bb58d919b33a1e81cce231716aa91d72364b65","exact_commit"
#> "fhirsafe","0.1.0.9000","4be6c083b078629d7af7fabc54b183741c96a78d","exact_commit"
#> "fhircdm","0.0.1.9000","5f1212e9e067aae4b076e709cfcd60110ee93aad","exact_commit"
unlink(file)
```

The view that `stack_demo()` uses is a file in the package:

```r
cat(readLines(system.file("extdata", "patient-id-view.json", package = "fhirstack")), sep = "\n")
#> {
#>   "resourceType": "ViewDefinition",
#>   "name": "fhirstack_synthetic_patient_ids",
#>   "status": "active",
#>   "resource": "Patient",
#>   "select": [
#>     {"column":[{"name":"id","path":"getResourceKey()","type":"id"}]}
#>   ]
#> }
```

## Common errors

| Message | Cause | Solution |
|---|---|---|
| `Baseline not ready: fhirbuild, fhiretl - inspect stack_status() and stack_install_plan().` | Those packages are missing, have another commit or were installed from a folder | Look at the `action` column of `stack_status()`. If they are local installations, use `stack_verify_local()` |
| `Missing local packages: fhircore, DBI` (with the names that are missing) | The test cannot find them | Install them and check `.libPaths()` |
| `Restart R with the selected library before running the example.` | You had already loaded a copy of a package from another library | Restart R, set `.libPaths()` first and do not load other packages before |
| `run must be TRUE or FALSE.` | `run` received something else, such as `1` or `NA` | Use `TRUE` or `FALSE` |
| `strict must be TRUE or FALSE.` | The same in `stack_check()` | Use `TRUE` or `FALSE` |
| `commands must be TRUE or FALSE.` | The same in `stack_install_plan()` | Use `TRUE` or `FALSE` |
| `lib.loc must be a nonempty character vector of library directories.` | `lib.loc` is empty or is not text | Pass one or more folders |

If `stack_verify_local(run = TRUE)` stops with a message that ends in
`is not TRUE` or `are not all TRUE`, an internal check was not met. Copy the message and the table from
`stack_status()` into an [issue](https://github.com/f-slg/fhirstack/issues).

## Frequently asked questions

**Does it install the packages for me?** No. It writes the commands and you run them.

**I installed from a folder and I get `unverified_commit`. Is it wrong?** Not necessarily. R does not
record the commit in that case. `stack_verify_local()` still works.

**Why does fhirviews accept later versions and the others do not?** It is on CRAN with numbered
versions. In the others, several different revisions share the same number, so only the commit
tells them apart.

**What is the difference between `ready` and `exact`?** `ready` accepts a later fhirviews. `exact` does not.

**Why is fhirstack not in its own table?** The manifest lists the other six.
See its version with `packageVersion("fhirstack")`.

**Does it use the internet?** The six functions do not. The commands in the plan do, when you run them.

**Can I test my own files?** Not with this package. Use fhirviews and fhiretl, and only with fictitious data.

**If the test passes, can I use it in a hospital?** No. It tests three fictitious resources on one computer.

## Security, privacy and limits

- The tests use fictitious identifiers, temporary files and a database in memory.
- `verified_local` and `verified_synthetic` cover only the operations described here.
- The diagnosis reads what each package declares. An altered package could declare the right commit.
- The manifest does not pin the versions of `V8`, `RSQLite`, `jsonlite` or other CRAN dependencies.
- The OMOP tables are previews with an invented vocabulary, not a complete database.
- fhirsafe has [known failures](https://github.com/f-slg/fhirsafe#readme). This test neither detects them nor proves anonymity.
- It does not validate FHIR profiles, terminology or clinical meaning. There is no certification or endorsement by HL7, OHDSI or any other institution.

Do not post patient data, credentials or databases in issues. To report a vulnerability, follow
[SECURITY.md](SECURITY.md).

## Status and evidence

| | |
|---|---|
| Version | 0.0.0.9000, in development |
| CRAN | Not there |
| Profile | `development-r4-baseline` (FHIR R4) |
| Date of the pinned commits | 30 December 2026 |
| Use with real data | Not recommended |

[docs/EVIDENCE.md](docs/EVIDENCE.md) keeps the earlier tests: proposed and frozen versions, CI runs,
commits on other branches, timings, external validators and unfavourable results. Many of the
functions it cites (`stack_release_*`, `stack_partition_preview()`) **do not exist on this branch**.

## Development, citation and license

Clone the repository and, from the folder that contains it, run:

```sh
R CMD build fhirstack
R CMD check --no-manual fhirstack_0.0.0.9000.tar.gz
```

The normal tests do not need the other packages. To include the integration ones, install the six and
set `FHIRSTACK_RUN_INTEGRATION=true` (uses `stack_demo()`) and `FHIRSTACK_VERIFY_LOCAL=true` (uses
`stack_verify_local()`).

There is also a broad, optional test. It needs the development revision of
[fhirviews `2772092f`](https://github.com/f-slg/fhirviews/tree/2772092fa8e075ea5b456e88db337bd081710aec),
the pinned commits and its example file. From the fhirstack folder:

```sh
Rscript --vanilla data-raw/verify-r4-snapshots.R ../fhirviews/tests/testthat/ejemplos-r4.ndjson.gz
```

```text
139 normalized examples and 8 synthetic resources.
147 rows across 143 independent SQLite tables. All replays unchanged.
```

Each table has its own transaction. The test covers identities and versions, not clinical validity.

To contribute, read [CONTRIBUTING.md](CONTRIBUTING.md). To cite it, use `citation("fhirstack")` and
state the commit and the year. Author: Ronald Fabricio Salas Guerrero · [ORCID](https://orcid.org/0000-0001-5077-1522).

Original package code: [MIT](LICENSE.md). HL7® and FHIR® are registered trademarks of Health Level Seven
International. Independent work; name authorization and applicable third-party rights remain release prerequisites.
