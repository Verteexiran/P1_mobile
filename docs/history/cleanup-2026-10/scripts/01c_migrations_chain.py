# -*- coding: utf-8 -*-
import os, sqlite3
ROOT = "C:/Users/Salar_vljd/Desktop/1/Test-P1"
versions_dir=os.path.join(ROOT,"backend/alembic/versions")
revs={}
for f in os.listdir(versions_dir):
    if not f.endswith(".py"): continue
    p=os.path.join(versions_dir,f)
    src=open(p,encoding="utf-8").read()
    rid=None; down=None
    for line in src.splitlines():
        if line.startswith("revision ="): rid=line.split("=",1)[1].strip().strip(chr(39)).strip(chr(34))
        if line.startswith("down_revision ="): down=line.split("=",1)[1].strip().strip(chr(39)).strip(chr(34))
    if down in ("None",None): down=None
    msg=f.split("_",1)[1].replace(".py","").replace("_"," ") if "_" in f else f
    revs[rid]={"file":f,"down":down,"msg":msg}
chain=[]; cur=None
for r in revs:
    if revs[r]["down"] is None: cur=r; break
seen=set()
while cur is not None and cur not in seen:
    seen.add(cur); chain.append(cur)
    nxt=None
    for r in revs:
        if revs[r]["down"]==cur: nxt=r; break
    cur=nxt
out="C:/Users/Salar_vljd/Desktop/1/Test-P1/docs/cleanup/raw/01c-migrations.txt"
os.makedirs(os.path.dirname(out),exist_ok=True)
with open(out,"w",encoding="utf-8",newline="\n") as f:
    f.write("ALEMBIC MIGRATIONS (chain order)\n\n")
    f.write("Total revisions: "+str(len(chain))+"\n\n")
    for rid in chain:
        info=revs[rid]
        f.write(info["file"]+"\n  revision: "+rid+"\n  message: "+info["msg"]+"\n  down_revision: "+str(info["down"])+"\n\n")
    f.write("HEAD: "+chain[-1]+"\n")
    db=os.path.join(ROOT,"backend/testp1.db")
    if os.path.exists(db):
        try:
            con=sqlite3.connect(db); c=con.cursor(); c.execute("SELECT version_num FROM alembic_version"); rows=c.fetchall(); con.close()
            f.write("DB VERSION: "+str(rows[0][0] if rows else rows)+"\n")
        except Exception as e:
            f.write("DB VERSION: NOT MEASURED ("+str(e)+")\n")
    else:
        f.write("DB VERSION: NOT MEASURED (file not found)\n")
print("chain:",len(chain),"head:",chain[-1])
