# -*- coding: utf-8 -*-
import os, subprocess, csv, re
ROOT = "C:/Users/Salar_vljd/Desktop/1/Test-P1"
def git(*a):
    return subprocess.run(["git"]+list(a), cwd=ROOT, capture_output=True, text=True).stdout.strip()
def lines(p):
    try: return sum(1 for _ in open(p, encoding="utf-8", errors="replace"))
    except: return 0
def first_heading(p):
    try:
        for l in open(p, encoding="utf-8", errors="replace").readlines()[:15]:
            l=l.strip()
            if l.startswith("#"): return l
    except: pass
    return ""
def kind_and_status(p):
    try: first="\n".join(open(p, encoding="utf-8", errors="replace").readlines()[:15])
    except: first=""
    low=first.lower()
    if "adr" in low or "architecture decision" in low: k="adr"
    elif "task report" in low or "task-report" in low: k="task-report"
    elif "checklist" in low: k="checklist"
    elif "living" in low: k="living-doc"
    else: k="other"
    if "history" in low or "past task" in low or "completed" in low: s="history"
    else: s="current"
    return k, s
EXCLUDE=["requirements",".venv","build/","Pods/"]
docs=[]
for dp,_,fs in os.walk(ROOT):
    rel=os.path.relpath(dp,ROOT).replace(os.sep,"/")
    if any(x in rel for x in [".venv","build","Pods"]): continue
    for f in fs:
        if f.endswith(".md") or (f.endswith(".txt") and not f.startswith("requirements")):
            if f.startswith("requirements"): continue
            if "README" in f and "ios" in rel.lower(): continue
            docs.append(os.path.join(dp,f))
rows=[]
for p in sorted(docs):
    rel=os.path.relpath(p,ROOT).replace(os.sep,"/")
    if any(x in rel for x in EXCLUDE): continue
    if "Pods" in rel: continue
    lh=first_heading(p)
    lc=git("log","-1","--format=%cs","--",rel)
    k,s=kind_and_status(p)
    name=os.path.basename(rel)
    cnt=0
    for q in docs:
        if q==p: continue
        try:
            if name in open(q,encoding="utf-8",errors="replace").read(): cnt+=1
        except: pass
    rows.append([rel,lines(p),lh,lc,k,cnt,s])
out="C:/Users/Salar_vljd/Desktop/1/Test-P1/docs/cleanup/raw/01b-doc-inventory.csv"
os.makedirs(os.path.dirname(out),exist_ok=True)
with open(out,"w",encoding="utf-8",newline="\n") as f:
    w=csv.writer(f, lineterminator=chr(10)); w.writerow(["path","lines","first_heading","last_commit_date","kind","referenced_by_count","current_or_history"]); w.writerows(rows)
print("rows:",len(rows))
