"""Produce docs/cleanup/raw/01b-doc-inventory.csv.

One row per documentation file (.md and .txt documents), excluding requirements*.txt
and the iOS asset README (mobile/ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md).

Columns: path, lines, first_heading, last_commit_date, kind, referenced_by_count, current_or_history

kind: adr | task-report | checklist | living-doc | other | scratch
current_or_history: content-derived; small override list for known history items.
Run from repo root with the backend venv Python.
"""
import csv
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "docs" / "cleanup" / "raw" / "01b-doc-inventory.csv"

EXCLUDE_PREFIXES = (
    "backend/requirements",
    "mobile/ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md",
)

# Docs whose content marks them as history (overrides content-derived classification).
HISTORY_OVERRIDES = {
    "docs/adr/ADR-0003-local-first-boundary.md",
    "docs/adr/ADR-0005-pagination.md",
    "docs/api/sync.md",
    "docs/engineering/ai-contract.md",
}


def git(args):
    return subprocess.run(
        ["git"] + args, cwd=ROOT, capture_output=True, text=True, check=True
    ).stdout.splitlines()


def last_commit_date(path):
    try:
        out = subprocess.run(
            ["git", "log", "-1", "--format=%ad", "--date=short", "--", path],
            cwd=ROOT, capture_output=True, text=True, check=True,
        ).stdout.strip()
        return out or "unknown"
    except subprocess.CalledProcessError:
        return "unknown"


def first_heading(path):
    try:
        text = Path(path).read_text(encoding="utf-8")
    except Exception:
        return ""
    for line in text.splitlines():
        m = re.match(r"^\s{0,3}#{1,6}\s+(.*)", line)
        if m:
            return m.group(1).strip()
    return ""


def classify_kind(path):
    p = path.lower()
    if "/adr/" in p or "adr-" in Path(p).stem:
        return "adr"
    if "task-" in p or "report" in p:
        return "task-report"
    if "checklist" in p:
        return "checklist"
    if path in ("README.md", "backend/README.md", "mobile/README.md", "docs/engineering/stack.md"):
        return "living-doc"
    if path.startswith("docs/cleanup/raw/"):
        return "other"
    return "other"


def main():
    all_files = git(["ls-files"])
    docs = []
    for f in all_files:
        if not (f.endswith(".md") or f.endswith(".txt")):
            continue
        if f == "mobile/ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md":
            continue
        if any(f.startswith(prefix) for prefix in EXCLUDE_PREFIXES if "ios" not in prefix):
            continue
        docs.append(f)

    ref_counts = {d: 0 for d in docs}
    doc_contents = {}
    for d in docs:
        try:
            doc_contents[d] = Path(ROOT / d).read_text(encoding="utf-8")
        except Exception:
            doc_contents[d] = ""
    for d in docs:
        text = doc_contents[d]
        for target in docs:
            if target == d:
                continue
            patterns = [f"]({re.escape(target)})", f"]({re.escape('./' + target)})"]
            for pat in patterns:
                ref_counts[d] += len(re.findall(pat, text))

    rows = []
    for d in sorted(docs):
        full = ROOT / d
        try:
            lines = full.read_text(encoding="utf-8").count("\n") + 1
        except Exception:
            lines = 0
        rows.append({
            "path": d,
            "lines": lines,
            "first_heading": first_heading(full),
            "last_commit_date": last_commit_date(d),
            "kind": classify_kind(d),
            "referenced_by_count": ref_counts[d],
            "current_or_history": "history" if d in HISTORY_OVERRIDES else "current",
        })

    fieldnames = ["path", "lines", "first_heading", "last_commit_date", "kind",
                  "referenced_by_count", "current_or_history"]
    with OUT.open("w", encoding="utf-8", newline="\n") as fh:
        writer = csv.DictWriter(fh, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)
    print(f"wrote {OUT} ({len(rows)} docs)")


if __name__ == "__main__":
    main()

