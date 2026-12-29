"""Checks all player-facing text for mistakes that nothing else notices.

A key that appears twice is not an error for the engine: the later text silently wins, and the
other one is never read. A sentence in lower case usually comes from a template.
"""

import csv
import re
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LOWER_AFTER_STOP = re.compile(r"(?<!\ba\.m)(?<!\bp\.m)(?<!\.\.)[.!?]['\"]? [a-z]")


def texts(folder: Path) -> list[tuple[str, int, str, str]]:
    """File name, line, key and English text of every row."""
    rows = []
    for path in sorted(folder.glob("*.csv")):
        with path.open(newline="", encoding="utf-8") as handle:
            reader = csv.reader(handle)
            next(reader)
            rows += [(path.name, reader.line_num, row[0], row[1]) for row in reader if row]
    return rows


def problems_in(rows: list[tuple[str, int, str, str]]) -> list[str]:
    problems = []
    places = defaultdict(list)
    for name, line, key, text in rows:
        places[key].append(f"{name}:{line}")
        if LOWER_AFTER_STOP.search(text):
            problems.append(f"{name}:{line}: {key} has a sentence that begins in lower case")
    for key, where in places.items():
        if len(where) > 1:
            problems.append(f"{key} is there {len(where)} times: {', '.join(where)}")
    return problems


def main() -> int:
    rows = texts(ROOT / "content/text")
    problems = problems_in(rows)
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Texts: {len(rows)} keys, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
