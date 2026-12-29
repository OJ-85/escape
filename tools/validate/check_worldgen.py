"""Checks what the files in content/regions say about each other and about the locations.

The game checks the fields themselves against the schema, and the unit tests lay every region
out with many seeds. This finds the mistakes those would only report in a roundabout way.
"""

import json
import sys
from math import ceil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "tools/mapc"))

from blueprint import Blueprint, parse  # noqa: E402

# As in game/worldgen/region_def.gd.
MARGIN = 20
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}


def read_locations() -> dict[str, Blueprint]:
    found = {}
    for path in sorted((ROOT / "content/locations").rglob("*.map")):
        blueprint = parse(path.read_text(encoding="utf-8"), path)
        found[blueprint.id] = blueprint
    return found


def read_regions() -> dict[str, dict]:
    found = {}
    for path in sorted((ROOT / "content/regions").rglob("*.json")):
        if path.parent.name != "_schema" and "_plans" not in path.parts:
            data = json.loads(path.read_text(encoding="utf-8"))
            for region in data if isinstance(data, list) else [data]:
                found[region["id"]] = region
    return found


def markers(blueprint: Blueprint, kind: str) -> list[dict]:
    return [found.props for _, _, _, found in blueprint.markers() if found.type == kind]


def blocks_for(region: dict, blueprint: Blueprint) -> tuple[int, int]:
    pitch = region["block_cells"] + region["road_cells"]
    return tuple(
        ceil((side + region["road_cells"]) / pitch) for side in (blueprint.width, blueprint.height)
    )


def check_roof_ports(region: dict, locations: dict[str, Blueprint]) -> list[str]:
    """Catwalks are as wide as a port, so every port has to have the same width."""
    if "roofways" not in region:
        return []
    problems = []
    fixed = [entry["location"] for entry in region["landmarks"] + region.get("crossings", [])]
    for place in fixed + region["sites"]["pool"]:
        found = locations[place].markers() if place in locations else ()
        cells = {(x, y) for _, x, y, kind in found if kind.type == "roof_port"}
        for x, y in cells:
            steps = ((1, 0), (-1, 0), (0, 1), (0, -1))
            if sum((x + dx, y + dy) in cells for dx, dy in steps) != 1:
                problems.append(f"{place}: the roof port at {x + 1}, {y + 1} is not 2 cells wide")
    return problems


def places_of(region: dict) -> tuple[list[str], list[str]]:
    """The places that are always there, and those that a run may have."""
    fixed = [entry["location"] for entry in region["landmarks"] + region.get("crossings", [])]
    drawn = region.get("drawn", {})
    chosen = region["sites"]["pool"] + drawn.get("scenes", {}).get("pool", [])
    for condition in drawn.get("conditions", []):
        chosen = chosen + condition.get("scenes", [])
    return fixed, chosen


def check_places(region: dict, locations: dict[str, Blueprint], used: dict[str, str]) -> list[str]:
    problems = []
    fixed, chosen = places_of(region)
    pool = region["sites"]["pool"]
    for place in fixed + chosen:
        if place not in locations:
            problems.append(f"{place} does not exist")
            continue
        # Save IDs come from the location, so two copies would share their doors and loot.
        if place in used:
            problems.append(f"{place} is already used by {used[place]}")
        used[place] = region["id"]
        across, down = blocks_for(region, locations[place])
        if across > region["blocks"][0] or down > region["blocks"][1]:
            problems.append(f"{place} is larger than the whole region")
    if problems:
        return problems
    if region["start"] not in fixed:
        problems.append(f"the start {region['start']} is not a landmark")
    elif not markers(locations[region["start"]], "start"):
        problems.append(f"{region['start']} has no `start` marker")
    if region["sites"]["min"] > len(pool) or region["sites"]["min"] > region["sites"]["max"]:
        problems.append("sites.min is more than sites.max or the size of the pool")
    taken = 0
    for place in fixed:
        across, down = blocks_for(region, locations[place])
        taken += across * down
    room = region["blocks"][0] * region["blocks"][1]
    # On a drawn ground plan places do not take whole blocks.
    if taken + region["sites"]["min"] > room and "drawn" not in region:
        problems.append(f"{taken} blocks of landmarks and the fewest sites do not fit in {room}")
    scenes = region.get("drawn", {}).get("scenes")
    if scenes and not scenes["min"] <= scenes["max"] <= len(scenes["pool"]):
        problems.append("scenes.min and max do not fit the size of the pool")
    known = set(fixed) | set(pool)
    for entry in region["landmarks"]:
        for rule in entry.get("apart", []) + entry.get("near", []):
            if rule["from"] not in known:
                problems.append(f"{entry['location']} has a rule about {rule['from']}, not in here")
    return problems


def check_crossings(region: dict, regions: dict, locations: dict[str, Blueprint]) -> list[str]:
    problems = []
    for crossing in region.get("crossings", []):
        name = crossing["id"]
        place = locations.get(crossing["location"])
        if place and name not in [props.get("id") for props in markers(place, "crossing")]:
            problems.append(f"{crossing['location']} has no `crossing` marker with id={name}")
        # A region that has not been built yet is not an error, only its crossing stays shut.
        other = regions.get(crossing["to"])
        if other is None:
            continue
        back = [each for each in other.get("crossings", []) if each["id"] == name]
        if not back or back[0]["to"] != region["id"]:
            problems.append(f"{crossing['to']} has no {name} that leads back")
        elif back[0]["side"] != OPPOSITE[crossing["side"]]:
            problems.append(f"{name} leaves by the {crossing['side']} but does not arrive opposite")
    return problems


def bounds(region: dict) -> tuple[float, float, float, float]:
    x, y = region.get("origin_m", [0, 0])
    pitch = region["block_cells"] + region["road_cells"]
    width, height = (
        2 * MARGIN + region["road_cells"] + count * pitch for count in region["blocks"]
    )
    return x, y, x + width, y + height


def check_overlaps(regions: dict[str, dict]) -> list[str]:
    problems = []
    names = sorted(regions)
    for index, name in enumerate(names):
        for other in names[index + 1 :]:
            # Test regions are never in the same run as real ones.
            if name.startswith("region.sandbox.") != other.startswith("region.sandbox."):
                continue
            a, b = bounds(regions[name]), bounds(regions[other])
            if a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]:
                problems.append(f"{name} and {other} overlap, change origin_m")
    return problems


def main() -> int:
    locations, regions = read_locations(), read_regions()
    used: dict[str, str] = {}
    problems = check_overlaps(regions)
    for name, region in regions.items():
        found = check_places(region, locations, used) + check_crossings(region, regions, locations)
        found += check_roof_ports(region, locations)
        problems += [f"{name}: {text}" for text in found]
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Regions: {len(regions)} checked, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
