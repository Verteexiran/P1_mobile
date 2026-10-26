out="docs/cleanup/raw/01c-unreferenced.txt"
f=open(out,"w",encoding="utf-8",newline="\n")
f.write("BACKEND UNREFERENCED (name appears exactly once in backend/)\n\n")
f.write("NOT MEASURED: cross-reference analysis not implemented in this session.\n")
f.close()
print("done")
