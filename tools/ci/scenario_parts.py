#!/usr/bin/env python3
"""Deals the folders of tests/scenario/ over machines and runs, so that each run takes
about as long as the others and none comes near the time limit of a Godot run.

  scenario_parts.py machines   the parts for continuous integration, as JSON: ["1/2", "2/2"]
  scenario_parts.py deal 1/2   the folders of one machine, a line for each of its runs
  scenario_parts.py measure    notes the times of the last complete `make scenario`

When the checks get slow, raise MACHINES. Nothing else has to change.
"""

import json
import sys
import xml.etree.ElementTree as ElementTree
from collections import Counter
from pathlib import Path

MACHINES = 4
# Side by side on one machine, one for each of its processors.
RUNS = 4
# Seconds for a folder that nobody has measured yet. Rather too much than too little.
UNKNOWN = 60

ROOT = Path(__file__).resolve().parents[2]
SECONDS = Path(__file__).with_name("scenario_seconds.json")


def folders():
    tests = ROOT / "tests" / "scenario"
    return sorted({path.relative_to(tests).parts[0] for path in tests.glob("*/**/test_*.gd")})


def deal():
    """The folders of every run. The longest go first, each to the run with the least to do."""
    known = json.loads(SECONDS.read_text())
    time = {name: known.get(name, UNKNOWN) for name in folders()}
    runs = [[] for _ in range(MACHINES * RUNS)]
    load = [0] * len(runs)
    for name in sorted(time, key=lambda each: (-time[each], each)):
        least = load.index(min(load))
        runs[least].append(name)
        load[least] += time[name]
    return runs


def measure():
    total = Counter()
    for report in sorted((ROOT / "build").glob("scenario_part_*.xml")):
        for suite in ElementTree.parse(report).getroot():
            total[suite.get("name").split("/")[2]] += float(suite.get("time"))
    missing = [name for name in folders() if name not in total]
    if missing:
        sys.exit("Run `make scenario` first. No times for: " + ", ".join(missing))
    seconds = {name: max(1, round(total[name])) for name in folders()}
    SECONDS.write_text(json.dumps(seconds, indent="\t") + "\n")


def main():
    parts = [f"{number}/{MACHINES}" for number in range(1, MACHINES + 1)]
    match sys.argv[1:]:
        case ["machines"]:
            print(json.dumps(parts))
        case ["deal", part] if part in parts:
            for run in deal()[parts.index(part) :: MACHINES]:
                print(",".join(f"res://tests/scenario/{name}" for name in run))
        case ["measure"]:
            measure()
        case _:
            sys.exit(__doc__)


if __name__ == "__main__":
    main()
