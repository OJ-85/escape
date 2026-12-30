"""Checks the dens: their maps compile and are up to date, and every den can be broken, wherever
the heart lies in a run and without waking anybody.

Their maps are not in content/locations, because a region must not place them like a building.
"""

import json
import re
import sys
from collections import deque
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "tools/mapc"))

from blueprint import Blueprint  # noqa: E402
from mapc import build  # noqa: E402
from validate import Known  # noqa: E402

DENS = ROOT / "content/dens"
SIDES = ((0, -1), (1, 0), (0, 1), (-1, 0))
# Nearer than this a sleeper hears even careful steps.
CLEAR_M = 2.5
# A caller has better ears.
CLEAR_OF = {"enemy.caller": 4.0}
# Whoever treads on a mine, or right beside it, sets it off.
MINE_M = 1.0
# How far a fall is heard, noise.dens.landing.
LANDING_M = 7
WATER = "tile.world.tunnel"


def read_dens() -> dict[Path, dict]:
    found = {}
    for path in sorted(DENS.rglob("*.json")):
        if path.parent.name != "_schema":
            data = json.loads(path.read_text(encoding="utf-8"))
            for den in data if isinstance(data, list) else [data]:
                found[path.parent / f"{den['map']}.map"] = den
    return found


class Inside:
    """The level below of one den."""

    def __init__(self, den: dict, blueprint: Blueprint) -> None:
        self.den, self.blueprint = den, blueprint
        self.markers = [
            ((x, y), kind) for level, x, y, kind in blueprint.markers() if level == "below"
        ]

    def of_type(self, name: str) -> list[tuple[tuple, dict]]:
        return [(cell, kind.props) for cell, kind in self.markers if kind.type == name]

    def area(self, cell: tuple, props: dict) -> set[tuple]:
        width, height = map(int, props.get("size", "1x1").split("x"))
        return {(cell[0] + x, cell[1] + y) for x in range(width) for y in range(height)}

    def there(self, name: str, spot: str) -> list[tuple[tuple, dict]]:
        """As in game/dens/den_layout.gd."""
        return [
            found for found in self.of_type(name)
            if "only" not in found[1] or spot in found[1]["only"].split(",")
        ]

    def steps_to(self, start: tuple, heart: tuple, spot: str, quietly: bool) -> int:
        """How far it is to the heart without cutting growth. 0 when there is no way."""
        shut = {c for cell, props in self.there("den_plug", spot) for c in self.area(cell, props)}
        shunned = [
            (cell, CLEAR_OF.get(props.get("enemy"), CLEAR_M))
            for cell, props in self.there("spawn", spot)
            if quietly
        ]
        shunned += [(cell, MINE_M) for cell, _ in self.there("mine", spot)]
        wet = {c for cell, props in self.of_type("den_water") for c in self.area(cell, props)}
        landings = {props["line"]: cell for cell, props in self.of_type("den_landing")}
        drops = {cell: landings[props["line"]] for cell, props in self.of_type("den_drop")}

        def is_free(cell: tuple) -> bool:
            if not self.blueprint.kind("below", *cell).walkable or cell in shut:
                return False
            if quietly and cell in wet and self.ground(cell) == WATER:
                return False
            return all((cell[0] - x) ** 2 + (cell[1] - y) ** 2 > far_m**2 for (x, y), far_m in shunned)

        far = {start: 1}
        queue = deque([start])
        while queue:
            cell = queue.popleft()
            if abs(cell[0] - heart[0]) + abs(cell[1] - heart[1]) <= 1:
                return far[cell]
            steps = [(cell[0] + dx, cell[1] + dy) for dx, dy in SIDES]
            for step in steps + ([drops[cell]] if cell in drops else []):
                if step not in far and is_free(step):
                    far[step] = far[cell] + 1
                    queue.append(step)
        return 0

    def ground(self, cell: tuple) -> str:
        kind = self.blueprint.kind("below", *cell)
        if kind.type == "tile":
            return kind.props["asset"]
        # A marker takes the floor over from beside it.
        for dx, dy in SIDES:
            beside = self.blueprint.kind("below", cell[0] + dx, cell[1] + dy)
            if beside.type == "tile" and beside.walkable:
                return beside.props["asset"]
        return ""


