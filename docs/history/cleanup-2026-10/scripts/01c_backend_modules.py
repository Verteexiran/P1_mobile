"""Produce docs/cleanup/raw/01c-backend-modules.txt.

Every file under backend/app and backend/tests with line count, sorted desc.
Run from repo root with the backend venv Python.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "docs" / "cleanup" / "raw" / "01c-backend-modules.txt"


def line_count(path):
    return sum(1 for _ in path.open(encoding="utf-8", errors="replace"))


def main():
    files = []
    for sub in ("backend/app", "backend/tests"):
        for p in (ROOT / sub).rglob("*.py"):
            files.append(p)
    files.sort(key=line_count, reverse=True)
    lines_out = []
    total = 0
    for p in files:
        rel = p.relative_to(ROOT).as_posix()
        n = line_count(p)
        total += n
        lines_out.append(f"{n:6d}  {rel}")
    lines_out.append("")
    lines_out.append(f"TOTAL: {len(files)} files, {total} lines")
    OUT.write_text("\n".join(lines_out) + "\n", encoding="utf-8", newline="\n")
    print(f"wrote {OUT} ({len(files)} files, {total} lines)")


if __name__ == "__main__":
    main()

