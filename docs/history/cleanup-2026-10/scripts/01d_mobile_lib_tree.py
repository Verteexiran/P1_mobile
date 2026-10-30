"""Produce docs/cleanup/raw/01d-mobile-lib-tree.txt.

Every file under mobile/lib with line count (path|lines), sorted by path.
Run from repo root with the backend venv Python.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "docs" / "cleanup" / "raw" / "01d-mobile-lib-tree.txt"


def line_count(path):
    return sum(1 for _ in path.open(encoding="utf-8", errors="replace"))


def main():
    lib = ROOT / "mobile" / "lib"
    files = sorted(lib.rglob("*"))
    files = [p for p in files if p.is_file()]
    parts = []
    total = 0
    dart = 0
    for p in files:
        rel = p.relative_to(ROOT).as_posix()
        n = line_count(p)
        total += n
        if p.suffix == ".dart":
            dart += 1
        parts.append(f"{n:6d}  {rel}")
    parts.append("")
    parts.append(f"TOTAL: {len(files)} files, {dart} Dart files, {total} lines")
    OUT.write_text("\n".join(parts) + "\n", encoding="utf-8", newline="\n")
    print(f"wrote {OUT} ({len(files)} files, {dart} Dart, {total} lines)")


if __name__ == "__main__":
    main()
