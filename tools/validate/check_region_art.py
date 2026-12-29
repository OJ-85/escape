"""Finds what would show as a placeholder: art that the game names and nobody has drawn.

At run time a missing picture gives a chequered square instead of an error, so that features
never wait for art. This check is what makes the wait visible.
"""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
# Sounds are left out: their IDs name definitions in content/sounds, not files.
ART_ID = re.compile(r'"((?:sprite|tile|icon)\.[a-z0-9_.]*[a-z0-9])"')
SOURCES = (("content", "*.json"), ("content", "*.txt"), ("game", "*.gd"), ("game", "*.tscn"))


def definitions(folder: str):
    for path in sorted((ROOT / "content" / folder).rglob("*.json")):
        if any(part.startswith("_") for part in path.relative_to(ROOT).parts):
            continue
        found = json.loads(path.read_text(encoding="utf-8"))
        for definition in found if isinstance(found, list) else [found]:
            yield path.relative_to(ROOT), definition


def main() -> int:
    drawn: set[str] = set()
    for manifest in (ROOT / "assets/manifest").glob("*.json"):
        drawn |= {entry["id"] for entry in json.loads(manifest.read_text(encoding="utf-8"))}

    problems: list[str] = []
    named: set[str] = set()
    for folder, pattern in SOURCES:
        for path in sorted((ROOT / folder).rglob(pattern)):
            for art in ART_ID.findall(path.read_text(encoding="utf-8")):
                named.add(art)
                if art not in drawn:
                    problems.append(f"{path.relative_to(ROOT)}: {art} is not drawn")
    for path, item in definitions("items"):
        if not item.get("icon"):
            problems.append(f"{path}: {item.get('id')} has no icon")
    for path, enemy in definitions("enemies"):
        # People and machines choose their look in their own scene, the infected here.
        if enemy.get("team") == "infected" and not enemy.get("visual"):
            problems.append(f"{path}: {enemy.get('id')} has no visual")

    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Art in use: {len(named)} pictures, {len(problems)} placeholders")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
