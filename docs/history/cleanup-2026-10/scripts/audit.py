#!/usr/bin/env python3
"""One-run, read-only audit of the Test-P1 repository (standard library only).

Run from the repository root with any Python 3.10+:
    backend\\.venv\\Scripts\\python.exe docs\\cleanup\\scripts\\audit.py

It changes nothing except the output folder docs/cleanup/raw/audit/.
Everything it prints and writes is computed from the files, never guessed.
"""
import ast
import collections
import json
import posixpath
import re
import sqlite3
import subprocess
from pathlib import Path


def git(*args, cwd):
    r = subprocess.run(
        ["git", "-c", "core.quotepath=false", *args],
        cwd=cwd, capture_output=True, text=True, encoding="utf-8", errors="replace",
    )
    return r.stdout


ROOT = Path(git("rev-parse", "--show-toplevel", cwd=Path(__file__).resolve().parent).strip())
OUT = ROOT / "docs" / "cleanup" / "raw" / "audit"
OUT.mkdir(parents=True, exist_ok=True)

tracked = [x for x in git("ls-files", cwd=ROOT).splitlines() if x]
untracked = [x for x in git("ls-files", "--others", "--exclude-standard", cwd=ROOT).splitlines() if x]
files = sorted(f for f in (set(tracked) | set(untracked)) if (ROOT / f).is_file())
untracked_set = set(untracked)

_cache = {}


def text(rel):
    if rel not in _cache:
        try:
            _cache[rel] = (ROOT / rel).read_text(encoding="utf-8", errors="replace")
        except OSError:
            _cache[rel] = ""
    return _cache[rel]


def write(name, lines):
    (OUT / name).write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


SUMMARY = []


def say(line=""):
    SUMMARY.append(line)
    print(line)


def top(lst, n=15):
    return lst[:n]


# ---------------------------------------------------------------- 1. files overview
by_top = collections.Counter(f.split("/")[0] if "/" in f else "(root)" for f in files)
by_ext = collections.Counter(Path(f).suffix or "(none)" for f in files)
write("01-files-by-folder-and-extension.txt",
      [f"files total: {len(files)} (tracked {len(tracked)}, untracked-not-ignored {len(untracked)})", "",
       "BY TOP FOLDER"] + [f"{n:5d}  {k}" for k, n in by_top.most_common()] +
      ["", "BY EXTENSION"] + [f"{n:5d}  {k}" for k, n in by_ext.most_common()])
say("== FILES ==")
say(f"files: {len(files)} (tracked {len(tracked)}, untracked-not-ignored {len(untracked)})")
say("top folders: " + ", ".join(f"{k}={n}" for k, n in by_top.most_common()))
# ---------------------------------------------------------------- 2. docs inventory
SKIP_DOC = re.compile(r"requirements.*\.txt$|analyze_output|^docs/cleanup/")
docs = [f for f in files if (f.endswith(".md") or f.endswith(".txt")) and not SKIP_DOC.search(f)
        and "/Assets.xcassets/" not in f]
TEXTLIKE = (".md", ".txt", ".py", ".dart", ".yaml", ".yml", ".toml", ".ini", ".arb", ".kts", ".csv", ".gradle")
search_files = [f for f in files if f.endswith(TEXTLIKE) and not f.startswith("docs/cleanup/")]


def doc_kind(f):
    n = Path(f).name.lower()
    if f.startswith("docs/adr/"):
        return "adr"
    if n.startswith("task-") or n.endswith("-report.md"):
        return "task-report"
    if "checklist" in n:
        return "checklist"
    living = ("readme.md", "rules.md", "dev-setup.md", "development.md", "stack.md", "synchronization.md",
              "analytics.md", "ai-contract.md", "backend-freeze.md", "ios-handoff.md", "design.md")
    if f.startswith(("docs/api/", "docs/domain/", "docs/security/")) or n in living:
        return "living-doc"
    return "other"


rows = ["path,lines,first_heading,last_commit,kind(heuristic),referenced_by,current_or_history"]
kinds = collections.Counter()
for f in docs:
    t = text(f)
    head = next((ln.strip("# ").strip() for ln in t.splitlines() if ln.strip().startswith("#")), "none")
    last = "untracked" if f in untracked_set else git("log", "-1", "--format=%cs", "--", f, cwd=ROOT).strip()
    k = doc_kind(f)
    kinds[k] += 1
    base = Path(f).name
    refs = sum(1 for g in search_files if g != f and base in text(g))
    hist = "history" if k in ("task-report", "checklist") else "current"
    rows.append(f'{f},{len(t.splitlines())},"{head.replace(chr(34), "")}",{last},{k},{refs},{hist}')
