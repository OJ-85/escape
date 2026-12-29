"""Checks the dens: their maps compile and are up to date, and every den can be broken.

Their maps are not in content/locations, because a region must not place them like a building.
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

DENS = ROOT / "content/dens"


def read_dens() -> dict[Path, dict]:
    found = {}
    for path in sorted(DENS.rglob("*.json")):
        if path.parent.name != "_schema":
            data = json.loads(path.read_text(encoding="utf-8"))
            for den in data if isinstance(data, list) else [data]:
                found[path.parent / f"{den['map']}.map"] = den
    return found


def problems_inside(den: dict, blueprint: Blueprint) -> list[str]:
    below = [(kind.type, kind.props) for level, _, _, kind in blueprint.markers() if level == "below"]
    of_type = lambda name: [props for kind, props in below if kind == name]  # noqa: E731
    problems = []
    if len([props for props in of_type("link") if props["to"] == "street"]) != 1:
        problems.append("needs exactly one link to the street, which goes below the way in")
    enemies = [props.get("enemy") for props in of_type("spawn")]
    if den.get("boss"):
        if enemies.count(den["boss"]) != 1 or of_type("den_heart"):
            problems.append(f"needs {den['boss']} exactly once, and no den_heart")
    elif len(of_type("den_heart")) != 1:
        problems.append("needs exactly one den_heart")
    if any("chance" in props for props in of_type("spawn")):
        problems.append("its pack must always be there, so no spawn may have a chance")
    breakers = {props.get("circuit") for props in of_type("breaker")}
    lamps = {props.get("circuit") for props in of_type("den_lamp")}
    if breakers != lamps or None in breakers:
        problems.append(f"breakers {breakers} and lamps {lamps} do not have the same circuits")
    return problems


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
        lines += [f"{name}: {text}" for text in problems_inside(dens[path], blueprint)]
    print("\n".join(lines) or f"Dens: {len(dens)} checked")
    return 1 if lines else 0


if __name__ == "__main__":
    sys.exit(main())
