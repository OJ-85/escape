"""The map compiler. Turns content/locations/<region>/<name>.map into a scene beside it.

    python3 tools/mapc/mapc.py                 compile every map
    python3 tools/mapc/mapc.py path/to/a.map   compile these maps
    python3 tools/mapc/mapc.py --check         validate, and fail if a scene is out of date

Only the standard library is used, so it runs anywhere.
"""

import argparse
import sys
from pathlib import Path

from blueprint import Blueprint, parse
from emit import emit
from validate import Known, validate

ROOT = Path(__file__).resolve().parents[2]
LOCATIONS = ROOT / "content/locations"


def build(path: Path, known: Known) -> tuple[Blueprint, str]:
    """The checked blueprint and its scene. The scene is empty when there are errors."""
    blueprint = parse(path.read_text(encoding="utf-8"), path)
    if not blueprint.failed:
        validate(blueprint, known)
    return blueprint, "" if blueprint.failed else emit(blueprint)


def main(arguments: list[str]) -> int:
    parser = argparse.ArgumentParser(description="Compile map blueprints to scenes.")
    parser.add_argument("maps", nargs="*", type=Path, help="default: every map")
    parser.add_argument("--check", action="store_true", help="write nothing")
    options = parser.parse_args(arguments)

    known = Known(ROOT)
    owners: dict[str, Path] = {}
    failed = 0
    maps = options.maps or sorted(LOCATIONS.rglob("*.map"))
    for path in maps:
        blueprint, scene = build(path.resolve(), known)
        target = path.with_suffix(".tscn")
        if blueprint.id in owners:
            blueprint.error(1, f"{blueprint.id} is also the ID of {owners[blueprint.id]}")
        owners[blueprint.id] = path
        if options.check and scene:
            if not target.exists() or target.read_text(encoding="utf-8") != scene:
                blueprint.error(1, "the compiled scene is out of date, run tools/mapc/mapc.py")
        for problem in blueprint.problems:
            label = "ERROR" if problem.is_error else "note"
            print(f"{path}:{problem.line}: {label}: {problem.text}")
        if blueprint.failed:
            failed += 1
        elif not options.check:
            target.write_text(scene, encoding="utf-8", newline="\n")
    if options.check and not options.maps:
        for scene_path in sorted(LOCATIONS.rglob("*.tscn")):
            if not scene_path.with_suffix(".map").exists():
                print(f"{scene_path}:1: ERROR: there is no blueprint for this scene")
                failed += 1
    print(f"Maps: {len(maps)} checked, {failed} failed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