def problems_inside(den: dict, inside: Inside) -> list[str]:
    of_type = inside.of_type
    problems = []
    stairs = [cell for cell, props in of_type("link") if props["to"] == "street"]
    if len(stairs) != 1:
        return ["needs exactly one link to the street, which goes below the way in"]
    enemies = [props.get("enemy") for _, props in of_type("spawn")]
    hearts = {props.get("spot", ""): cell for cell, props in of_type("den_heart")}
    if den.get("boss"):
        if enemies.count(den["boss"]) != 1 or hearts:
            problems.append(f"needs {den['boss']} exactly once, and no den_heart")
    elif len(hearts) != len(of_type("den_heart")) or len(hearts) not in (2, 3):
        problems.append("needs two or three den_heart, each with a spot of its own")
    if any("chance" in props for _, props in of_type("spawn")):
        problems.append("its pack must always be there, so no spawn may have a chance")
    for cell, kind in inside.markers:
        if unknown := set(kind.props.get("only", "").split(",")) - set(hearts) - {""}:
            problems.append(f"{kind.type} at {cell} names spots without a heart: {unknown}")
    breakers = {props.get("circuit") for _, props in of_type("breaker")}
    lamps = {props.get("circuit") for _, props in of_type("den_lamp")}
    if breakers != lamps or None in breakers:
        problems.append(f"breakers {breakers} and lamps {lamps} do not have the same circuits")
    return problems + problems_on_the_way(den, inside, stairs[0], hearts)


def problems_on_the_way(den: dict, inside: Inside, stairs: tuple, hearts: dict) -> list[str]:
    problems = []
    ways = {props["way"]: cell for cell, props in inside.of_type("den_way")}
    kinds = {name: way["kind"] for name, way in den.get("ways", {}).items()}
    if set(ways) != set(kinds):
        problems.append(f"its map has the ways {set(ways)}, its definition {set(kinds)}")
    if not {"open", "barred"} & set(kinds.values()):
        problems.append("needs a second way out")
    drops = {name for name, way in den.get("ways", {}).items() if way["kind"] == "drop"}
    hard = [cell for name, cell in ways.items() if name in drops and not den["ways"][name].get("soft")]
    hard += [cell for cell, _ in inside.of_type("den_landing")]
    for (x, y), props in inside.of_type("spawn"):
        if any((x - a) ** 2 + (y - b) ** 2 <= LANDING_M**2 for a, b in hard):
            problems.append(f"{props['enemy']} at {(x, y)} hears whoever falls in")
    for spot, heart in hearts.items():
        # A bar comes off from inside, so nobody starts there.
        starts = {"the stairs": stairs}
        starts |= {name: cell for name, cell in ways.items() if kinds.get(name) != "barred"}
        for name, start in starts.items():
            for quietly in (True, False):
                if not inside.steps_to(start, heart, spot, quietly):
                    how = "quiet way" if quietly else "way"
                    problems.append(f"no {how} from {name} to the heart in spot '{spot}'")
                    break
    return problems


def problems_of_shell(den: dict) -> list[str]:
    """The map of the shell has the outer end of every way."""
    _, region, name = den["shell"].split(".")
    text = (ROOT / f"content/locations/{region}/{name}.map").read_text(encoding="utf-8")
    outside = sorted(re.findall(r"^. den_way way=(\w+)", text, re.MULTILINE))
    if outside != sorted(den.get("ways", {})):
        return [f"{den['shell']} has the ways {outside}, the den {sorted(den.get('ways', {}))}"]
    return []


# Regions whose dens still have their first layout. Goes away with the last of them.
WAITING = {"stacks"}


def main() -> int:
    known = Known(ROOT)
    dens = read_dens()
    lines = []
    shells = [den["shell"] for den in dens.values()]
    lines += [f"{shell} leads into two dens" for shell in set(shells) if shells.count(shell) > 1]
    for path in sorted(set(dens) | set(DENS.rglob("*.map"))):
        name = path.relative_to(ROOT)
        if path not in dens or not path.exists():
            lines.append(f"{name}: a den needs both a map and a definition that names it")
            continue
        blueprint, scene = build(path, known)
        lines += [f"{name}:{p.line}: {p.text}" for p in blueprint.problems if p.is_error]
        if not scene:
            continue
        target = path.with_suffix(".tscn")
        if not target.exists() or target.read_text(encoding="utf-8") != scene:
            lines.append(f"{name}: out of date, run python3 tools/mapc/mapc.py {name}")
        if path.parent.name in WAITING:
            continue
        lines += [f"{name}: {text}" for text in problems_inside(dens[path], Inside(dens[path], blueprint))]
        lines += [f"{name}: {text}" for text in problems_of_shell(dens[path])]
    print("\n".join(lines) or f"Dens: {len(dens)} checked")
    return 1 if lines else 0


if __name__ == "__main__":
    sys.exit(main())
