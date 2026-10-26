# -*- coding: utf-8 -*-
import os, re
ROOT="C:/Users/Salar_vljd/Desktop/1/Test-P1"
MOB=os.path.join(ROOT,"mobile")
LIB=os.path.join(MOB,"lib")
OUT=os.path.join(ROOT,"docs/cleanup/raw/01d-measurements.txt")
def dart_files():
    res=[]
    for dp,dn,fn in os.walk(LIB):
        for f in fn:
            if f.endswith(".dart"): res.append(os.path.join(dp,f))
    return res
def rel(p): return os.path.relpath(p,ROOT).replace(os.sep,"/")
files=dart_files()
alltext={f:open(f,encoding="utf-8").read() for f in files}
out=open(OUT,"a",encoding="utf-8",newline="\n")
def section(t):
    out.write("\n"+"="*60+"\n"+t+"\n"+"="*60+"\n")
# 1.1
section("1.1 LAYERING VIOLATIONS (screen/card/tile/sheet or widgets importing dio/sqflite/*_repository)")
pat=re.compile(r"import\s+['\"]([^'\"]+)['\"]")
bad=[]
for f in files:
    base=os.path.basename(f)
    iswidget=("_screen" in base or "_card" in base or "_tile" in base or "_sheet" in base) or ("/widgets/" in f.replace(os.sep,"/"))
    if not iswidget: continue
    for i,line in enumerate(alltext[f].splitlines(),1):
        m=pat.search(line)
        if not m: continue
        imp=m.group(1)
        if "dio" in imp or "sqflite" in imp or "_repository.dart" in imp:
            bad.append((f,i,line.strip()))
out.write("count: "+str(len(bad))+"\n")
for f,i,l in bad: out.write(rel(f)+":"+str(i)+"  "+l+"\n")
out.close()
print("1.1 done",len(bad))