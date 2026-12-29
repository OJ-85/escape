"""Checks the credits: everything licensed that ships is named with its licence text.

Placeholders for names are listed, but are no error until a release.
"""

import csv
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "content/endings/_credits"


def shipped() -> list[dict]:
    rows = []
    for ledger in sorted((ROOT / "assets/ledger").glob("*.csv")):
        with ledger.open(newline="", encoding="utf-8") as handle:
            rows += [row for row in csv.DictReader(handle) if row["path"].startswith("assets/")]
    return rows


def main() -> int:
    credits = json.loads((FOLDER / "credits.json").read_text(encoding="utf-8"))
    known = {licence["name"]: licence for licence in credits["licences"]}
    problems = []
    for row in shipped():
        licence = known.get(row["name"])
        if licence is None:
            problems.append(f"{row['name']} is in the ledger and not in the licences of the credits")
        elif not (FOLDER / licence["file"]).is_file():
            problems.append(f"{licence['file']} is missing")
    for problem in problems:
        print(f"ERROR: {problem}")
    open_names = [name for section in credits["sections"] for name in section["names"] if name.startswith("[")]
    if open_names:
        print(f"Still to fill in before a release: {', '.join(open_names)}")
    print(f"Credits: {len(known)} licences, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
