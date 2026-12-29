"""Checks assets/manifest: the format in docs/contracts/assets.md, both directions."""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FOLDERS = ("generated", "licensed", "commissioned")
TYPES = {"sprite", "tile", "normal", "sfx", "music", "font", "shader", "other"}
REQUIRED = {"id", "type", "path", "origin", "licence"}
OPTIONAL = {"size", "pivot"}
ID = re.compile(r"^[a-z]+(\.[a-z0-9_]+)+$")


def check_entry(entry: dict, seen: dict[str, str], source: str) -> list[str]:
    name = entry.get("id", "an entry without an id")
    if missing := REQUIRED - entry.keys():
        return [f"{name} is missing {', '.join(sorted(missing))}"]
    problems = []
    if unknown := entry.keys() - REQUIRED - OPTIONAL:
        problems.append(f"{name} has unknown fields {', '.join(sorted(unknown))}")
    if not ID.match(name):
        problems.append(f"{name} is not a valid ID")
    if name in seen:
        problems.append(f"{name} is already in {seen[name]}")
    seen[name] = source
    if entry["type"] not in TYPES:
        problems.append(f"{name} has the unknown type {entry['type']}")
    if entry["origin"] not in FOLDERS:
        problems.append(f"{name} has the unknown origin {entry['origin']}")
    elif not entry["path"].startswith(f"assets/{entry['origin']}/"):
        problems.append(f"{name} must be stored in assets/{entry['origin']}/")
    if not (ROOT / entry["path"]).is_file():
        problems.append(f"{name}: {entry['path']} does not exist")
    if entry["type"] == "sprite" and not OPTIONAL <= entry.keys():
        problems.append(f"{name} is a sprite, so it needs size and pivot")
    return problems


def main() -> int:
    problems: list[str] = []
    seen: dict[str, str] = {}
    listed: set[str] = set()
    for manifest in sorted((ROOT / "assets/manifest").glob("*.json")):
        for entry in json.loads(manifest.read_text(encoding="utf-8")):
            problems += [
                f"{manifest.name}: {text}" for text in check_entry(entry, seen, manifest.name)
            ]
            listed.add(entry.get("path", ""))
    for folder in FOLDERS:
        for path in (ROOT / "assets" / folder).rglob("*"):
            relative = str(path.relative_to(ROOT))
            if path.is_file() and path.suffix not in {".import", ".uid"} and relative not in listed:
                problems.append(f"{relative} is not in any manifest")
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Assets: {len(seen)} entries, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
