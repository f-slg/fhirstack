#!/usr/bin/env bash
# Isolated GitHub-hosted runner only; no existing server or public endpoint.
set -euo pipefail
test "${GITHUB_ACTIONS:-}" = true
[[ "${GITHUB_RUN_ID:-}" =~ ^[0-9]+$ && "${GITHUB_RUN_ATTEMPT:-}" =~ ^[0-9]+$ ]]
marker="helios-syn-$GITHUB_RUN_ID-$GITHUB_RUN_ATTEMPT"
image="ghcr.io/heliossoftware/hfs@sha256:be1ffac94f9ff5aa185f195df7e1098ceb904371fc6e362ee54b13a49e654e4c"
source_sha="79dc71e5f0a647a252cb4159f97fb073f1f2edce"
work="$(mktemp -d)"
cid=""
cleanup() {
  local status=$?
  if [[ "$status" != 0 && -n "$cid" ]]; then
    docker logs --tail 30 "$cid" 2>&1 || true
  fi
  if [[ -n "$cid" ]]; then docker rm -fv "$cid" >/dev/null 2>&1 || true; fi
  rm -rf "$work"
}
trap cleanup EXIT
# Verify official exact source revision without executing external source code.
git init -q "$work/hfs-source"
git -C "$work/hfs-source" remote add origin https://github.com/HeliosSoftware/hfs.git
git -C "$work/hfs-source" -c credential.helper= fetch --depth=1 --filter=blob:none origin "$source_sha"
test "$(git -C "$work/hfs-source" rev-parse FETCH_HEAD)" = "$source_sha"
echo "Verified official HFS source revision $source_sha"
docker pull --platform linux/amd64 "$image"
docker image inspect "$image" >"$work/image.json"
image_id="$(python3 - "$work/image.json" "$image" "$source_sha" <<'PY'
import json,sys
x=json.load(open(sys.argv[1]))[0]
assert x["Os"]=="linux" and x["Architecture"]=="amd64"
assert sys.argv[2] in x["RepoDigests"], x.get("RepoDigests")
labels=x.get("Config",{}).get("Labels") or {}
revision=labels.get("org.opencontainers.image.revision")
if revision:
    assert revision in (sys.argv[3],sys.argv[3][:8])
print(x["Id"])
PY
)"
echo "Verified HFS image digest $image / engine image ID $image_id"
# No published port or external interface. Test client enters the exact
# container's private network namespace, then immediately drops privileges.
port=8080
base="http://127.0.0.1:$port"
cid="$(docker run -d --platform linux/amd64 --name "$marker-server" \
  --label "lab.marker=$marker" --network none --cap-drop ALL \
  --security-opt no-new-privileges --memory 3g --cpus 2 --pids-limit 256 \
  --tmpfs /data:rw,nosuid,nodev,uid=1000,gid=1000,size=128m \
  -e HFS_SERVER_HOST=127.0.0.1 -e HFS_SERVER_PORT=8080 \
  -e "HFS_BASE_URL=$base" -e HFS_DATABASE_URL=:memory: \
  -e HFS_STORAGE_BACKEND=sqlite -e HFS_DEFAULT_FHIR_VERSION=R4 \
  -e HFS_AUTH_ENABLED=false -e HFS_UI_ENABLED=false \
  -e HFS_SOF_ENABLED=true -e HFS_SOF_RUNNER_HEADER=true \
  -e HFS_MAX_BODY_SIZE=1048576 "$image")"
docker inspect "$cid" >"$work/container.json"
pid="$(python3 - "$work/container.json" "$cid" "$image" "$image_id" "$marker" "$base" <<'PY'
import json,sys
x=json.load(open(sys.argv[1]))[0]
cid,image,iid,marker,base=sys.argv[2:]
assert x["Id"]==cid and x["Image"]==iid and x["Config"]["Image"]==image
assert x["Config"]["Labels"]["lab.marker"]==marker
assert x["State"]["Running"] and not x["HostConfig"]["Privileged"]
assert all(m["Type"]!="bind" for m in x["Mounts"])
assert x["HostConfig"]["NetworkMode"]=="none",x["HostConfig"]["NetworkMode"]
assert not x["HostConfig"].get("PortBindings")
assert not any((x["NetworkSettings"].get("Ports") or {}).values())
assert "HFS_BASE_URL="+base in x["Config"]["Env"]
assert "HFS_SERVER_HOST=127.0.0.1" in x["Config"]["Env"]
assert "HFS_DATABASE_URL=:memory:" in x["Config"]["Env"]
assert x["State"]["Pid"]>0
print(x["State"]["Pid"])
PY
)"
host_ns="$(readlink /proc/self/ns/net)"
container_ns="$(sudo readlink "/proc/$pid/ns/net")"
test "$host_ns" != "$container_ns"
test "$(sudo nsenter --target "$pid" --net -- ip -o link show | awk -F': ' '{print $2}')" = "lo"
test -z "$(sudo nsenter --target "$pid" --net -- ip route show default)"
uid="$(id -u)"
gid="$(id -g)"
rscript="$(command -v Rscript)"
inside() {
  # Reverify exact PID/namespace before each request; fail closed if changed.
  test "$(docker inspect --format '{{.State.Pid}}' "$cid")" = "$pid" || return 1
  test "$(sudo readlink "/proc/$pid/ns/net")" = "$container_ns" || return 1
  sudo nsenter --target "$pid" --net -- setpriv --reuid "$uid" --regid "$gid" \
    --init-groups --no-new-privs -- env -i PATH="$PATH" HOME="$HOME" \
    R_LIBS_USER="$R_LIBS_USER" TZ=UTC LANG=C.UTF-8 \
    GITHUB_ACTIONS=true HFS_TEST_BASE="$base" HFS_TEST_MARKER="$marker" \
    NO_PROXY=127.0.0.1 no_proxy=127.0.0.1 "$@"
}
echo "Verified container ID $cid; PID $pid; isolated net namespace $container_ns; only lo; no published ports; exact loopback $base; marker $marker"
ready=0
for _ in $(seq 1 60); do
  if inside curl --noproxy '*' --silent --show-error --fail --max-time 3 \
      "$base/metadata" -o "$work/metadata.json" 2>/dev/null; then ready=1; break; fi
  sleep 2
done
test "$ready" = 1
python3 - "$work/metadata.json" <<'PY'
import json,sys
x=json.load(open(sys.argv[1]))
assert x["resourceType"]=="CapabilityStatement" and x["fhirVersion"]=="4.0.1"
s=x.get("software",{})
assert "helios" in s.get("name","").lower()
assert s.get("version")=="0.2.14",s
print("Verified runtime capability:",s.get("name"),s.get("version"),x["fhirVersion"])
PY
for path in "Patient/$marker-p1" "Patient/$marker-p2" "Observation/$marker-o1" "Observation/$marker-o2"; do
  status="$(inside curl --noproxy '*' --silent --show-error --max-time 5 \
    -o /dev/null -w '%{http_code}' "$base/$path")"
  test "$status" = 404
done
echo "Fresh synthetic marker verified absent before transaction."
# All endpoint paths in R are fixed relative paths to this exact loopback.
unset HTTP_PROXY HTTPS_PROXY ALL_PROXY http_proxy https_proxy all_proxy
export NO_PROXY=127.0.0.1 no_proxy=127.0.0.1
export HFS_TEST_BASE="$base" HFS_TEST_MARKER="$marker"
inside "$rscript" tools/helios/roundtrip.R
