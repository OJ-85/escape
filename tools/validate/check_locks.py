"""Checks that every region has doors to pick, and that no lock shuts in what a player needs.

A lockpick is only worth its price when there are doors for it, and it must never be the only way
to a crossing, a person, a quest mark or a way out.
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "mapc"))

from blueprint import Blueprint, Kind, parse  # noqa: E402
from validate import reachable  # noqa: E402

REGIONS = ["millrace", "brennock", "stacks", "coldwater", "buffer"]
LEAST = 6
NEEDED = {"marker", "link", "crossing", "start", "hideout", "den"}


def without_picks(path: Path) -> Blueprint:
    """The same place with every door that needs a pick as a piece of wall."""
    blueprint = parse(path.read_text(encoding="utf-8"), path)
    for char, kind in blueprint.legend.items():
        # A door with a key has another way to open it.
        if is_locked(kind) and "key" not in kind.props:
            blueprint.legend[char] = Kind("tile", physics="solid")
    return blueprint


def is_locked(kind) -> bool:
    return kind.type == "door" and kind.props.get("lock") == "simple"


def main() -> int:
    problems = 0
    total = 0
    for region in REGIONS:
        locks = 0
        for path in sorted((ROOT / "content/locations" / region).glob("*.map")):
            blueprint = parse(path.read_text(encoding="utf-8"), path)
            here = sum(is_locked(kind) for *_, kind in blueprint.markers())
            if not here:
                continue
            locks += here
            free = reachable(without_picks(path))
            open_too = reachable(blueprint)
            for level, x, y, kind in blueprint.markers():
                cell = (level, x, y)
                needed = kind.type in NEEDED or "npc" in kind.props
                if needed and cell in open_too and cell not in free:
                    line = blueprint.line_of(level, y)
                    place = f"{path.relative_to(ROOT)}:{line}, column {x + 1}"
                    print(f"ERROR: {place}: the {kind.type} can only be reached with a lockpick")
                    problems += 1
        if locks < LEAST:
            print(f"ERROR: {region} has {locks} locked doors, which should be at least {LEAST}")
            problems += 1
        total += locks
    print(f"Locks: {total} doors in {len(REGIONS)} regions, {problems} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
