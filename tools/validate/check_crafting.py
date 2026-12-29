"""Checks that making things is worth it, but is no way to get rich.

Traders pay half of the value, so a recipe that more than doubles its materials turns scrap
into medicine without any risk. One that hardly adds anything is not worth the time.
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LEAST = 1.2
MOST = 1.8


def read(folder: str) -> list[dict]:
    files = sorted((ROOT / "content" / folder).glob("*.json"))
    return [each for path in files for each in json.loads(path.read_text(encoding="utf-8"))]


def main() -> int:
    items = {each["id"]: each for each in read("items")}
    problems = 0
    recipes = read("recipes")
    for recipe in recipes:
        made = items[recipe["item"]]
        # Nobody trades in what a quest needs.
        if made["category"] == "quest":
            continue
        spent = sum(items[each["item"]].get("value", 0) * each["count"] for each in recipe["needs"])
        worth = made.get("value", 0) * recipe.get("count", 1)
        if not spent * LEAST <= worth <= spent * MOST:
            print(
                f"ERROR: {recipe['id']} turns materials worth {spent:g} into {worth:g}, "
                f"which should be {spent * LEAST:g} to {spent * MOST:g}"
            )
            problems += 1
    print(f"Crafting: {len(recipes)} recipes, {problems} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
