"""Produce docs/cleanup/raw/01c-backend-functions.txt.

For every .py under backend/app and backend/tests: functions/methods >60 lines and files >400 lines.
Run from repo root with the backend venv Python.
"""
import ast
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "docs" / "cleanup" / "raw" / "01c-backend-functions.txt"


def analyze(subdir):
    bigfuncs = []
    bigfiles = []
    for p in (ROOT / subdir).rglob("*.py"):
        rel = p.relative_to(ROOT).as_posix()
        src = p.read_text(encoding="utf-8", errors="replace")
        nlines = src.count("\n") + 1
        if nlines > 400:
            bigfiles.append((nlines, rel))
        try:
            tree = ast.parse(src)
        except SyntaxError:
            continue
        for node in ast.walk(tree):
            if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
                end = getattr(node, "end_lineno", node.lineno)
                ln = end - node.lineno + 1
                if ln > 60:
                    bigfuncs.append((ln, rel, node.name))
    return bigfuncs, bigfiles


def main():
    app_f, app_files = analyze("backend/app")
    test_f, test_files = analyze("backend/tests")
    parts = []
    parts.append("BACKEND FUNCTIONS >60 LINES AND FILES >400 LINES\n")
    parts.append(f"APP: {len(app_f)} big functions, {len(app_files)} big files\n")
    parts.append(f"TESTS: {len(test_f)} big functions, {len(test_files)} big files\n")
    parts.append("\n=== APP BIG FUNCTIONS (>60 lines) ===\n")
    for ln, rel, name in sorted(app_f, reverse=True):
        parts.append(f"{ln:5d}  {rel} :: {name}\n")
    parts.append("\n=== APP BIG FILES (>400 lines) ===\n")
    for ln, rel in sorted(app_files, reverse=True):
        parts.append(f"{ln:5d}  {rel}\n")
    parts.append("\n=== TESTS BIG FUNCTIONS (>60 lines) ===\n")
    for ln, rel, name in sorted(test_f, reverse=True):
        parts.append(f"{ln:5d}  {rel} :: {name}\n")
    parts.append("\n=== TESTS BIG FILES (>400 lines) ===\n")
    for ln, rel in sorted(test_files, reverse=True):
        parts.append(f"{ln:5d}  {rel}\n")
    OUT.write_text("".join(parts), encoding="utf-8", newline="\n")
    print(f"wrote {OUT} (app big funcs={len(app_f)}, app big files={len(app_files)}, "
          f"test big funcs={len(test_f)}, test big files={len(test_files)})")


if __name__ == "__main__":
    main()

