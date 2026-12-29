"""Checks that the quests, conversations and texts of the jobs match their templates, and
that no repeatable job pays much more or less than others of its kind.
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/jobs"))

from expand import results  # noqa: E402


# What a job should pay, as the value of its goods: in the first region, in the middle of the
# state and before the Line. For a `bring` job this comes on top of what is handed over.
PAY = {
    "bring": (14, 18, 24),
    "clear": (28, 52, 70),
    "handle": (22, 22, 22),
    "hunt": (25, 50, 60),
    "scout": (17, 17, 17),
}
PLACES = {"holdouts": 0, "terminal": 1, "ferrymen": 1, "choir": 1, "fca": 2}
STRAY = 0.25


def item_values() -> dict[str, float]:
    files = sorted((ROOT / "content/items").glob("*.json"))
    items = [each for path in files for each in json.loads(path.read_text(encoding="utf-8"))]
    return {each["id"]: each.get("value", 0) for each in items}


def pay_problems(giver: str, templates: list[dict], values: dict[str, float]) -> list[str]:
    result = []
    for template in templates:
        for target in template.get("targets", []):
            wanted = PAY[template["kind"]][PLACES[giver]]
            if template["kind"] == "bring":
                wanted += values[target["item"]] * target["count"]
            paid = sum(
                values[each["item"]] * each.get("count", 1)
                for each in target.get("rewards", template["rewards"])
                if each["do"] == "give_item"
            )
            if abs(paid - wanted) > wanted * STRAY:
                result.append(
                    f"{template['id']} pays goods worth {paid:g} for {target['key']}, "
                    f"which should be {wanted * (1 - STRAY):g} to {wanted * (1 + STRAY):g}"
                )
    return result


def main() -> int:
    problems = 0
    files = results()
    for path, text in files.items():
        if not path.exists() or path.read_text(encoding="utf-8") != text:
            print(f"ERROR: {path.relative_to(ROOT)} is out of date. Run tools/jobs/expand.py")
            problems += 1
    values = item_values()
    for path in sorted((ROOT / "content/jobs").glob("*.json")):
        templates = json.loads(path.read_text(encoding="utf-8"))
        for line in pay_problems(path.stem, templates, values):
            print(f"ERROR: {path.relative_to(ROOT)}: {line}")
            problems += 1
    print(f"Jobs: {len(files)} files compared, {problems} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
