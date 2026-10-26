# -*- coding: utf-8 -*-
import os, subprocess, csv
ROOT = "C:/Users/Salar_vljd/Desktop/1/Test-P1"
def git(*a): return subprocess.run(["git"]+list(a),cwd=ROOT,capture_output=True,text=True).stdout
tracked=set(git("ls-files").split())
untracked=set(git("ls-files","--others","--exclude-standard").split())
allowed=tracked|untracked
bad_top={".venv","build",".dart_tool","node_modules",".git"}
def is_hidden(p): return any(seg.startswith(".") for seg in p.split("/"))
rows=[]
import csv as _csv
with open(os.path.join(ROOT,"docs/cleanup/raw/01b-doc-inventory.csv"),encoding="utf-8",newline="") as f:
    r=_csv.reader(f); header=next(r)
    for row in r:
        if not row: continue
        rows.append(row)
print("before rows:",len(rows))
from collections import Counter
print("before by top folder:")
print(Counter(r[0].split("/")[0] for r in rows))
kept=[]
for row in rows:
    p=row[0]
    if p not in allowed: continue
    if p.split("/")[0] in bad_top: continue
    if is_hidden(p): continue
    kept.append(row)
print("after rows:",len(kept))
print("after by top folder:")
print(Counter(r[0].split("/")[0] for r in kept))
print("after by kind:")
print(Counter(r[4] for r in kept))
with open(os.path.join(ROOT,"docs/cleanup/raw/01b-doc-inventory.csv"),"w",encoding="utf-8",newline="\n") as f:
    w=_csv.writer(f,lineterminator="\n"); w.writerow(header); w.writerows(kept)
print("written")
