"""Checks that a location can be played: exits, reachability, doors, links, counts and IDs."""

import csv
import json
from collections import deque
from functools import cached_property
from pathlib import Path

from blueprint import LEVELS, Blueprint

LIMITS = json.loads(Path(__file__).with_name("limits.json").read_text(encoding="utf-8"))
SIDES = ((0, -1), (1, 0), (0, 1), (-1, 0))
# The content folder that each key refers to.
REFERENCES = {"enemy": "enemies", "npc": "npcs", "loot": "loot", "key": "items"}

Cell = tuple[str, int, int]


class Known:
    """IDs and text keys that exist in the project."""

    def __init__(self, root: Path) -> None:
        self.root = root
        self._ids: dict[str, set[str]] = {}

    def ids(self, kind: str) -> set[str]:
        if kind not in self._ids:
            found: set[str] = set()
            folder = self.root / "content" / kind
            for path in sorted(folder.rglob("*.json")):
                if any(part.startswith("_") for part in path.relative_to(folder).parts):
                    continue
                data = json.loads(path.read_text(encoding="utf-8"))
                found |= {item["id"] for item in (data if isinstance(data, list) else [data])}
            self._ids[kind] = found
        return self._ids[kind]

    @cached_property
    def text_keys(self) -> set[str]:
        keys: set[str] = set()
        for path in sorted((self.root / "content/text").glob("*.csv")):
            with path.open(encoding="utf-8", newline="") as file:
                keys |= {row[0] for row in csv.reader(file) if row}
        return keys


def validate(blueprint: Blueprint, known: Known) -> None:
    """Adds problems to the blueprint. It must have been read without errors."""
    _check_size_and_counts(blueprint)
    _check_borders(blueprint)
    _check_doors(blueprint)
    _check_links(blueprint)
    _check_reachability(blueprint)
    _check_ids(blueprint, known)


def door_axis(blueprint: Blueprint, level: str, x: int, y: int) -> str:
    """"x" when the wall runs left to right through the door, "y" when up and down, or ""."""

    def holds(dx: int, dy: int) -> bool:
        kind = blueprint.kind(level, x + dx, y + dy)
        return kind.physics == "solid" or kind.type in ("door", "window")

    def opens(dx: int, dy: int) -> bool:
        if not blueprint.inside(x + dx, y + dy):
            return level == "street"
        return blueprint.kind(level, x + dx, y + dy).walkable

    if holds(-1, 0) and holds(1, 0) and opens(0, -1) and opens(0, 1):
        return "x"
    if holds(0, -1) and holds(0, 1) and opens(-1, 0) and opens(1, 0):
        return "y"
    return ""


def reachable(blueprint: Blueprint) -> set[Cell]:
    """Every cell the player can get to from an exit, on foot or with the traversal moves.

    Doors count as open and links as usable. Moves that need an unlock do not count.
    """
    exits = [(level, x, y) for level, x, y, kind in blueprint.markers() if kind.type == "exit"]
    landings = {
        kind.props["line"]: [(level, x, y)]
        for level, x, y, kind in blueprint.markers()
        if kind.type == "den_landing"
    }
    seen: set[Cell] = set(exits)
    queue = deque(exits)
    while queue:
        level, x, y = queue.popleft()
        steps = [(level, x + dx, y + dy) for dx, dy in SIDES]
        kind = blueprint.kind(level, x, y)
        steps += [(level, *cell) for cell in _leaps(blueprint, level, x, y)]
        if kind.type == "link" and kind.props["kind"] == "zipline":
            steps += [(kind.props["to"], *end) for end in blueprint.zipline_ends(level, x, y)]
        elif kind.type == "link":
            if target := blueprint.link_target(level, x, y):
                steps.append((target, x, y))
        elif kind.type == "den_drop":
            steps += landings.get(kind.props["line"], [])
        for step in steps:
            if step not in seen and blueprint.kind(*step).walkable:
                seen.add(step)
                queue.append(step)
    return seen


def _leaps(blueprint: Blueprint, level: str, x: int, y: int) -> list[tuple[int, int]]:
    """Where a vault or a jump straight ahead lands: over one low thing, over a gap, or over a
    gap with a low wall on either side."""
    found = []
    for dx, dy in SIDES:
        gap = low_before = low_after = 0
        for step in range(1, LIMITS["max_jump_cells"] + 4):
            at = (x + dx * step, y + dy * step)
            physics = blueprint.physics(level, *at)
            if physics == "gap" and not low_after:
                gap += 1
            elif physics == "low" and not gap:
                low_before += 1
            elif physics == "low":
                low_after += 1
            else:
                is_short = low_before <= 1 and low_after <= 1 and gap <= LIMITS["max_jump_cells"]
                if step > 1 and is_short and blueprint.kind(level, *at).walkable:
                    found.append(at)
                break
    return found


def _check_size_and_counts(blueprint: Blueprint) -> None:
    limit = LIMITS["max_side_cells"]
    if max(blueprint.width, blueprint.height) > limit:
        blueprint.error(1, f"no side may be longer than {limit} cells")
    counts: dict[str, int] = {}
    for level, _x, y, kind in blueprint.markers():
        counts[kind.type] = counts.get(kind.type, 0) + 1
        if kind.type == "exit" and level != "street":
            blueprint.error(blueprint.line_of(level, y), "an exit must be on the street")
    if counts.get("exit", 0) < LIMITS["min_exits"]:
        blueprint.error(1, "there is no exit E on the street")
    for type_name, most in LIMITS["max_per_location"].items():
        if counts.get(type_name, 0) > most:
            blueprint.error(1, f"{counts[type_name]} {type_name} markers, the limit is {most}")
    _check_light_density(blueprint)


