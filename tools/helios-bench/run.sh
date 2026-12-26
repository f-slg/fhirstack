#!/usr/bin/env bash
set -euo pipefail
test "${GITHUB_ACTIONS:-}" = true
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
archive="$work/hfs.tar.gz"
binary="$work/sof-cli"
sha="0d251b6af276f215e6fd56d83934b178d270d51aa016f22c9f0d52e355fd40d3"
size=954216824
url="https://github.com/HeliosSoftware/hfs/releases/download/v0.2.14/hfs-0.2.14-x86_64-unknown-linux-gnu.tar.gz"
test "$(uname -m)" = x86_64
test "$(df -Pk "$work" | awk 'NR==2 {print $4}')" -gt 3000000
echo "Official release asset: $size bytes, capped one download, sha256 $sha"
# One bounded official download; no retry or cache/artifact upload.
curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
  --max-redirs 4 --connect-timeout 20 --max-time 360 --max-filesize "$size" \
  --output "$archive" "$url"
test "$(stat -c %s "$archive")" = "$size"
echo "$sha  $archive" | sha256sum -c -
# Extract only the single regular sof-cli member, no general untar.
python3 - "$archive" "$binary" <<'PY'
import hashlib,os,shutil,sys,tarfile
archive,binary=sys.argv[1:]
found=0
total=0
entries=0
with tarfile.open(archive,mode="r|gz") as tar:
    for m in tar:
        total+=m.size
        entries+=1
        if total>8*1024**3 or entries>100000:
            raise ValueError("expanded archive limit")
        if m.name not in ("./sof-cli","sof-cli"):
            continue
        found+=1
        print(f"Selected archive member {m.name!r}, type={m.type!r}, bytes={m.size}",flush=True)
        assert found==1 and m.isfile() and 0<m.size<=1024**3, "must be one exact regular sof-cli binary within 1 GiB cap"
        with tar.extractfile(m) as source, open(binary,"xb") as target:
            shutil.copyfileobj(source,target,1024*1024)
        assert os.stat(binary).st_size==m.size
assert found==1
os.chmod(binary,0o700)
with open(binary,"rb") as source:
    print("Verified archive member: sof-cli binary sha256="+hashlib.file_digest(source,"sha256").hexdigest())
PY
rm -f "$archive"
test ! -e "$archive"
# Both native file→file engines run in the same fresh no-egress namespace.
# Network isolation covers both benchmark processes; privilege is dropped.
rscript="$(command -v Rscript)"
sudo unshare --net -- setpriv --reuid "$(id -u)" --regid "$(id -g)" \
  --init-groups --no-new-privs -- env -i PATH="$PATH" HOME="$HOME" \
  R_LIBS_USER="$R_LIBS_USER" TZ=UTC LANG=C.UTF-8 \
  OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 RAYON_NUM_THREADS=1 \
  python3 tools/helios-bench/benchmark.py "$binary" "$rscript" "$work"
