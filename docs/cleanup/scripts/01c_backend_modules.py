# -*- coding: utf-8 -*-
import os
ROOT = "C:/Users/Salar_vljd/Desktop/1/Test-P1"
files=[]
for sub in ["backend/app","backend/tests"]:
    for dp,_,fs in os.walk(os.path.join(ROOT,sub)):
        for f in fs:
            if f.endswith(".py"):
                files.append(os.path.join(dp,f))
def lc(p):
    return sum(1 for _ in open(p, encoding="utf-8", errors="replace"))
files.sort(key=lc, reverse=True)
out="C:/Users/Salar_vljd/Desktop/1/Test-P1/docs/cleanup/raw/01c-backend-modules.txt"
os.makedirs(os.path.dirname(out),exist_ok=True)
with open(out,"w",encoding="utf-8",newline="\n") as f:
    tot=0
    for p in files:
        rel=os.path.relpath(p,ROOT).replace(os.sep,"/"); n=lc(p); tot+=n
        f.write(f"{n:6d}  {rel}\n")
    f.write(f"\nTOTAL: {len(files)} files, {tot} lines\n")
print("files:",len(files),"total lines:",tot)
