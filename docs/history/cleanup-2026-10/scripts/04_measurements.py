"""Task 4 measurements -> docs/cleanup/raw/01d-measurements.txt.

D4 Layering | D5 Enums | D6 Unused | D7 Smells | D8 Tests.
Run from repo root with the backend venv Python.
"""
import ast
import re
from pathlib import Path
from collections import Counter

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "docs" / "cleanup" / "raw" / "01d-measurements.txt"
LIB = ROOT / "mobile" / "lib"
TEST_DIR = ROOT / "mobile" / "test"
PUBSPEC = ROOT / "mobile" / "pubspec.yaml"
ARB = LIB / "l10n" / "app_fa.arb"

parts = []


def dart_files():
    return sorted(p for p in LIB.rglob("*.dart") if p.is_file())


def read(p):
    return p.read_text(encoding="utf-8", errors="replace")


def ast_parse(src):
    import ast
    return ast.parse(src)


parts.append("TASK 4 MEASUREMENTS\n")
parts.append("=" * 60 + "\n\n")
parts.append("D4 LAYERING — features/**/*.dart importing dio, sqflite, or *_repository.dart directly\n")
violations = []
for p in dart_files():
    rel = p.relative_to(ROOT).as_posix()
    if "/features/" not in rel:
        continue
    src = read(p)
    for line in src.splitlines():
        s = line.strip()
        if s.startswith("import ") and ("dio" in s or "sqflite" in s or "repository.dart'" in s):
            violations.append(f"  {rel}: {s}")
if violations:
    parts.append(f"  VIOLATIONS ({len(violations)}):\n")
    parts.extend(v + "\n" for v in violations)
else:
    parts.append("  None found.\n")
parts.append("\n")

parts.append("D5 ENUMS — every enum in mobile/lib with file + members\n")
enums = []
for p in dart_files():
    rel = p.relative_to(ROOT).as_posix()
    src = read(p)
    for m in re.finditer(r"enum\s+(\w+)\s*\{([^}]*)\}", src, re.DOTALL):
        name = m.group(1)
        members = [x.strip() for x in m.group(2).split(",") if x.strip() and not x.strip().startswith("//")]
        enums.append((rel, name, members))
parts.append(f"  Total enums: {len(enums)}\n")
for rel, name, members in enums:
    parts.append(f"  {rel} :: enum {name} {{ {', '.join(members)} }}\n")
member_locs = {}
for rel, name, members in enums:
    for mem in members:
        member_locs.setdefault(mem, []).append((rel, name))
overlaps = {k: v for k, v in member_locs.items() if len(v) > 1}
if overlaps:
    parts.append(f"\n  OVERLAPPING MEMBERS ({len(overlaps)}):\n")
    for mem, locs in sorted(overlaps.items()):
        parts.append(f"    {mem}: {locs}\n")
else:
    parts.append("\n  No overlapping enum members.\n")
parts.append("\n")

parts.append("D6 UNUSED MEASUREMENTS\n")
all_dart_src = "\n".join(read(p) for p in dart_files())
unused_files = []
for p in dart_files():
    rel = p.relative_to(ROOT).as_posix()
    if rel == "mobile/lib/main.dart":
        continue
    needle1 = rel.replace(".dart", "")
    needle2 = "./" + needle1
    if (f"package:test_p1/{needle1}" not in all_dart_src
            and f"'{needle1}'" not in all_dart_src
            and f"'{needle2}'" not in all_dart_src
            and f"part of '{needle1}'" not in all_dart_src):
        unused_files.append(rel)
parts.append(f"D6a Dart files never imported/parted elsewhere (excl. main.dart): {len(unused_files)}\n")
for rel in unused_files:
    parts.append(f"  {rel}\n")
parts.append("\n")

arb_keys = []
if ARB.exists():
    for line in ARB.read_text(encoding="utf-8").splitlines():
        m = re.match(r'\s*"([^"]+)"\s*:', line)
        if m:
            key = m.group(1)
            if key == "@@locale":
                continue
            arb_keys.append(key)
arb_text = "\n".join(read(p) for p in dart_files() if "l10n/gen" not in p.relative_to(ROOT).as_posix())
unused_arb = [k for k in arb_keys
              if f"l10n.{k}" not in arb_text and f'l10n.{k}' not in arb_text
              and f"l.{k}" not in arb_text and f"context.l10n.{k}" not in arb_text]
parts.append(f"D6b ARB keys in app_fa.arb never referenced outside lib/l10n/gen/: {len(unused_arb)} / {len(arb_keys)}\n")
for k in unused_arb:
    parts.append(f"  {k}\n")
parts.append("\n")

pubspec_text = PUBSPEC.read_text(encoding="utf-8")
assets_section = False
asset_entries = []
for line in pubspec_text.splitlines():
    if line.strip() == "flutter:":
        assets_section = True
        continue
    if assets_section:
        if line.startswith("  assets:") or line.startswith("- assets:"):
            continue
        m = re.match(r"\s+-\s+(.+)", line)
        if m:
            asset_entries.append(m.group(1).strip())
        elif line.strip() and not line.startswith(" "):
            assets_section = False
dart_all_text = "\n".join(read(p) for p in dart_files())
unused_assets = [a for a in asset_entries if a not in dart_all_text]
parts.append(f"D6c pubspec assets/ entries never referenced in Dart: {len(unused_assets)} / {len(asset_entries)}\n")
for a in unused_assets:
    parts.append(f"  {a}\n")