write("02-docs-inventory.csv", rows)
say("")
say("== DOCS ==")
say(f"documentation files: {len(docs)} -> " + ", ".join(f"{k}={n}" for k, n in kinds.most_common()))
names = collections.defaultdict(list)
for f in docs:
    names[Path(f).name.lower()].append(f)
dups = {k: v for k, v in names.items() if len(v) > 1}
say("same file name in several folders: " + (str(dups) if dups else "none"))
# ---------------------------------------------------------------- 4. backend
py = [f for f in files if f.startswith("backend/") and f.endswith(".py")]
app_tests = [f for f in py if f.startswith(("backend/app/", "backend/tests/"))]
mods = sorted(((len(text(f).splitlines()), f) for f in app_tests), reverse=True)
write("11-backend-modules.txt", [f"python modules (app+tests): {len(mods)}"] + [f"{n:5d} {f}" for n, f in mods])
big_files = [(n, f) for n, f in mods if n > 400]
long_fn = []
for f in py:
    try:
        tree = ast.parse(text(f))
    except SyntaxError:
        continue
    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            n = node.end_lineno - node.lineno + 1
            if n > 60:
                long_fn.append((n, f, node.name))
long_fn.sort(reverse=True)
write("12-backend-long.txt",
      [f"files over 400 lines: app={sum(1 for n, f in big_files if f.startswith('backend/app/'))} "
       f"tests={sum(1 for n, f in big_files if f.startswith('backend/tests/'))}"] +
      [f"{n:5d} {f}" for n, f in big_files] +
      ["", f"functions over 60 lines (alembic versions included): {len(long_fn)}"] +
      [f"{n:5d} {f} :: {name}" for n, f, name in long_fn])

tokens = collections.Counter()
for f in py:
    tokens.update(re.findall(r"[A-Za-z_]\w*", text(f)))
defs = []
for f in py:
    if not f.startswith("backend/app/"):
        continue
    try:
        tree = ast.parse(text(f))
    except SyntaxError:
        continue
    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            decorated = any(ast.unparse(d).startswith(("router.", "app.")) for d in node.decorator_list)
            defs.append((node.name, f, node.lineno, decorated))
once = [(n, f, ln, dec) for n, f, ln, dec in defs if tokens[n] == 1]
certain = [(n, f, ln) for n, f, ln, dec in once if not (n.startswith("__") or dec or n in ("upgrade", "downgrade"))]
verify = [(n, f, ln) for n, f, ln, dec in once if (n.startswith("__") or dec or n in ("upgrade", "downgrade"))]
write("13-backend-unreferenced.txt",
      [f"names defined once and never mentioned again: certain={len(certain)} to-verify={len(verify)}", "", "## certain"] +
      [f"{f}:{ln} {n}" for n, f, ln in certain] + ["", "## to verify"] + [f"{f}:{ln} {n}" for n, f, ln in verify])

env_rows, example = [], set()
ex = text("backend/.env.example")
for line in ex.splitlines():
    mm = re.match(r"\s*#?\s*([A-Z][A-Z0-9_]*)\s*=", line)
    if mm:
        example.add(mm.group(1))
cfg = text("backend/app/core/config.py")
try:
    for node in ast.walk(ast.parse(cfg)):
        if isinstance(node, ast.ClassDef) and any("BaseSettings" in ast.unparse(b) for b in node.bases):
            for st in node.body:
                if isinstance(st, ast.AnnAssign) and isinstance(st.target, ast.Name):
                    name = st.target.id.upper()
                    default = ast.unparse(st.value) if st.value is not None else "(required)"
                    env_rows.append(f"{name} | default={default} | in .env.example: {'yes' if name in example else 'NO'}")
except SyntaxError:
    pass
write("14-backend-env.txt", [f"settings: {len(env_rows)}  missing from .env.example: "
                             f"{sum(1 for r in env_rows if r.endswith('NO'))}"] + env_rows)

