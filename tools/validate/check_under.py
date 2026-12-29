"""Checks the gallery of the route Under: its map compiles and is up to date, and has every part
that the last step needs. It is not in content/locations, because a region must not place it.
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "tools/mapc"))

from mapc import build  # noqa: E402
from validate import Known  # noqa: E402

MAP = ROOT / "content/routes/under/under_gallery.map"
TUNING = ROOT / "content/tuning/under.json"
MODES = {"story", "standard", "harsh", "one_life"}


def problems_inside(blueprint: object) -> list[str]:
    below = [(kind.type, kind.props) for level, _, _, kind in blueprint.markers() if level == "below"]
    of_type = lambda name: [props for kind, props in below if kind == name]  # noqa: E731
    problems = []
    if len([props for props in of_type("link") if props["to"] == "street"]) != 1:
        problems.append("needs exactly one link to the street, which goes below the hatch")
    if sorted(props.get("n") for props in of_type("under_fall")) != ["1", "2", "3"]:
        problems.append("needs the roof falls 1 to 3, because the route asks for three charges")
    corners = sorted(int(props["n"]) for props in of_type("under_path"))
    if len(corners) < 2 or corners != list(range(len(corners))):
        problems.append("the markers under_path must count up from 0")
    if len(of_type("under_hatch")) != 1:
        problems.append("needs exactly one under_hatch")
    sections = {props.get("section") for props in of_type("under_section")}
    for name in ("under_lamp", "under_relay"):
        if {props.get("section") for props in of_type(name)} != sections:
            problems.append(f"every section needs an {name}, and no other may have one")
    return problems


def problems_in_tuning() -> list[str]:
    tuning = json.loads(TUNING.read_text(encoding="utf-8"))
    tables = (("lamps", "seconds"), ("air", "filter_seconds"),
              ("collapse", "speed_mps"), ("collapse", "head_start_seconds"))
    return [f"{TUNING.name}: {group}.{name} needs a value for each of {sorted(MODES)}"
            for group, name in tables if set(tuning[group][name]) != MODES]


def main() -> int:
    name = MAP.relative_to(ROOT)
    blueprint, scene = build(MAP, Known(ROOT))
    lines = [f"{name}:{p.line}: {p.text}" for p in blueprint.problems if p.is_error]
    if scene:
        target = MAP.with_suffix(".tscn")
        if not target.exists() or target.read_text(encoding="utf-8") != scene:
            lines.append(f"{name}: out of date, run python3 tools/mapc/mapc.py {name}")
        lines += [f"{name}: {text}" for text in problems_inside(blueprint)]
    lines += problems_in_tuning()
    print("\n".join(lines) or "Under: the gallery is complete")
    return 1 if lines else 0


if __name__ == "__main__":
    sys.exit(main())
