#!/usr/bin/env bash
# R CMD check on Linux, on your own computer, with current R and R 4.1.
# GitHub Actions checks Windows and macOS only. Needs podman and git.
# Usage: tools/check-linux.sh [R version...]      (default: release 4.1.3)
# It checks the last commit, not uncommitted changes. Installed packages are
# kept in the podman volumes fhirstack-check-<version>; everything else is removed.
set -euo pipefail
root=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
[ $# -gt 0 ] || set -- release 4.1.3
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
git -C "$root" archive --prefix=fhirstack/ HEAD | tar x -C "$work"

cat > "$work/check.sh" <<'IN'
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive DOWNLOAD_STATIC_LIBV8=1 MAKEFLAGS=-j4
apt-get update -qq
apt-get install -y -qq --no-install-recommends libcurl4-openssl-dev libssl-dev >/dev/null
mkdir -p /tmp/w && cp -r /src/. /tmp/w && cd /tmp/w
R CMD build fhirstack
R CMD check --no-manual fhirstack_*.tar.gz
# The same rule as GitHub: a warning is a failure.
! grep -qE '^Status:.*(ERROR|WARNING)' fhirstack.Rcheck/00check.log
# The seven packages together, at their pinned versions, only with current R.
Rscript -e 'quit(status = getRversion() < "4.2")' || exit 0
Rscript - <<'R'
missing <- setdiff(c("remotes", "DBI", "RSQLite"), rownames(installed.packages()))
if (length(missing)) install.packages(missing, quiet = TRUE)
install.packages(Sys.glob("fhirstack_*.tar.gz"), repos = NULL, type = "source", quiet = TRUE)
for (command in fhirstack::stack_install_plan(commands = TRUE)$command) eval(parse(text = command))
R
Rscript fhirstack/tests/stack.R
Rscript - <<'R'
library(fhirstack)
stopifnot(stack_check()$full_stack_exact, stack_demo(run = TRUE)$status == "verified_synthetic")
# More than once: fhirsafe writes the lines in a random order.
for (i in 1:10) stopifnot(stack_verify_local(run = TRUE)$status == "verified_local")
cat("Seven packages together: OK\n")
R
IN

pids=()
for v in "$@"; do
  tag=$v; [ "$v" = release ] && tag=latest
  podman run --rm --cpus 4 --memory 4g -v "$work:/src:ro,z" \
    -v "fhirstack-check-$v:/lib-r" -e R_LIBS=/lib-r \
    "docker.io/rocker/r-ver:$tag" bash /src/check.sh > "$work/$v.log" 2>&1 &
  pids+=($!)
done
failed=0
i=0
for v in "$@"; do
  if wait "${pids[$i]}"; then result=OK; else result=FAILED; failed=1; fi
  echo "== R $v: $result"
  if [ $result = OK ]; then grep -E '^(Status|Seven|\* using R version)' "$work/$v.log"
  else tail -60 "$work/$v.log"; fi
  i=$((i + 1))
done
exit $failed
