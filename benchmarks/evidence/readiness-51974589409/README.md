# Observed candidate environment evidence

[Verified workflow run 51974589409](https://github.com/f-slg/fhirstack/actions/runs/51974589409)
on exact readiness head `3b88ddf2cbc8f46b7661499d64bfb7fd8ddce7cd`,
December 26, 2026. Both jobs concluded SUCCESS. These are the JSON documents
emitted by that run, captured verbatim (newline added) from job logs. Package
source metadata and renv cache keys are not source/binary artifact hashes.

| Lane | Job | Hard dependency closure | renv validated records | Scoped restore |
|---|---:|---:|---:|---|
| A | 160696944572 | 37 | 31 | PASS, fhircore + digest + jsonlite |
| B | 160696944245 | 27 | 21 | PASS, fhircore + digest + jsonlite |

Both used R 4.6.2, standard Ubuntu 26.04 GitHub-hosted VM image
20261214.36.1 (x86_64). GCC/G++/gfortran 15.2.0, C++20, BLAS/LAPACK
configuration recorded. Each lane retains its own exact package SHAs,
and restored the differing exact core candidates into new temporary
libraries and passed an R4 identity smoke test. No full lane restore,
container digest, complete SBOM, independently verified binary/source
hashes or bit-for-bit reproducibility claim. The public model hashes
record prior observed archives; this gate did not download model archives.

The lockfiles come from actual renv snapshot records of installed roots,
not an assumed version resolution. They record the dependencies observed
in this specific run, including the exact earlier fhirstack candidate
matrix commit. The separate experimental branch does not change the
stable manifest, default branch, or release.
