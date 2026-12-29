"""Checks the maps of the river: compiled, up to date, joined at their seams, and complete.

They are not in content/locations, because a region must not place them like a building.
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "tools/mapc"))

from blueprint import Blueprint  # noqa: E402
from mapc import build  # noqa: E402
from validate import Known  # noqa: E402

FOLDER = ROOT / "content/routes/river"


def markers(blueprint: Blueprint, name: str) -> list[tuple[int, dict]]:
    return [(x, kind.props) for _, x, _, kind in blueprint.markers() if kind.type == name]


def rows(path: Path) -> list[str]:
    lines = path.read_text(encoding="utf-8").split("@level street\n")[1]
    return lines.splitlines()


def problems_of(names: list[str], maps: dict[str, Blueprint]) -> list[str]:
    problems = []
    if len(markers(maps[names[0]], "river_start")) != 1:
        problems.append(f"{names[0]}: needs exactly one river_start")
    for name in names:
        steps = sorted(props["step"] for _, props in markers(maps[name], "river_gate"))
        if not steps or len(set(steps)) != len(steps):
            problems.append(f"{name}: needs river_gate markers with different steps")
        crafts = [props["craft"] for _, props in markers(maps[name], "river_patrol")]
        stops = {props["craft"] for _, props in markers(maps[name], "river_stop")}
        if len(set(crafts)) != len(crafts) or set(crafts) != stops:
            problems.append(f"{name}: craft {crafts} and stops {sorted(stops)} do not match")
    for before, after in zip(names, names[1:]):
        ends = [row[-1] in "aE" for row in rows(FOLDER / f"{before}.map")]
        starts = [row[0] in "aE" for row in rows(FOLDER / f"{after}.map")]
        if sum(a != b for a, b in zip(ends, starts)) > 2:
            problems.append(f"{before} and {after} do not join")
    return problems


def main() -> int:
    known = Known(ROOT)
    lines, maps = [], {}
    for path in sorted(FOLDER.glob("*.map")):
        name = path.relative_to(ROOT)
        blueprint, scene = build(path, known)
        lines += [f"{name}:{p.line}: {p.text}" for p in blueprint.problems if p.is_error]
        maps[path.stem] = blueprint
        target = path.with_suffix(".tscn")
        if scene and (not target.exists() or target.read_text(encoding="utf-8") != scene):
            lines.append(f"{name}: out of date, run python3 tools/mapc/mapc.py {name}")
    courses = json.loads((ROOT / "content/tuning/river.json").read_text(encoding="utf-8"))["courses"]
    for course, data in courses.items():
        missing = [name for name in data["maps"] if name not in maps]
        lines += [f"course {course}: there is no map {name}" for name in missing]
        if not missing:
            lines += problems_of(data["maps"], maps)
    print("\n".join(lines) or f"River: {len(maps)} maps, {len(courses)} courses checked")
    return 1 if lines else 0


if __name__ == "__main__":
    sys.exit(main())
