"""Audit ordinary source archives, no native binaries, raw model packages,
credentials, hidden Git metadata or arbitrary nested archives. Inputs pinned
to already-public source repositories. No tar extraction."""
import csv,hashlib,pathlib,re,sys,tarfile,json,gzip,io
def sha(path):
    with path.open("rb") as f:return hashlib.file_digest(f,"sha256").hexdigest()
manifest=pathlib.Path("manifest.csv")
expected={"fhircdm":{"version":"0.1.0","sha":"a3f0baef216bf36b6a7c3b0fe7fce508536330e0"},"fhircore":{"version":"0.1.0","sha":"af19c2e66c9910ada47d05b273dc464cea5b518f"},"fhirbuild":{"version":"0.2.0","sha":"5daf912fe55df48e7f20b7c8cda103540d83495c"},"fhiretl":{"version":"0.2.0","sha":"c64693403fb1b0ef24b8477452f0848738b9a37e"},"fhirstack":{"version":"0.1.0","sha":"ff680e2f21cb4a786686018bcb8afc6644953da2"}}
def audit(path,pkg,version,commit):
    if expected[pkg]!={"version":version,"sha":commit}: raise ValueError("unexpected pin")
    if path.stat().st_size>25*1024**2: raise ValueError("source tar size")
    names=set();total=0;vignettes=[]
    with tarfile.open(path,"r:gz") as t:
        for m in t:
            p=pathlib.PurePosixPath(m.name)
            if p.is_absolute() or ".." in p.parts or "\\" in m.name or not(m.isfile() or m.isdir()) or p.parts[0]!=pkg or m.name in names:
                raise ValueError("unsafe tar member "+m.name)
            names.add(m.name)
            if len(names)>20000: raise ValueError("member bound")
            if any(x in {".git",".github",".env",".Renviron",".Rhistory",".ssh",".aws","secrets","credentials","__pycache__"} for x in p.parts):
                raise ValueError("forbidden member "+m.name)
            if re.search(r"(?:\.tgz|\.tar(?:\.gz)?|\.zip|\.jar|\.exe|\.dll|\.so|\.dylib|\.o|\.a|\.pem|\.key|\.p12|\.pfx)$",p.name,re.I):
                raise ValueError("forbidden archive/native/credential suffix "+m.name)
            if m.isfile():
                total+=m.size
                if m.size>25*1024**2 or total>120*1024**2: raise ValueError("expanded bound")
                with t.extractfile(m) as f:
                    head=f.read(16)
                if head.startswith((b"\x7fELF",b"MZ",b"\xca\xfe\xba\xbe",b"\xcf\xfa\xed\xfe",b"\xfe\xed\xfa\xcf")): raise ValueError("native binary magic "+m.name)
                if head.startswith(b"\x1f\x8b"): raise ValueError("unexpected nested gzip "+m.name)
                if p.name.endswith(".html") and "doc" in p.parts:vignettes.append(m.name)
    if f"{pkg}/DESCRIPTION" not in names or f"{pkg}/NAMESPACE" not in names: raise ValueError("missing package metadata")
    if vignettes: raise ValueError("unexpected built vignette HTML")
    row={"package":pkg,"version":version,"source_commit":commit,"filename":path.name,"bytes":path.stat().st_size,"sha256":sha(path),"members":len(names),"expanded_bytes":total,"vignette_html":len(vignettes)}
    print("SOURCE_TARBALL "+json.dumps(row,sort_keys=True),flush=True)
    with manifest.open("a",newline="") as f:
        w=csv.DictWriter(f,fieldnames=list(row))
        if f.tell()==0:w.writeheader()
        w.writerow(row)
if sys.argv[1]=="--verify-all":
    rows=list(csv.DictReader(manifest.open()))
    if len(rows)!=5 or set(r["package"] for r in rows)!=set(expected): raise ValueError("manifest set")
    if {p.name for p in pathlib.Path(".").iterdir()}!={r["filename"] for r in rows}|{"manifest.csv"}: raise ValueError("unexpected artifact contents")
    for r in rows:
        p=pathlib.Path(r["filename"])
        if int(r["bytes"])!=p.stat().st_size or r["sha256"]!=sha(p): raise ValueError("tarball changed")
    print("CLOSURE_ARTIFACT_AUDIT PASS: five source tarballs, no fhirviews, manifest only")
else:
    path,pkg,version,commit=sys.argv[1:]
    audit(pathlib.Path(path),pkg,version,commit)
