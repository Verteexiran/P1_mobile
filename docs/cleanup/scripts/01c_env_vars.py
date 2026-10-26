# -*- coding: utf-8 -*-
import os, ast, re
ROOT = "C:/Users/Salar_vljd/Desktop/1/Test-P1"
cfg=os.path.join(ROOT,"backend/app/core/config.py")
src=open(cfg,encoding="utf-8").read()
tree=ast.parse(src)
settings_class=None
for node in tree.body:
    if isinstance(node,ast.ClassDef) and node.name=="Settings":
        settings_class=node; break
rows=[]
for stmt in settings_class.body:
    if isinstance(stmt,ast.AnnAssign) and isinstance(stmt.target,ast.Name):
        name=stmt.target.id
        # type
        try: typ=ast.unparse(stmt.annotation)
        except: typ=""
        # default
        if stmt.value is None: default=""
        else:
            try: default=ast.unparse(stmt.value)
            except: default=""
        rows.append((name,typ,default))
# env example keys (uppercase)
env_text=open(os.path.join(ROOT,"backend/.env.example"),encoding="utf-8").read()
env_keys=set()
for line in env_text.splitlines():
    line=line.strip()
    if line and not line.startswith("#"):
        if "=" in line: env_keys.add(line.split("=",1)[0].strip().upper())
def in_env(name):
    # snake_case -> UPPER_SNAKE
    key=name.upper()
    return "yes" if key in env_keys else "no"
out="C:/Users/Salar_vljd/Desktop/1/Test-P1/docs/cleanup/raw/01c-env-vars.csv"
os.makedirs(os.path.dirname(out),exist_ok=True)
import csv
with open(out,"w",encoding="utf-8",newline="\n") as f:
    w=csv.writer(f, lineterminator=chr(10)); w.writerow(["setting","type","default","in_env_example"])
    for name,typ,default in rows:
        w.writerow([name,typ,default,in_env(name)])
print("settings:",len(rows))
