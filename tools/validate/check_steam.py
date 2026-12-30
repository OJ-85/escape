#!/usr/bin/env python3
"""Checks what the achievements and the cloud settings promise against the rest of the game.
See docs/features/steam.md."""

import fnmatch
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/release/steam"))
sys.dont_write_bytecode = True

import steam_config as steam  # noqa: E402

# Which kind of definition the things that an achievement counts are.
KINDS = {"region": "regions", "den": "dens", "kill": "enemies", "fallen": "enemies",
         "quest": "quests", "ending": "endings"}
# A game may have 100 at first, and Steam cuts long texts off.
MOST = 100
LONGEST_NAME = 40
LONGEST_TEXT = 100
USER_FILE = re.compile(r'"(user://[\w./-]+)')
# Not the business of players, and gone or harmless on another computer.
NOT_FILES = ("user://test_",)


def real(items: list[dict]) -> list[dict]:
    """Without those for sandboxes, and without the works behind the story."""
    return [i for i in items if ".samples." not in i["id"] and not i.get("hidden")]


def check_achievements() -> list[str]:
    problems = []
    text = steam.texts()
    items = steam.achievements()
    if len(items) > MOST:
        problems.append(f"{len(items)} achievements, and Steam allows {MOST} at first")
    names = [steam.api_name(item["id"]) for item in items]
    orders = [item["order"] for item in items]
    if len(set(names)) < len(names) or len(set(orders)) < len(orders):
        problems.append("two achievements share an ID or an order")
    for item in items:
        name, about = text.get(item["name_key"], ""), text.get(item["text_key"], "")
        if len(name) > LONGEST_NAME or len(about) > LONGEST_TEXT:
            problems.append(f"{item['id']}: the name or the text is too long for Steam")
        if "on" not in item and "when" not in item:
            problems.append(f"{item['id']} can never be earned")
        if item.get("on") not in KINDS:
            continue
        known = [d["id"] for d in real(steam.definitions(KINDS[item["on"]]))]
        if item["on"] == "ending":
            known = [id.removeprefix("ending.") for id in known]
        wanted = item.get("only", ["*"])
        for pattern in wanted:
            if not fnmatch.filter(known, pattern):
                problems.append(f"{item['id']}: nothing is called {pattern}")
        if item.get("distinct"):
            there = sum(any(fnmatch.fnmatchcase(id, p) for p in wanted) for id in known)
            if item.get("count", 1) > there:
                problems.append(f"{item['id']} asks for {item['count']}, and there are {there}")
    by_id = {item["id"]: item for item in items}
    for id, kind in (("all_dens", "dens"), ("all_regions", "regions"), ("all_companions", "companions")):
        there = len(real(steam.definitions(kind)))
        if by_id[f"achievement.{id}"]["count"] != there:
            problems.append(f"achievement.{id} says all, and there are now {there} {kind}")
    side = [q for q in real(steam.definitions("quests")) if q["id"].startswith("quest.side.")]
    if by_id["achievement.side_all"]["count"] != len(side):
        problems.append(f"achievement.side_all says every side story, and there are now {len(side)}")
    infected = {e["id"] for e in real(steam.definitions("enemies")) if e["team"] == "infected"}
    for id in ("hundred", "thousand"):
        left_out = infected - set(by_id[f"achievement.{id}"]["only"]) - {"enemy.deep_choir_voice"}
        for enemy in sorted(left_out):
            problems.append(f"achievement.{id} does not count {enemy}")
    return problems


def check_cloud() -> list[str]:
    """Every file the game writes is either shared between computers or meant to stay."""
    cloud = steam.read()["cloud"]
    known = [entry["files"] for entry in cloud["synced"]] + list(cloud["stays"])
    problems = []
    for script in sorted((ROOT / "game").rglob("*.gd")):
        for name in USER_FILE.findall(script.read_text()):
            if not name.startswith((*NOT_FILES, *known)):
                where = script.relative_to(ROOT)
                problems.append(f"{where} writes {name}: say in tools/release/steam/steam.json whether it is synced")
    folder = re.search(r'custom_user_dir_name="(.*)"', (ROOT / "project.godot").read_text())
    if folder is None or folder[1] != cloud["folder"]:
        problems.append("the folder of the saves has another name than in tools/release/steam/steam.json")
    return problems


def main() -> int:
    problems = check_achievements() + check_cloud()
    for problem in problems:
        print(f"steam: {problem}")
    print(f"steam: {len(steam.achievements())} achievements")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
