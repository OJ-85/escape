"""Look up assembled clothing names too, including the ones built at run time."""

import json
import re
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def main() -> None:
    people = {
        record["id"]: record.get("look", "survivor")
        for path in (ROOT / "content/npcs").glob("*.json")
        for record in json.loads(path.read_text())
    }
    pictures = {
        item["id"]
        for path in (ROOT / "assets/manifest").glob("*.json")
        for item in json.loads(path.read_text())
        if item["type"] == "sprite"
    }
    for look in set(people.values()):
        for part in ("head", "torso", "arm_upper", "arm_lower", "leg"):
            if f"sprite.people.{look}_{part}" not in pictures:
                raise SystemExit(f"Missing {part} for {look}")

    count = 0
    for scene in (ROOT / "content/locations").rglob("*.tscn"):
        spawned = set(re.findall(r'"npc":\s*&?"(npc\.[\w.]+)"', scene.read_text()))
        # Test locations can use definitions from the sample registry.
        residents = spawned.intersection(people)
        if not residents:
            continue
        count += 1
        groups = defaultdict(list)
        for npc in sorted(residents):
            groups[people[npc]].append(npc)
        for look, ids in groups.items():
            if len(ids) > 1:
                raise SystemExit(f"{scene.name} repeats {look} on {', '.join(ids)}")
    print(f"Checked clothing for {len(people)} NPC definitions and {count} locations")


if __name__ == "__main__":
    main()