def _check_light_density(blueprint: Blueprint) -> None:
    wide, high = LIMITS["screen_cells"]
    most = LIMITS["max_lights_per_screen"]
    for level in LEVELS:
        lights = [(x, y) for x, y, kind in blueprint.cells(level) if kind.type == "light"]
        # The fullest screen can always be slid until a light touches its left and top sides.
        for left in {x for x, _ in lights}:
            for top in {y for _, y in lights}:
                seen = sum(left <= x < left + wide and top <= y < top + high for x, y in lights)
                if seen > most:
                    line = blueprint.line_of(level, top)
                    blueprint.error(line, f"{seen} lights on one screen, the limit is {most}")
                    return


def _check_borders(blueprint: Blueprint) -> None:
    """Only the street goes on outside the grid, so other levels must be closed off."""
    for level in ("below", "roof"):
        for x, y, kind in blueprint.cells(level):
            if not kind.walkable:
                continue
            line = blueprint.line_of(level, y)
            sides = [(x + dx, y + dy) for dx, dy in SIDES]
            is_edge = not all(blueprint.inside(*side) for side in sides)
            if kind.type == "roof_port":
                if level != "roof" or not is_edge:
                    blueprint.error(line, f"column {x + 1}: a roof_port belongs at the edge of the roof level")
            elif is_edge:
                blueprint.error(line, f"column {x + 1}: {level} is open at the edge of the map")
            elif level == "below" and any(
                blueprint.kind(level, *side).type == "void" for side in sides
            ):
                blueprint.error(line, f"column {x + 1}: a wall is missing below ground")


def _check_doors(blueprint: Blueprint) -> None:
    for level, x, y, kind in blueprint.markers():
        if kind.type == "door" and not door_axis(blueprint, level, x, y):
            line = blueprint.line_of(level, y)
            blueprint.error(line, f"column {x + 1}: a door needs walls on two sides and a way through")


def _check_links(blueprint: Blueprint) -> None:
    for level, x, y, kind in blueprint.markers():
        if kind.type != "link":
            continue
        line = blueprint.line_of(level, y)
        target = blueprint.link_target(level, x, y)
        if kind.props["kind"] == "zipline":
            _check_zipline(blueprint, level, x, y)
        elif not target:
            blueprint.error(line, f"column {x + 1}: a link must lead to another level")
        else:
            other = blueprint.kind(target, x, y)
            if other.type != "link" or blueprint.link_target(target, x, y) != level:
                blueprint.error(line, f"column {x + 1}: {target} has no link back in this cell")


def _check_zipline(blueprint: Blueprint, level: str, x: int, y: int) -> None:
    kind = blueprint.kind(level, x, y)
    where = f"column {x + 1}: zipline {kind.props['line']}"
    line = blueprint.line_of(level, y)
    ends = blueprint.zipline_ends(level, x, y)
    if LEVELS.index(kind.props["to"]) > LEVELS.index(level):
        blueprint.error(line, f"{where} cannot lead upwards")
    elif len(ends) != 1:
        blueprint.error(line, f"{where} needs one anchor on {kind.props['to']}, not {len(ends)}")
    elif max(abs(ends[0][0] - x), abs(ends[0][1] - y)) > LIMITS["max_zipline_cells"]:
        blueprint.error(line, f"{where} is longer than {LIMITS['max_zipline_cells']} cells")


def _check_reachability(blueprint: Blueprint) -> None:
    seen = reachable(blueprint)
    if not seen:
        return
    for level, x, y, kind in blueprint.markers():
        beside = any((level, x + dx, y + dy) in seen for dx, dy in SIDES)
        if (level, x, y) not in seen and (kind.walkable or not beside):
            line = blueprint.line_of(level, y)
            blueprint.error(line, f"column {x + 1}: this {kind.type} cannot be reached from an exit")
    for level in LEVELS:
        lost = [
            (x, y)
            for x, y, kind in blueprint.cells(level)
            if kind.walkable and (level, x, y) not in seen
        ]
        if lost:
            x, y = lost[0]
            line = blueprint.line_of(level, y)
            blueprint.warn(line, f"{len(lost)} cells cannot be reached, first in column {x + 1}")


def _check_ids(blueprint: Blueprint, known: Known) -> None:
    # Sandbox maps may name things that other features have not added yet.
    is_sandbox = blueprint.path.parent.name.startswith("_")
    if blueprint.name not in known.text_keys:
        blueprint.error(1, f"text key {blueprint.name} does not exist")
    for char, line in blueprint.legend_lines.items():
        for key, kind in REFERENCES.items():
            value = blueprint.legend[char].props.get(key)
            if value is None or value in known.ids(kind):
                continue
            text = f"{value} is not in content/{kind}"
            if is_sandbox or not known.ids(kind):
                blueprint.warn(line, text)
            else:
                blueprint.error(line, text)
