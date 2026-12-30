#!/usr/bin/env python3
"""Checks that the demo can still be cut out of the content: the first act is whole, and no
other region, nor a place of one, comes along. See docs/store/README.md."""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/release/demo"))
sys.dont_write_bytecode = True

import content_cut as cut  # noqa: E402

FIRST_REGION = "region.millrace"


def main() -> int:
    definitions = cut.Definitions(ROOT / "content")
    kept, _pulled = definitions.choose()
    problems = []
    regions = {id for id in kept if id.startswith("region.") and "sandbox" not in id}
    if regions != {FIRST_REGION}:
        problems.append(f"the demo would have the regions {sorted(regions)}, not only {FIRST_REGION}")
    for id, origin in definitions.origin.items():
        if cut.parts_of(origin) & cut.NEEDED and id not in kept:
            problems.append(f"the demo would lose {id} from {origin}")
    for id in kept:
        if cut.names_later_place(definitions.defs[id]):
            problems.append(f"{id} is in the demo, but points to a place of a later region")
    for region in definitions.origin:
        if region.startswith("region.") and region not in regions and "sandbox" not in region:
            name = region.split(".")[1]
            if name not in cut.LATER:
                problems.append(f"add {name} to LATER in content_cut.py, or its places ship in the demo")
    for problem in problems:
        print(f"demo: {problem}")
    print(f"demo: {len(kept)} of {len(definitions.defs)} definitions")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
