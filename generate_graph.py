import re
from pathlib import Path

ROOT = Path('e:/1/Test-P1').resolve()
LIB = ROOT / 'mobile' / 'lib'

GEN_SUFFIXES = ('.g.dart', '.freezed.dart', '.gr.dart', '.config.dart')

def is_generated(rel):
    return any(rel.endswith(s) for s in GEN_SUFFIXES)

def resolve_import(import_str, current_file):
    """Resolve a Dart import string to a repo-relative path if possible."""
    # package:test_p1/... -> mobile/lib/<rest>
    m = re.match(r"^package:test_p1/(.+)$", import_str)
    if m:
        target = LIB / m.group(1)
        if not target.suffix:
            target = target.with_suffix('.dart')
        if target.exists():
            return target.relative_to(ROOT).as_posix()
        return f"(unresolved package:test_p1/{m.group(1)})"
    # relative import
    if import_str.startswith('./') or import_str.startswith('../'):
        target = (current_file.parent / import_str)
        if not target.suffix:
            target = target.with_suffix('.dart')
        if target.exists():
            return target.relative_to(ROOT).as_posix()
        return f"(unresolved relative {import_str})"
    # other package: or dart: imports — leave as-is
    return import_str


def main():
    dart_files = sorted(LIB.rglob('*.dart'))
    dart_files = [p for p in dart_files if p.is_file()]
    parts = []
    parts.append("DART IMPORT GRAPH\n\n")
    parts.append(f"Total Dart files: {len(dart_files)}\n\n")
    for p in dart_files:
        rel = p.relative_to(ROOT).as_posix()
        src = p.read_text(encoding="utf-8", errors="replace")
        tag = " [GENERATED]" if is_generated(rel) else ""
        parts.append(rel + tag + "\n")
        for line in src.splitlines():
            s = line.strip()
            # import '...';
            m = re.match(r"^import\s+'([^']+)';\", s)
            if m:
                target = resolve_import(m.group(1), p)
                parts.append(f"  import {m.group(1)} -> {target}\n")
                continue
            # part of '...';
            m = re.match(r"^part of\s+'([^']+)';\", s)
            if m:
                target = resolve_import(m.group(1), p)
                parts.append(f"  part of {m.group(1)} -> {target}\n")
                continue
            # export '...';
            m = re.match(r"^export\s+'([^']+)';\", s)
            if m:
                target = resolve_import(m.group(1), p)
                parts.append(f"  export {m.group(1)} -> {target}\n")
                continue
        parts.append("\n")
    OUT = ROOT / 'graphify-out' / '01d-import-graph.txt'
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(parts), encoding="utf-8", newline="\n")
    print(f"wrote {OUT} ({len(dart_files)} Dart files)")


if __name__ == "__main__":
    main()