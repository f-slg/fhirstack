"""Same local NDJSON→CSV operation; equality first, fresh native processes."""
import csv
from decimal import Decimal
import hashlib
import json
import os
import pathlib
import platform
import statistics
import subprocess
import sys

HEADER=["id","subject_reference","quantity"]
SCALES=(1000,10000)
CHUNK=1000
REPETITIONS=3

def sha(path):
    with path.open("rb") as source:
        return hashlib.file_digest(source,"sha256").hexdigest()

def fixture(work,n):
    path=work/f"mixed-{n}.ndjson"
    expected={}
    with path.open("x",encoding="utf-8",newline="\n") as out:
        for i in range(1,n+1):
            pid=f"syn-p{i:05d}"
            oid=f"syn-o{i:05d}"
            # Exact binary-representable eighths. Every input has three
            # decimal places; canonical decimal equality is separate from
            # exact output CSV spelling.
            q=f"{i//8}.{(i%8)*125:03d}"
            p={"resourceType":"Patient","id":pid,"gender":"unknown","active":True}
            o={"resourceType":"Observation","id":oid,"status":"final",
               "code":{"text":"Synthetic local benchmark"},
               "subject":{"reference":f"Patient/{pid}"},
               "valueQuantity":{"value":"__DECIMAL__","unit":"1",
                                "system":"http://unitsofmeasure.org","code":"1"}}
            out.write(json.dumps(p,separators=(",",":"))+"\n")
            wire=json.dumps(o,separators=(",",":")).replace('"__DECIMAL__"',q)
            out.write(wire+"\n")
            expected[oid]=(f"Patient/{pid}",Decimal(q))
    print(f"Fixture pairs={n} documents={2*n} input_bytes={path.stat().st_size} sha256={sha(path)}",flush=True)
    return path,expected

def canonical(path,expected):
    value={}
    lexical={}
    with path.open(encoding="utf-8",newline="") as source:
        reader=csv.DictReader(source)
        if reader.fieldnames != HEADER:
            raise ValueError("unexpected output CSV columns")
        for row in reader:
            if None in row or set(row)!=set(HEADER) or any(v is None for v in row.values()):
                raise ValueError("invalid output CSV row")
            ident=row["id"]
            if ident in value or ident not in expected:
                raise ValueError("duplicate or unknown synthetic id")
            ref=row["subject_reference"]
            dec=Decimal(row["quantity"])
            if not dec.is_finite() or (ref,dec)!=expected[ident]:
                raise ValueError("canonical resource reference or decimal mismatch")
            # CSV is text. Preserve raw token and compare decimal values
            # separately rather than implying exact lexical equality.
            value[ident]=(ref,dec)
            lexical[ident]=row["quantity"]
    if len(value)!=len(expected) or set(value)!=set(expected):
        raise ValueError("missing synthetic rows")
    wire=json.dumps([[ident,value[ident][0],format(value[ident][1].normalize(),"f")]
                     for ident in sorted(value)],
                    ensure_ascii=False,separators=(",",":")).encode()
    return hashlib.sha256(wire).hexdigest(),lexical

def commands(binary,rscript,view,source,output,engine):
    if engine=="fhirviews":
        return [rscript,"tools/helios-bench/project.R",str(view),str(source),str(output)]
    return [binary,"--view",str(view),"--bundle",str(source),"--format","csv",
            "--output",str(output),"--fhir-version","R4","--chunk-size",str(CHUNK),
            "--threads","1"]

def run(binary,rscript,work,view,source,n,engine,rep,expected,timed):
    label=f"{engine}-{n}-{rep}"
    output=work/(label+".csv")
    timing=work/(label+".timing")
    cmd=commands(binary,rscript,view,source,output,engine)
    if timed:
        cmd=["/usr/bin/time","-f","%e\t%M","-o",str(timing),"--"]+cmd
    # No network, no shell interpolation, no external provider.
    result=subprocess.run(cmd,check=False,timeout=180,capture_output=True,text=True)
    if result.returncode:
        print(f"Failed {engine} n={n}: {result.stderr[-1200:]}",flush=True)
        raise ValueError("engine failed; no timing comparison")
    digest,lexical=canonical(output,expected)
    wall=rss=None
    if timed:
        wall_s,rss_kib=timing.read_text().strip().split("\t")
        wall=float(wall_s)
        rss=int(rss_kib)
        timing.unlink()
    raw=sha(output)
    output.unlink()
    return digest,lexical,raw,wall,rss

