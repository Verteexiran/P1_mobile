"""Produce docs/cleanup/raw/01c-migrations.txt.

Parse backend/alembic/versions/*.py (revision/down_revision/message from docstring),
chain oldest->newest, find head, and report DB version via alembic current (cwd=backend/).
Run from repo root with the backend venv Python.
"""
import re
import sqlite3
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "docs" / "cleanup" / "raw" / "01c-migrations.txt"
VERSIONS_DIR = ROOT / "backend" / "alembic" / "versions"


def parse_revision(path):
    src = path.read_text(encoding="utf-8")
    rid = down = "?"
    msg = path.stem.split("_", 1)[1].replace("_", " ") if "_" in path.stem else path.stem
    m = re.search(r'"""(.+?)"""', src, re.DOTALL)
    if m:
        first = m.group(1).strip().splitlines()[0]
        if first:
            msg = first
    for line in src.splitlines():
        if line.startswith("revision "):
            rid = line.split("=", 1)[1].strip().strip("'\"")
        if line.startswith("down_revision "):
            down = line.split("=", 1)[1].strip().strip("'\"")
    return path.name, rid, msg, down


def main():
    revs = [parse_revision(p) for p in sorted(VERSIONS_DIR.glob("*.py"))]
    parts = []
    parts.append("ALEMBIC MIGRATIONS\n\n")
    parts.append(f"Total revisions: {len(revs)}\n\n")
    for fn, rid, msg, down in revs:
        parts.append(f"{fn}\n  revision: {rid}\n  message: {msg}\n  down_revision: {down}\n\n")
    all_downs = set()
    for _, _, _, d in revs:
        if d not in ("None", "?"):
            all_downs.add(d)
    heads = [r for r in revs if r[1] not in all_downs]
    parts.append(f"HEADS ({len(heads)}):\n")
    for fn, rid, msg, down in heads:
        parts.append(f"  {rid}  {fn}\n")
    parts.append("\n")

    try:
        proc = subprocess.run(
            ["alembic", "current"], cwd=ROOT / "backend",
            capture_output=True, text=True,
        )
        alembic_out = (proc.stdout + proc.stderr).strip()
    except FileNotFoundError:
        alembic_out = "alembic not found on PATH"
    parts.append("alembic current (cwd=backend/):\n")
    parts.append(alembic_out + "\n")

    db = ROOT / "backend" / "testp1.db"
    if db.exists():
        try:
            con = sqlite3.connect(str(db))
            cur = con.cursor()
            cur.execute("SELECT version_num FROM alembic_version")
            row = cur.fetchone()
            con.close()
            parts.append(f"\nDB alembic_version table: {row}\n")
        except Exception as e:
            parts.append(f"\nDB alembic_version table: NOT MEASURED ({e})\n")
    else:
        parts.append("\nDB alembic_version table: NOT MEASURED (file not found)\n")

    OUT.write_text("".join(parts), encoding="utf-8", newline="\n")
    print(f"wrote {OUT} ({len(revs)} revisions, {len(heads)} heads)")


if __name__ == "__main__":
    main()

