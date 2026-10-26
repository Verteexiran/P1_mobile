# -*- coding: utf-8 -*-
import os
ROOT = "C:/Users/Salar_vljd/Desktop/1/Test-P1"
lib=os.path.join(ROOT,"mobile/lib")
files=[]
for dp,_,fs in os.walk(lib):
    for f in fs:
        if f.endswith(".dart"): files.append(os.path.join(dp,f))
files.sort()
GEN_SUFFIXES=(".g.dart",".freezed.dart",".gr.dart",".config.dart")
def is_gen(rel): return any(rel.endswith(s) for s in GEN_SUFFIXES)
out="C:/Users/Salar_vljd/Desktop/1/Test-P1/docs/cleanup/raw/01d-import-graph.txt"
os.makedirs(os.path.dirname(out),exist_ok=True)
with open(out,"w",encoding="utf-8",newline="\n") as f:
    f.write("DART IMPORT GRAPH\n\n")
    f.write("Total dart files: "+str(len(files))+"\n\n")
    for p in files:
        rel=os.path.relpath(p,ROOT).replace(os.sep,"/")
        src=open(p,encoding="utf-8",errors="replace").read()
        gen=" [GENERATED]" if is_gen(rel) else ""
        f.write(rel+gen+"\n")
        for line in src.splitlines():
            line=line.strip()
            for kw in ("import","part","export"):
                if line.startswith(kw+" ") and chr(39) in line:
                    q1=line.find(chr(39)); q2=line.find(chr(39),q1+1)
                    if q1>=0 and q2>q1:
                        val=line[q1+1:q2]
                        f.write("  "+kw+" "+val+"\n")
        f.write("\n")
print("dart files:",len(files))