revs = {}
for f in files:
    if f.startswith("backend/alembic/versions/") and f.endswith(".py"):
        t = text(f)
        r = re.search(r"^revision[^=]*=\s*['\"]([^'\"]+)['\"]", t, re.M)
        d = re.search(r"^down_revision[^=]*=\s*(None|['\"]([^'\"]+)['\"])", t, re.M)
        msg = re.search(r"^\"\"\"(.*?)\n", t)
        if r:
            revs[r.group(1)] = (d.group(2) if d and d.group(2) else None, Path(f).name,
                                msg.group(1) if msg else "")
chain, cur = [], next((k for k, v in revs.items() if v[0] is None), None)
children = {v[0]: k for k, v in revs.items() if v[0]}
while cur:
    chain.append(cur)
    cur = children.get(cur)
db_version = "NOT MEASURED: backend/testp1.db not found"
dbp = ROOT / "backend" / "testp1.db"
if dbp.exists():
    try:
        con = sqlite3.connect(dbp.as_uri() + "?mode=ro", uri=True)
        db_version = ", ".join(r[0] for r in con.execute("select version_num from alembic_version"))
        con.close()
    except sqlite3.Error as e:
        db_version = f"NOT MEASURED: {e}"
write("15-backend-migrations.txt",
      [f"revisions: {len(revs)} (chain order, oldest first)"] +
      [f"{i + 1}. {r}  {revs[r][1]}" for i, r in enumerate(chain)] +
      [f"HEAD: {chain[-1] if chain else '?'}", f"DB VERSION: {db_version}"])

say("")
say("== BACKEND ==")
say(f"python modules (app+tests)={len(mods)}; files>400 lines: app="
    f"{sum(1 for n, f in big_files if f.startswith('backend/app/'))} tests="
    f"{sum(1 for n, f in big_files if f.startswith('backend/tests/'))}")
say(f"functions>60 lines={len(long_fn)} (largest: {long_fn[0][1]}::{long_fn[0][2]} {long_fn[0][0]} lines)" if long_fn else "functions>60 lines=0")
say(f"never-mentioned names: certain={len(certain)} to-verify={len(verify)}")
say(f"settings={len(env_rows)}, missing from .env.example={sum(1 for r in env_rows if r.endswith('NO'))}")
say(f"migrations={len(revs)}, HEAD={chain[-1] if chain else '?'}, DB VERSION={db_version}")
alembic_inis = [f for f in files if Path(f).name == "alembic.ini"]
say(f"alembic.ini copies: {alembic_inis}")
# ---------------------------------------------------------------- 5. checks and summary
say("")
say("== CHECKS ==")
bad = []
for p in sorted(OUT.glob("*.txt")) + sorted(OUT.glob("*.csv")):
    data = p.read_text(encoding="utf-8")
    if any(ord(c) < 32 and c not in "\n\t" for c in data):
        bad.append(p.name)
    if "NOT MEASURED" in data:
        bad.append(p.name + " (contains NOT MEASURED)")
say("files with control characters or NOT MEASURED: " + (str(bad) if bad else "none"))
say(f"output folder: {OUT.relative_to(ROOT).as_posix()} ({len(list(OUT.iterdir()))} files)")
write("00-SUMMARY.txt", SUMMARY)
print("\nDONE. Send docs/cleanup/raw/audit/00-SUMMARY.txt")


# ---------------------------------------------------------------- 3. dart
dart_lib = [f for f in files if f.startswith("mobile/lib/") and f.endswith(".dart")]
dart_test = [f for f in files if f.startswith("mobile/test/") and f.endswith(".dart")]
GEN = "mobile/lib/l10n/gen/"
pub = text("mobile/pubspec.yaml")
m = re.search(r"^name:\s*(\w+)", pub, re.M)
PKG = m.group(1) if m else "test_p1"
IMP = re.compile(r"^\s*(?:import|export|part)\s+['\"]([^'\"]+)['\"]", re.M)


def resolve(src, target):
    if target.startswith(f"package:{PKG}/"):
        return "mobile/lib/" + target[len(f"package:{PKG}/"):]
    if target.startswith(("dart:", "package:")):
        return None
    return posixpath.normpath(posixpath.join(posixpath.dirname(src), target))


graph, pkg_files = {}, collections.defaultdict(set)
for f in dart_lib + dart_test:
    targets = []
    for t in IMP.findall(text(f)):
        if t.startswith("package:") and not t.startswith(f"package:{PKG}/"):
            pkg_files[t[len("package:"):].split("/")[0]].add(f)
        r = resolve(f, t)
        if r:
            targets.append(r)
    graph[f] = targets
