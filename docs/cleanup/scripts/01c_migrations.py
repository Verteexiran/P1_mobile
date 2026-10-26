# -*- coding: utf-8 -*-
import os, re, sqlite3
ROOT = "C:/Users/Salar_vljd/Desktop/1/Test-P1"
versions_dir=os.path.join(ROOT,"backend/alembic/versions")
revs=[]
for f in sorted(os.listdir(versions_dir)):
    if not f.endswith(".py"): continue
    p=os.path.join(versions_dir,f)
    src=open(p,encoding="utf-8").read()
    rid="?"; down="?"
    for line in src.splitlines():
        if line.startswith("revision ="): rid=line.split("=",1)[1].strip().strip(chr(39)).strip(chr(34))
        if line.startswith("down_revision ="): down=line.split("=",1)[1].strip()
    msg=f.split("_",1)[1].replace(".py","").replace("_"," ") if "_" in f else f
    revs.append((f,rid,msg,down))
out="C:/Users/Salar_vljd/Desktop/1/Test-P1/docs/cleanup/raw/01c-migrations.txt"
os.makedirs(os.path.dirname(out),exist_ok=True)
with open(out,"w",encoding="utf-8",newline="\n") as f:
    f.write("ALEMBIC MIGRATIONS\n\n")
    f.write(f"Total revisions: {len(revs)}\n\n")
    for fn,rid,msg,down in revs:
        f.write(f"{fn}\n  revision: {rid}\n  message: {msg}\n  down_revision: {down}\n\n")
    all_downs=set()
    for _,_,_,d in revs:
        if d not in ("None","?"): all_downs.add(d.strip(chr(39)).strip(chr(34)))
    heads=[r for r in revs if r[1] not in all_downs]
    f.write(f"HEADS ({len(heads)}):\n")
    for fn,rid,msg,down in heads: f.write(f"  {rid}  {fn}\n")
    f.write("\n")
    db=os.path.join(ROOT,"backend/testp1.db")
    if os.path.exists(db):
        try:
            con=sqlite3.connect(db); cur=con.cursor()
            cur.execute("SELECT version_num FROM alembic_version")
            f.write("DB alembic_version: "+str(rows)+"\n")
            rows=cur.fetchall(); con.close()
        except Exception as e:
            f.write("DB alembic_version: NOT MEASURED ("+str(e)+")\n")
    else:
        f.write("DB alembic_version: NOT MEASURED (file not found)\n")
print("revisions:",len(revs),"heads:",len(heads))