def main():
    binary,rscript,work=sys.argv[1:]
    work=pathlib.Path(work)
    # Isolation must be observed before any CLI invocation.
    links=subprocess.check_output(["ip","-o","link","show"],text=True)
    if len(links.splitlines())!=1 or ": lo:" not in links:
        raise ValueError("benchmark namespace has a non-loopback interface")
    if subprocess.check_output(["ip","route","show","default"],text=True).strip():
        raise ValueError("benchmark namespace has a default route")
    cpus=os.sched_getaffinity(0)
    cpu=min(cpus)
    os.sched_setaffinity(0,{cpu})
    print(f"Native local comparison: {platform.platform()} one allowed CPU {cpu}; "
          "fresh processes and same CSV output; startup/read/write included.",flush=True)
    help=subprocess.run([binary,"--help"],check=True,timeout=15,capture_output=True,text=True).stdout
    if not all(flag in help for flag in ["--bundle","--view","--format","--chunk-size","--threads"]):
        raise ValueError("official CLI flags unavailable")
    v=work/"observation-view.json"
    view={"resourceType":"ViewDefinition","name":"synthetic_local_comparison",
          "status":"active","resource":"Observation",
          "select":[{"column":[{"name":"id","path":"id","type":"id"},
                                {"name":"subject_reference","path":"subject.reference","type":"string"},
                                {"name":"quantity","path":"value.ofType(Quantity).value","type":"decimal"}]}]}
    v.write_text(json.dumps(view,separators=(",",":"))+"\n",encoding="utf-8")
    print(f"Identical ViewDefinition SHA256 {sha(v)}, chunk={CHUNK}, threads=1",flush=True)
    fixtures={n:fixture(work,n) for n in SCALES}
    checks={}
    # Equality gate for both complete scales before collecting any timings.
    for n,(source,expected) in fixtures.items():
        lhs=run(binary,rscript,work,v,source,n,"fhirviews","gate",expected,False)
        rhs=run(binary,rscript,work,v,source,n,"helios","gate",expected,False)
        if lhs[0]!=rhs[0]:
            raise ValueError("canonical equality failure; no timing comparison")
        differences=sum(lhs[1][key]!=rhs[1][key] for key in lhs[1])
        print(f"EQUALITY pairs={n} rows={len(expected)} canonical_sha256={lhs[0]} "
              f"decimal_output_lexeme_differences={differences} raw_csv_bytes_equal={lhs[2]==rhs[2]}",
              flush=True)
        checks[n]=lhs[0]
    measured={n:{"fhirviews":[],"helios":[]} for n in SCALES}
    # Alternating order mitigates fixed first/second process cache bias.
    for n,(source,expected) in fixtures.items():
        for rep in range(1,REPETITIONS+1):
            engines=("fhirviews","helios") if rep%2 else ("helios","fhirviews")
            for engine in engines:
                result=run(binary,rscript,work,v,source,n,engine,rep,expected,True)
                if result[0]!=checks[n]:
                    raise ValueError("measured run differs from equality gate")
                wall,rss=result[3:]
                measured[n][engine].append((wall,rss))
                print(f"RESULT pairs={n} engine={engine} rep={rep} wall_s={wall:.2f} peak_rss_kib={rss}",flush=True)
    for n in SCALES:
        for engine in ("fhirviews","helios"):
            rows=measured[n][engine]
            print(f"SUMMARY pairs={n} engine={engine} repetitions=3 "
                  f"median_wall_s={statistics.median(x[0] for x in rows):.2f} "
                  f"median_peak_rss_kib={statistics.median(x[1] for x in rows):.0f} "
                  f"max_peak_rss_kib={max(x[1] for x in rows)}",flush=True)
    print("Bounded synthetic local comparison complete. No clinical validation or broad superiority claim.",flush=True)

if __name__=="__main__":
    main()