write("03-dart-import-graph.txt",
      [f"{f} -> {t}" for f, ts in sorted(graph.items()) for t in ts])
referenced = {t for ts in graph.values() for t in ts}
unused_dart = [f for f in dart_lib if f not in referenced and f != "mobile/lib/main.dart" and not f.startswith(GEN)]


def enums_in(src):
    out = []
    for mm in re.finditer(r"\benum\s+(\w+)[^{;]*{", src):
        i = mm.end()
        depth, j = 1, i
        while j < len(src) and depth:
            depth += (src[j] == "{") - (src[j] == "}")
            j += 1
        body = re.sub(r"//.*|/\*.*?\*/", "", src[i:j - 1], flags=re.S)
        d, cut = 0, len(body)
        for k, c in enumerate(body):
            if c in "(<[{":
                d += 1
            elif c in ")>]}:":
                d -= 1
            elif c == ";" and d == 0:
                cut = k
                break
        members, cur, d = [], "", 0
        for c in body[:cut]:
            if c in "(<[{":
                d += 1
            if c in ")>]}:":
                d -= 1
            if c == "," and d == 0:
                members.append(cur)
                cur = ""
            else:
                cur += c
        members.append(cur)
        names = []
        for t in members:
            mt = re.match(r"\s*(?:@\w+\s*)*([A-Za-z_]\w*)", t)
            if mt:
                names.append(mt.group(1))
        out.append((mm.group(1), names))
    return out


all_enums = [(f, n, ms) for f in dart_lib for n, ms in enums_in(text(f))]
pairs = []
for a in range(len(all_enums)):
    for b in range(a + 1, len(all_enums)):
        shared = set(all_enums[a][2]) & set(all_enums[b][2])
        if len(shared) >= 2:
            pairs.append((all_enums[a][1], all_enums[b][1], sorted(shared)))
write("04-dart-enums.txt",
      [f"enums: {len(all_enums)}"] + [f"{f} :: {n} = {', '.join(ms)}" for f, n, ms in all_enums] +
      ["", f"enum pairs sharing 2+ members: {len(pairs)}"] + [f"{a} ~ {b}: {s}" for a, b, s in pairs])

blob = "\n".join(text(f) for f in dart_lib + dart_test if not f.startswith(GEN))
try:
    arb = json.loads(text("mobile/lib/l10n/app_fa.arb") or "{}")
except ValueError:
    arb = {}
keys = [k for k in arb if not k.startswith("@")]
unused_keys = [k for k in keys if not re.search(r"\." + re.escape(k) + r"\b", blob)]
write("05-l10n-unused-keys.txt", [f"keys total: {len(keys)}  unused: {len(unused_keys)}"] + unused_keys)

assets = [f for f in files if f.startswith("mobile/assets/")]
asset_rows = []
for a in assets:
    rel, base = a[len("mobile/"):], Path(a).name
    where = [w for w, hay in (("code", blob), ("pubspec", pub)) if rel in hay or base in hay]
    asset_rows.append((a, ",".join(where) or "NOWHERE"))
write("06-assets.txt", [f"assets: {len(assets)}  unused: {sum(1 for _, w in asset_rows if w == 'NOWHERE')}"] +
      [f"{a}  ->  {w}" for a, w in asset_rows])

TOOLS = {"flutter", "flutter_localizations", "flutter_test", "cupertino_icons", "flutter_lints",
         "flutter_launcher_icons", "flutter_native_splash", "integration_test"}
pkgs, sec = {}, None
for line in pub.splitlines():
    if re.match(r"^(dependencies|dev_dependencies):", line):
        sec = line.split(":")[0]
    elif re.match(r"^\S", line):
        sec = None
    else:
        mm = re.match(r"^  ([A-Za-z_]\w*):", line)
        if sec and mm:
            pkgs[mm.group(1)] = sec
cand_unused = [p for p in pkgs if p not in TOOLS and not pkg_files.get(p)]
write("07-packages.txt", [f"packages: {len(pkgs)}  candidate-unused: {len(cand_unused)}"] +
      [f"{p} ({s}): imported by {len(pkg_files.get(p, ()))} files" + ("  [tool/plugin]" if p in TOOLS else "")
       for p, s in pkgs.items()])
