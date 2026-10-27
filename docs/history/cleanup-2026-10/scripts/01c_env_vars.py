"""Produce docs/cleanup/raw/01c-env-vars.csv.

Parse backend/app/core/config.py Settings class (AST assignments with defaults)
plus backend/.env.example keys.
Columns: setting, type, default, in_env_example
Run from repo root with the backend venv Python.
"""
import ast
import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "docs" / "cleanup" / "raw" / "01c-env-vars.csv"


def main():
    cfg = ROOT / "backend" / "app" / "core" / "config.py"
    tree = ast.parse(cfg.read_text(encoding="utf-8"))
    settings_class = None
    for node in tree.body:
        if isinstance(node, ast.ClassDef) and node.name == "Settings":
            settings_class = node
            break
    rows = []
    for stmt in settings_class.body:
        if isinstance(stmt, ast.AnnAssign) and isinstance(stmt.target, ast.Name):
            name = stmt.target.id
            try:
                typ = ast.unparse(stmt.annotation)
            except Exception:
                typ = ""
            if stmt.value is None:
                default = ""
            else:
                try:
                    default = ast.unparse(stmt.value)
                except Exception:
                    default = ""
            rows.append((name, typ, default))

    env_example = ROOT / "backend" / ".env.example"
    env_keys = set()
    for line in env_example.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            env_keys.add(line.split("=", 1)[0].strip().upper())

    def in_env(name):
        return "yes" if name.upper() in env_keys else "no"

    with OUT.open("w", encoding="utf-8", newline="\n") as fh:
        w = csv.writer(fh, lineterminator="\n")
        w.writerow(["setting", "type", "default", "in_env_example"])
        for name, typ, default in rows:
            w.writerow([name, typ, default, in_env(name)])
    print(f"wrote {OUT} ({len(rows)} settings)")


if __name__ == "__main__":
    main()

