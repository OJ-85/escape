"""Checks that every sound has a caption, or a reason why it needs none.

A caption is the text `caption.<sound ID without sfx.>`. The voices of enemies are put together
from `caption.who.<enemy>` and `caption.do.<action>`. Sounds that tell nothing new are listed in
`captions.none` of content/tuning/accessibility.json. AccessCaptionText does the same in the game.
"""

import csv
import json
import sys
from fnmatch import fnmatchcase
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
VOICES = ("sfx.infected.", "sfx.humans.")


def read(path: Path) -> list | dict:
    return json.loads(path.read_text(encoding="utf-8"))


def sounds() -> set[str]:
    """What the game can ask for: definitions, and files that are not a variant of one."""
    defs = {}
    for path in sorted((ROOT / "content/sounds").glob("*.json")):
        defs |= {entry["id"]: entry for entry in read(path)}
    variants = {name for entry in defs.values() for name in entry.get("variants", [])}
    files = set()
    for path in sorted((ROOT / "assets/manifest").glob("*.json")):
        files |= {entry["id"] for entry in read(path) if entry["type"] == "sfx"}
    return set(defs) | (files - variants)


def has_caption(sound: str, keys: set[str]) -> bool:
    if "caption." + sound.removeprefix("sfx.") in keys:
        return True
    if not sound.startswith(VOICES):
        return False
    who, _, action = sound.rsplit(".", 1)[1].rpartition("_")
    return f"caption.who.{who}" in keys and f"caption.do.{action}" in keys


def main() -> int:
    with (ROOT / "content/text/accessibility.csv").open(newline="", encoding="utf-8") as handle:
        keys = {row[0] for row in csv.reader(handle) if row}
    rules = read(ROOT / "content/tuning/accessibility.json")["captions"]
    known = sounds()
    problems = []
    for sound in sorted(known):
        is_left_out = any(fnmatchcase(sound, pattern) for pattern in rules["none"])
        if is_left_out and "caption." + sound.removeprefix("sfx.") in keys:
            problems.append(f"{sound} has a caption, but captions.none leaves it out")
        elif not is_left_out and not has_caption(sound, keys):
            problems.append(f"{sound} needs a text caption.{sound.removeprefix('sfx.')}")
    for name in ("none", "alarms", "only_unseen"):
        for pattern in rules[name]:
            if not any(fnmatchcase(sound, pattern) for sound in known):
                problems.append(f"captions.{name}: no sound is called {pattern}")
    for key in sorted(keys):
        name = key.removeprefix("caption.")
        if key == name or name.startswith(("who.", "do.")):
            continue
        if f"sfx.{name}" not in known:
            problems.append(f"{key} belongs to no sound")
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Accessibility: {len(known)} sounds, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