# ---------------------------------------------------------------- 4. dart smells
smell = collections.defaultdict(list)
FA = re.compile(r"['\"][^'\"]*[\u0600-\u06FF]")
for f in dart_lib:
    if f.startswith(GEN):
        continue
    for n, line in enumerate(text(f).splitlines(), 1):
        s = line.strip()
        if "// ignore" in s:
            smell["ignore comments"].append(f"{f}:{n}")
        if re.search(r"\b(TODO|FIXME|HACK)\b", s):
            smell["TODO/FIXME/HACK"].append(f"{f}:{n}")
        if re.search(r"\b(print|debugPrint)\(", s) and not s.startswith("//"):
            smell["print/debugPrint"].append(f"{f}:{n}")
        if not f.startswith("mobile/lib/design_system/") and re.search(r"\bColor\(0x|\bColors\.", s) \
                and not s.startswith("//"):
            smell["hard-coded colors outside design_system"].append(f"{f}:{n}")
        if not f.startswith("mobile/lib/l10n/") and not s.startswith(("//", "*")) and FA.search(s):
            smell["Persian text in Dart code"].append(f"{f}:{n}")
big_dart = sorted(((len(text(f).splitlines()), f) for f in dart_lib), reverse=True)
big_dart = [(n, f) for n, f in big_dart if n > 300]
lines = []
for k, v in smell.items():
    lines += [f"## {k}: {len(v)}"] + v[:40] + [""]
lines += [f"## Dart files over 300 lines: {len(big_dart)}"] + [f"{n:5d} {f}" for n, f in big_dart]
write("08-dart-smells-and-big-files.txt", lines)

UI = re.compile(r"_(screen|card|tile|sheet)\.dart$")
layering, io_files = [], []
for f in dart_lib:
    imps = IMP.findall(text(f))
    hits = [t for t in imps if "package:dio" in t or "sqflite" in t]
    if hits:
        io_files.append(f)
    if f.startswith("mobile/lib/features/") and (UI.search(f) or "/widgets/" in f):
        bad = [t for t in imps if "package:dio" in t or "sqflite" in t or t.endswith("_repository.dart")]
        if bad:
            layering.append(f"{f}: {', '.join(bad)}")
write("09-dart-layering.txt",
      [f"UI files importing dio/sqflite/repository directly: {len(layering)}"] + layering +
      ["", f"all files importing dio/sqflite: {len(io_files)}"] + io_files)

test_rows, test_missing = [], []
for f in dart_test:
    targets = [t for t in graph.get(f, []) if t.startswith("mobile/lib/")]
    missing = [t for t in targets if t not in dart_lib]
    test_missing += [f"{f} -> {t}" for t in missing]
    if len(targets) == 1:
        prop = "mobile/test/" + targets[0][len("mobile/lib/"):].replace(".dart", "_test.dart")
    elif targets:
        folder = collections.Counter(posixpath.dirname(t) for t in targets).most_common(1)[0][0]
        prop = "mobile/test/" + folder[len("mobile/lib/"):] + "/" + Path(f).stem.replace("_test", "") + "_test.dart"
    else:
        prop = "(imports no lib file)"
    test_rows.append(f"{f} -> proposed {prop}  | imports {len(targets)} lib files")
write("10-dart-tests.txt", [f"test files: {len(dart_test)}  imports of missing files: {len(test_missing)}"] +
      test_missing + [""] + test_rows)

say("")
say("== MOBILE ==")
say(f"dart files: lib={len(dart_lib)} test={len(dart_test)}")
say(f"enums={len(all_enums)}, enum pairs sharing 2+ members={len(pairs)}")
for a, b, s in pairs:
    say(f"   {a} ~ {b}: {s}")
say(f"unused dart files={len(unused_dart)}: {unused_dart}")
say(f"l10n keys={len(keys)}, unused={len(unused_keys)}")
say(f"assets={len(assets)}, unused={sum(1 for _, w in asset_rows if w == 'NOWHERE')}")
say(f"packages={len(pkgs)}, candidate-unused={cand_unused}")
say("smells: " + ", ".join(f"{k}={len(v)}" for k, v in smell.items()))
say(f"UI files importing dio/sqflite/repository directly={len(layering)}; files importing dio/sqflite={len(io_files)}")
say(f"dart files over 300 lines={len(big_dart)} (largest: {big_dart[0][1] if big_dart else '-'})")
write("03b-unused-dart-files.txt", [f"unused dart files: {len(unused_dart)}"] + unused_dart)