parts.append("\n")

dep_section = False
deps = []
for line in pubspec_text.splitlines():
    if line.strip() == "dependencies:":
        dep_section = True
        continue
    if dep_section:
        if line.startswith("  ") or line.startswith("\t"):
            m = re.match(r"\s+(\w[\w-]*)\s*:", line)
            if m:
                deps.append(m.group(1))
        else:
            dep_section = False
tool_only = {"cupertino_icons", "flutter_launcher_icons", "flutter_native_splash", "sqflite_common_ffi"}
unused_deps = [d for d in deps
               if f"import 'package:{d}" not in dart_all_text
               and f"package:{d}/" not in dart_all_text
               and d not in tool_only]
parts.append(f"D6d pubspec dependencies never imported in Dart (excl. tool-only {sorted(tool_only)}): {len(unused_deps)} / {len(deps)}\n")
for d in unused_deps:
    parts.append(f"  {d}\n")
parts.append("\n")
parts.append("D7 SMELLS\n")
ignore_count = 0
ignore_for_file_count = 0
todo_fixme = []
print_debug = []
color_outside_ds = []
persian_outside_l10n = []
size_literals = []

for p in dart_files():
    rel = p.relative_to(ROOT).as_posix()
    src = read(p)
    for line in src.splitlines():
        s = line.strip()
        if "// ignore" in s and "// ignore_for_file" not in s:
            ignore_count += 1
        if "// ignore_for_file" in s:
            ignore_for_file_count += 1
        if "TODO" in s or "FIXME" in s:
            todo_fixme.append(f"  {rel}: {s[:100]}")
        if "print(" in s or "debugPrint(" in s:
            print_debug.append(f"  {rel}: {s[:100]}")
        if ("design_system" not in rel) and re.search(r"Color\(0x|Colors\.", s):
            color_outside_ds.append(f"  {rel}: {s[:100]}")
        if "l10n" not in rel and re.search(r"[\u0600-\u06FF]", s):
            persian_outside_l10n.append(f"  {rel}: {s[:100]}")
    size_matches = re.findall(r"(?:height|width|fontSize|padding|margin|gap|spacing):\s*(\d+\.?\d*)", src)
    cnt = Counter(size_matches)
    for val, c in cnt.items():
        if c >= 3:
            size_literals.append(f"  {rel}: {val}px used {c}x")

parts.append(f"D7a // ignore (single-line): {ignore_count}\n")
parts.append(f"D7b // ignore_for_file: {ignore_for_file_count}\n")
parts.append(f"D7c TODO/FIXME: {len(todo_fixme)}\n")
for t in todo_fixme[:20]:
    parts.append(t + "\n")
parts.append(f"D7d print()/debugPrint(): {len(print_debug)}\n")
for t in print_debug[:20]:
    parts.append(t + "\n")
parts.append(f"D7e Color(0x/Colors. outside lib/design_system: {len(color_outside_ds)}\n")
for t in color_outside_ds[:20]:
    parts.append(t + "\n")
parts.append(f"D7f Persian literals outside lib/l10n: {len(persian_outside_l10n)}\n")
for t in persian_outside_l10n[:20]:
    parts.append(t + "\n")
parts.append(f"D7g Numeric size literals used 3+ times in one file: {len(size_literals)}\n")
for t in size_literals[:20]:
    parts.append(t + "\n")
parts.append("\n")

parts.append("D8 TEST COVERAGE MAPPING\n")
mobile_test_files = sorted(p for p in TEST_DIR.rglob("*.dart") if p.is_file())
parts.append(f"  Mobile test files: {len(mobile_test_files)}\n")
for p in mobile_test_files:
    rel = p.relative_to(ROOT).as_posix()
    src = read(p)
    imports = re.findall(r"import\s+'package:test_p1/([^']+)'", src)
    resolved = []
    for imp in imports:
        target = LIB / imp
        if not target.suffix:
            target = target.with_suffix(".dart")
        resolved.append((imp, "OK" if target.exists() else "MISSING"))
    parts.append(f"  {rel}\n")
    for imp, status in resolved:
        parts.append(f"    -> mobile/lib/{imp} [{status}]\n")
    parts.append(f"    proposed test path: {rel} (already under mobile/test/)\n")
parts.append("\n")

backend_py = sorted(p for p in (ROOT / "backend").rglob("*.py") if p.is_file())
all_backend_text = "\n".join(read(p) for p in backend_py)
app_py = sorted(p for p in (ROOT / "backend" / "app").rglob("*.py") if p.is_file())
parts.append("  Backend functions in backend/app referenced exactly once across backend/ (certain unreferenced):\n")
certain_unref = []
for p in app_py:
    src = read(p)
    try:
        tree = ast_parse(src)
    except Exception:
        continue
    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            name = node.name
            if name.startswith("_"):
                continue
            count = len(re.findall(rf"\b{re.escape(name)}\b", all_backend_text))
            if count == 1:
                certain_unref.append(f"    {p.relative_to(ROOT).as_posix()} :: {name}")
if certain_unref:
    parts.extend(u + "\n" for u in certain_unref)
else:
    parts.append("    None found.\n")
parts.append("\n")

OUT.write_text("".join(parts), encoding="utf-8", newline="\n")
print(f"wrote {OUT}")


if __name__ == "__main__":
    pass

