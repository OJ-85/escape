"""Checks the drawn ground plans in content/regions/_plans.

A mistake in a drawing would otherwise show up as a layout that is not found, or not at all.
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "tools/validate"))

from check_worldgen import MARGIN, places_of, read_locations, read_regions  # noqa: E402

FIELDS = {
    "roads": {"kind", "at", "chance", "smooth"},
    "water": {"at", "width"},
    "grounds": {"yard", "shape"},
    "fences": {"asset", "at", "share"},
}


def is_line(points: object, least: int) -> bool:
    return (
        isinstance(points, list)
        and len(points) >= least
        and all(
            isinstance(at, list) and len(at) == 2 and all(isinstance(n, (int, float)) for n in at)
            for at in points
        )
    )


def check_plan(region: dict, plan: dict, locations: dict) -> list[str]:
    problems = [f"unknown field {key}" for key in plan if key not in {"flips", "spots", "lots", *FIELDS}]
    drawn = region["drawn"]
    yards = {yard.get("name") for yard in region["yards"]}
    for key, fields in FIELDS.items():
        for index, entry in enumerate(plan.get(key, [])):
            name = f"{key} {index + 1}"
            problems += [f"{name} has an unknown field {each}" for each in set(entry) - fields]
            points = entry.get("shape" if key == "grounds" else "at")
            if not is_line(points, 3 if key == "grounds" else 2):
                problems.append(f"{name} needs a list of points")
                continue
            if key == "roads" and entry.get("kind") not in drawn["roads"]:
                problems.append(f"{name} is of an unknown kind: {entry.get('kind')}")
            if key == "grounds" and entry.get("yard") not in yards:
                problems.append(f"{name} names an unknown yard: {entry.get('yard')}")
            if key == "water" and "water" not in drawn:
                problems.append("there is water, but `drawn.water` does not say what it looks like")
            if key == "fences" and points[0][0] != points[1][0] and points[0][1] != points[1][1]:
                problems.append(f"{name} is not straight")
    if not any("chance" not in road for road in plan.get("roads", [])):
        problems.append("no road is there in every run")
    fixed, chosen = places_of(region)
    pitch = region["block_cells"] + region["road_cells"]
    room = [region["road_cells"] + count * pitch for count in region["blocks"]]
    for place, spot in plan.get("spots", {}).items():
        if place not in fixed + chosen or place not in locations:
            problems.append(f"the spot of {place}, which is not a place of this region")
            continue
        size = (locations[place].width, locations[place].height)
        if not is_line(spot.get("at"), 1) or not is_line([spot.get("anchor")], 1):
            problems.append(f"the spot of {place} needs `anchor` and `at`")
            continue
        for at in spot["at"]:
            corner = [int(at[axis] + MARGIN) - MARGIN - spot["anchor"][axis] for axis in (0, 1)]
            if any(corner[a] < 0 or corner[a] + size[a] > room[a] for a in (0, 1)):
                problems.append(f"{place} would stand outside the region at {at}")
    lots = plan.get("lots", [])
    if lots and not is_line(lots, 1):
        problems.append("lots needs a list of points")
    elif any(not 0 < at[axis] < room[axis] for at in lots for axis in (0, 1)):
        problems.append("a lot is outside the region")
    for crossing in region.get("crossings", []):
        if crossing["location"] not in plan.get("spots", {}):
            problems.append(f"{crossing['location']} is a crossing and needs a spot")
    return problems


def main() -> int:
    locations = read_locations()
    problems = []
    count = 0
    used = set()
    for name, region in read_regions().items():
        if "drawn" not in region:
            continue
        folder = ROOT / "content/regions/_plans" / name.split(".")[1]
        if region["drawn"]["edge"] not in {yard.get("name") for yard in region["yards"]}:
            problems.append(f"{name}: the edge is not one of its yards")
        for plan_name in region["drawn"]["plans"]:
            path = folder / f"{plan_name}.json"
            used.add(path)
            if not path.exists():
                problems.append(f"{name}: there is no plan {plan_name}")
                continue
            count += 1
            plan = json.loads(path.read_text(encoding="utf-8"))
            problems += [f"{path.name}: {text}" for text in check_plan(region, plan, locations)]
    for path in sorted((ROOT / "content/regions/_plans").rglob("*.json")):
        if path not in used:
            problems.append(f"{path.name}: no region uses this plan")
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Ground plans: {count} checked, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
