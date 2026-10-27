"""Produce docs/cleanup/raw/01a-tracked-files.txt:
- List A: all git-tracked files (git ls-files), sorted.
- List B: all untracked-not-ignored files (git ls-files --others --exclude-standard), sorted.
Run from repo root with the backend venv Python.
"""
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "docs" / "cleanup" / "raw" / "01a-tracked-files.txt"


def git(args):
    return subprocess.run(
        ["git"] + args, cwd=ROOT, capture_output=True, text=True, check=True
    ).stdout.splitlines()


def main():
    tracked = sorted(git(["ls-files"]))
    untracked = sorted(git(["ls-files", "--others", "--exclude-standard"]))
    lines = []
    lines.append(f"TRACKED FILES ({len(tracked)})")
    lines.append("=" * 40)
    lines.extend(tracked)
    lines.append("")
    lines.append(f"UNTRACKED NOT-IGNORED FILES ({len(untracked)})")
    lines.append("=" * 40)
    lines.extend(untracked)
    lines.append("")
    OUT.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    print(f"wrote {OUT} ({len(tracked)} tracked, {len(untracked)} untracked-not-ignored)")


if __name__ == "__main__":
    main()

