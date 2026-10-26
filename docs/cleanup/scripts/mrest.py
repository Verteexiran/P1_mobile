# -*- coding: utf-8 -*-
import os, re
ROOT="C:/Users/Salar_vljd/Desktop/1/Test-P1"
MOB=os.path.join(ROOT,"mobile")
LIB=os.path.join(MOB,"lib")
OUT=os.path.join(ROOT,"docs/cleanup/raw/01d-measurements.txt")
def rel(p): return os.path.relpath(p,ROOT).replace(os.sep,"/")
files=[]
for dp,dn,fn in os.walk(LIB):
    for f in fn:
        if f.endswith(".dart"): files.append(os.path.join(dp,f))
alltext={f:open(f,encoding="utf-8").read() for f in files}
out=open(OUT,"a",encoding="utf-8",newline="\n")
def section(t): out.write("\n"+"="*60+"\n"+t+"\n"+"="*60+"\n")
# 1.9 large files
section("1.9 LARGE FILES (>300 lines)")
big=[]
for f in files:
    n=len(alltext[f].splitlines())
    if n>300:
        gen=" [generated]" if ("gen/" in f.replace(os.sep,"/") or ".g.dart" in f) else ""
        big.append((n,rel(f),gen))
big.sort(reverse=True)
out.write("count: "+str(len(big))+"\n")
for n,p,g in big: out.write(str(n).rjust(6)+"  "+p+g+"\n")
# 1.7 smells counts
section("1.7 SMELLS (counts + first 20)")
imports_ignore=[]
todo=[]
printdbg=[]
colors=[]
persian=[]
for f in files:
    for i,line in enumerate(alltext[f].splitlines(),1):
        if "// ignore" in line or "//ignore" in line:
            imports_ignore.append((f,i,line.strip()))
        if re.search(r"\b(TODO|FIXME|HACK)\b",line):
            todo.append((f,i,line.strip()))
        if "print(" in line or "debugPrint(" in line:
            printdbg.append((f,i,line.strip()))
        if "Color(0x" in line or "Colors." in line:
            if "/design_system/" not in f.replace(os.sep,"/"):
                colors.append((f,i,line.strip()))
# persian chars in string literals
for f in files:
    if "/l10n/" in f.replace(os.sep,"/"): continue
    for i,line in enumerate(alltext[f].splitlines(),1):
        # crude: if line has persian and not comment-only
        if "//" in line: line=line.split("//")[0]
        if any("\u0600"<=c<="\u06ff" for c in line):
            persian.append((f,i,line.strip()))
out.write("ignore directives: "+str(len(imports_ignore))+"\n")
out.write("TODO/FIXME/HACK: "+str(len(todo))+"\n")
out.write("print/debugPrint: "+str(len(printdbg))+"\n")
out.write("Color literals outside design_system: "+str(len(colors))+"\n")
out.write("Persian chars outside l10n/comments: "+str(len(persian))+"\n")
for name,lst in [("ignore",imports_ignore),("todo",todo),("print",printdbg),("color",colors),("persian",persian)]:
    out.write("\n--- "+name+" first 20 ---\n")
    for f,i,l in lst[:20]:
        out.write(rel(f)+":"+str(i)+"  "+l+"\n")
out.close()
print("done")