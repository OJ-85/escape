#!/usr/bin/env python3
"""How far the art backlog in docs/art is.

status.py           every item with its share of pictures and clips
status.py ART-33    what one item still has to make
status.py next      items whose dependencies are done, and that are not done themselves
status.py --check   that the lists, the backlog and the game agree

A picture is done when the game takes it from one of the new folders, or, for a part of the old
puppets, when it is gone. An item is finished when all of its rows are done and somebody has signed
it off with a file docs/art/done/ART-33.md, a few lines that say what was made and in which pull request.
"""

import csv
import json
import re
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DOCS = ROOT / "docs/art"
NEW = ("assets/generated/painted/", "assets/generated/rendered/")
PARTS = re.compile(r"sprite\.(player|infected|people)\.")
ITEM = re.compile(r"^### (ART-\d+) · (.+)$")
KINDS = ("sprite", "tile", "icon")


def rows(name: str) -> list[dict]:
    with (DOCS / name).open(encoding="utf-8", newline="") as file:
        return list(csv.DictReader(file))


def game_pictures() -> dict[str, str]:
    """The path of every picture that the game knows, by its ID."""
    found = {}
    for path in sorted((ROOT / "assets/manifest").glob("*.json")):
        for entry in json.loads(path.read_text(encoding="utf-8")):
            found[entry["id"]] = entry["path"]
    return found


def game_clips() -> set[tuple[str, str]]:
    found = set()
    for path in (ROOT / "content/rigs").glob("*.json"):
        rig = json.loads(path.read_text(encoding="utf-8"))
        found |= {(path.stem, clip["name"]) for clip in rig.get("clips", [])}
    return found


def backlog() -> dict[str, dict]:
    items: dict[str, dict] = {}
    for line in (DOCS / "backlog.md").read_text(encoding="utf-8").splitlines():
        if match := ITEM.match(line):
            now = items[match[1]] = {"title": match[2], "needs": []}
        elif items and "**Depends on:**" in line:
            now["needs"] = line.split("**Depends on:**")[1]
    for item in items.values():
        item["needs"] = spread(item["needs"], items)
    return items


def spread(text: str, items: dict) -> list[str]:
    """Reads "ART-01, ART-10 to ART-24"."""
    found = []
    for first, last in re.findall(r"(ART-\d+)(?: to (ART-\d+))?", text):
        found += [name for name in items if first <= name <= last] if last else [first]
    return found


def work() -> dict[str, list[tuple[str, bool]]]:
    """What each item makes, and whether it is done."""
    pictures, clips = game_pictures(), game_clips()
    found = defaultdict(list)
    for row in rows("assets.csv"):
        path = pictures.get(row["id"])
        retired = path is None and row["state"] == "existing" and PARTS.match(row["id"])
        if row["state"] == "existing" and PARTS.match(row["id"]):
            text = f"{row['id']}  part of the old puppet, remove it once nothing uses it"
        elif row["width"]:
            text = f"{row['id']}  {row['width']} x {row['height']}, pivot {row['pivot_x']} {row['pivot_y']}  {row['note']}"
        else:
            text = f"{row['id']}  {row['note']}"
        found[row["item"]].append((text.rstrip(), bool(retired) or (path or "").startswith(NEW)))
    for row in rows("clips.csv"):
        text = f"clip {row['rig']}.{row['clip']}  {row['mode']}, {row['seconds']} s  {row['note']}"
        found[row["item"]].append((text.rstrip(), (row["rig"], row["clip"]) in clips))
    return found


def finished(items: dict, made: dict) -> set[str]:
    signed = {path.stem for path in (DOCS / "done").glob("ART-*.md")}
    return {
        name for name in items if name in signed and all(done for _text, done in made.get(name, []))
    }


def check(items: dict, made: dict) -> list[str]:
    problems = [f"{name} is in a list, but not in backlog.md" for name in made if name not in items]
    for name, item in items.items():
        problems += [f"{name} needs {other}, which does not exist" for other in item["needs"] if other not in items]
    listed = [row["id"] for row in rows("assets.csv")]
    problems += [f"{one} is listed twice" for one in sorted(set(listed)) if listed.count(one) > 1]
    for one in sorted(set(game_pictures()) - set(listed)):
        if one.split(".")[0] in KINDS and not one.startswith("sprite.example_feature."):
            problems.append(f"{one} is in the game, but no item makes it. Add it to assets.csv.")
    clips = {(row["rig"], row["clip"]) for row in rows("clips.csv")}
    for path in (ROOT / "content/rigs").glob("*.json"):
        rig = json.loads(path.read_text(encoding="utf-8"))
        for clip in rig.get("animations", []) + rig.get("clips", []):
            if (path.stem, clip["name"]) not in clips:
                problems.append(f"{path.stem}.{clip['name']} is not in clips.csv")
    return problems


def main() -> int:
    items, made = backlog(), work()
    ready = finished(items, made)
    wanted = sys.argv[1] if len(sys.argv) > 1 else ""
    if wanted == "--check":
        problems = check(items, made)
        print("\n".join(f"ERROR: {one}" for one in problems) or "The lists and the game agree.")
        return 1 if problems else 0
    if wanted == "next":
        for name, item in items.items():
            if name not in ready and all(other in ready for other in item["needs"]):
                print(f"{name}  {item['title']}")
        return 0
    if wanted:
        if wanted not in items:
            print(f"There is no {wanted}")
            return 1
        left = [text for text, done in made[wanted] if not done]
        print(f"{wanted}  {items[wanted]['title']}: {len(left)} of {len(made[wanted])} to make")
        print("\n".join(left))
        return 0
    for name, item in items.items():
        done = sum(done for _text, done in made[name])
        state = "done" if name in ready else f"{done} of {len(made[name])}" if made[name] else "open"
        print(f"{name}  {state:>11}  {item['title']}")
    every = [done for parts in made.values() for _text, done in parts]
    print(f"{len(ready)} of {len(items)} items, {sum(every)} of {len(every)} pictures and clips")
    return 0


if __name__ == "__main__":
    sys.exit(main())
