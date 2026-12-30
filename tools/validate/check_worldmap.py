"""Checks that the paper map can show where every quest leads.

An objective that the player reads needs `at`: a location, `home` or `anywhere`. A `location`
does as well. Where the map says that a person or a place stands elsewhere, `at` is wrong.
"""

import json
import re
import sys
from pathlib import Path

from check_quests import placed

ROOT = Path(__file__).resolve().parents[2]
WORDS = {"home", "anywhere"}


def standing(maps: dict[str, str], pattern: str) -> dict[str, set[str]]:
    """The locations in which each person or place is, by its ID."""
    found: dict[str, set[str]] = {}
    for location, text in maps.items():
        for name in re.findall(pattern, text, re.M):
            found.setdefault(name, set()).add(location)
    return found


def main() -> int:
    problems = []
    maps = {}
    for path in (ROOT / "content/locations").glob("[!_]*/*.map"):
        text = path.read_text(encoding="utf-8")
        maps[re.search(r"^@location (\S+)", text, re.M).group(1)] = text
    people = standing(maps, r"^\S spawn\b.*?\bnpc=(\S+)")
    places = standing(maps, r"^\S marker\b.*?\bid=(\S+)")
    count = 0
    for path in sorted((ROOT / "content/quests").rglob("*.json")):
        if "_schema" in path.parts or "samples" in path.parts:
            continue
        data = json.loads(path.read_text(encoding="utf-8"))
        for quest in data if isinstance(data, list) else [data]:
            if quest.get("hidden"):
                continue
            for stage in quest["stages"]:
                for goal in [at for each in stage["objectives"] for at in placed(each)]:
                    count += 1
                    where = f"{quest['id']}, {goal['id']}"
                    at = goal.get("at", goal.get("location", ""))
                    if at not in maps and at not in WORDS:
                        problems.append(f"{where}: 'at' must be a location, home or anywhere")
                    known = places.get(goal.get("place", "")) or people.get(goal.get("npc", ""))
                    if known and at not in known | WORDS:
                        problems.append(f"{where}: 'at' should be {' or '.join(sorted(known))}")
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"World map: {count} objectives, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
