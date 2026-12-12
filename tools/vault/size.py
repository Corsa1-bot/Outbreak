"""Flags vault files that grew past their line budget (dawn-ship runs this before every PR).

Usage: python tools/vault/size.py   (exit 1 if anything needs condensing)
"""
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2] / "vault"
BUDGETS = {
    "lessons.md": 40,
    "lessons/*.md": 60,
    "review.md": 60,
    "review/*.md": 70,
    "sessions/*.md": 45,
}
SKIP = {"review/log.md"}  # history, read only when adding a line

over = []
for pattern, limit in BUDGETS.items():
    for path in sorted(ROOT.glob(pattern)):
        rel = path.relative_to(ROOT).as_posix()
        if rel in SKIP:
            continue
        lines = len(path.read_text(encoding="utf-8").splitlines())
        if lines > limit:
            over.append(f"CONDENSE vault/{rel}: {lines} lines > {limit}")

print("\n".join(over) if over else "vault sizes OK")
sys.exit(1 if over else 0)
