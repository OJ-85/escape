"""Counts the people who fight on the maps, so that no region is left to the infected alone."""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LOCATIONS = ROOT / "content/locations"
# The fewest people, and the fewest places with some, in the maps of each region. A run shows
# about half of them.
LEAST = {
    "millrace": (7, 4),
    "brennock": (13, 6),
    "stacks": (13, 6),
    "coldwater": (11, 7),
    "buffer": (10, 8),
}
KINDS = "scavenger|scavenger_gunman|fca_trooper|choir_acolyte"
PEOPLE = re.compile(rf"^(\S) spawn enemy=enemy\.({KINDS})\b")


def people_on(text: str) -> int:
    """How many fighting people a map places."""
    legend, *levels = re.split(r"^@level .*$", text, flags=re.MULTILINE)
    symbols = {found[1] for line in legend.splitlines() if (found := PEOPLE.match(line))}
    return sum(level.count(symbol) for level in levels for symbol in symbols)


def main() -> int:
    failed = 0
    for region, (people, places) in LEAST.items():
        counts = [people_on(path.read_text("utf-8")) for path in (LOCATIONS / region).glob("*.map")]
        found = (sum(counts), sum(count > 0 for count in counts))
        print(f"{region}: {found[0]} people in {found[1]} places")
        if found[0] < people or found[1] < places:
            print(f"  expected at least {people} in {places}, see docs/features/humans.md")
            failed = 1
    return failed


if __name__ == "__main__":
    sys.exit(main())
