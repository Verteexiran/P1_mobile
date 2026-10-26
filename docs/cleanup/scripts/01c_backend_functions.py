# -*- coding: utf-8 -*-
import os, ast
ROOT = "C:/Users/Salar_vljd/Desktop/1/Test-P1"
def analyze(sub):
    bigfuncs=[]; bigfiles=[]
    for dp,_,fs in os.walk(os.path.join(ROOT,sub)):
        for f in fs:
            if not f.endswith(".py"): continue
            p=os.path.join(dp,f); rel=os.path.relpath(p,ROOT).replace(os.sep,"/")
            src=open(p,encoding="utf-8",errors="replace").read()
            nlines=src.count(chr(10))+1
            if nlines>400: bigfiles.append((nlines,rel))
            try: tree=ast.parse(src)
            except: continue
            for node in ast.walk(tree):
                if isinstance(node,(ast.FunctionDef,ast.AsyncFunctionDef)):
                    end=getattr(node,"end_lineno",node.lineno)
                    ln=end-node.lineno+1
                    if ln>60: bigfuncs.append((ln,rel,node.name))
    return bigfuncs,bigfiles
app_f,app_files=analyze("backend/app")
test_f,test_files=analyze("backend/tests")
out="C:/Users/Salar_vljd/Desktop/1/Test-P1/docs/cleanup/raw/01c-backend-functions.txt"
os.makedirs(os.path.dirname(out),exist_ok=True)
with open(out,"w",encoding="utf-8",newline="\n") as f:
    f.write("BACKEND FUNCTIONS >60 LINES AND FILES >400 LINES\n\n")
    f.write(f"APP: {len(app_f)} big functions, {len(app_files)} big files\n")
    f.write(f"TESTS: {len(test_f)} big functions, {len(test_files)} big files\n\n")
    f.write("=== APP BIG FUNCTIONS (>60 lines) ===\n")
    for ln,rel,name in sorted(app_f,reverse=True): f.write(f"{ln:5d}  {rel} :: {name}\n")
    f.write("\n=== APP BIG FILES (>400 lines) ===\n")
    for ln,rel in sorted(app_files,reverse=True): f.write(f"{ln:5d}  {rel}\n")
    f.write("\n=== TESTS BIG FUNCTIONS (>60 lines) ===\n")
    for ln,rel,name in sorted(test_f,reverse=True): f.write(f"{ln:5d}  {rel} :: {name}\n")
    f.write("\n=== TESTS BIG FILES (>400 lines) ===\n")
    for ln,rel in sorted(test_files,reverse=True): f.write(f"{ln:5d}  {rel}\n")
print("app big funcs:",len(app_f),"app big files:",len(app_files),"test big funcs:",len(test_f),"test big files:",len(test_files))
