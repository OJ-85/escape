#!/usr/bin/env python3
"""Compares benchmark results with the recorded ones in expected.json.

compare.py <result.json>...            fails when something got clearly worse
compare.py --update <result.json>...   records the results as the new expectation
"""

import json
import sys
from pathlib import Path

EXPECTED = Path(__file__).with_name("expected.json")
# How much worse a value may get: the share of it, and a fixed amount for small values.
TIMES = {"middle_ms": (0.5, 1.0), "slowest_1_ms": (0.5, 3.0)}
SIZES = {"memory_mb": (0.2, 10.0), "nodes": (0.3, 100.0), "draw_calls": (0.25, 30.0)}
# More frames over 20 ms than this are jerks and not a busy machine.
LONG_FRAMES = 8


def merged(paths: list[str]) -> dict:
    result: dict = {"speed_ms": {}, "parts": {}}
    for path in paths:
        data = json.loads(Path(path).read_text(encoding="utf-8"))
        for name, values in data["parts"].items():
            result["speed_ms"][name] = data["speed_ms"]
            result["parts"][name] = values
    return result


def problems_of(expected: dict, found: dict) -> list[str]:
    problems = [f"{name} was not measured" for name in expected["parts"] if name not in found["parts"]]
    for name, values in found["parts"].items():
        before = expected["parts"].get(name)
        if before is None:
            problems.append(f"{name} has no expectation yet, run compare.py --update")
            continue
        # A slower machine may take longer. A faster one gets no stricter limit.
        slower = max(1.0, found["speed_ms"][name] / expected["speed_ms"][name])
        for key, (share, fixed) in {**TIMES, **SIZES}.items():
            if key not in before:
                continue
            limit = before[key] * (1 + share) + fixed
            if key in TIMES:
                limit *= slower
            if values[key] > limit:
                problems.append(f"{name}: {key} is {values[key]}, was {before[key]}, limit {limit:.1f}")
        if "long_frames" in before and slower < 1.5:
            limit = before["long_frames"] * 2 + LONG_FRAMES
            if values["long_frames"] > limit:
                problems.append(f"{name}: {values['long_frames']:.0f} frames over 20 ms, limit {limit:.0f}")
    return problems


def recorded(found: dict) -> dict:
    """Only what the measurement can know: without graphics nothing is drawn, and a run that
    draws in software says nothing about time."""
    parts = {}
    for name, values in found["parts"].items():
        keys = ["draw_calls"] if values["draw_calls"] else [*TIMES, "long_frames", "memory_mb", "nodes"]
        parts[name] = {key: values[key] for key in keys}
    return {"speed_ms": found["speed_ms"], "parts": parts}


def main() -> int:
    update = "--update" in sys.argv
    found = merged([argument for argument in sys.argv[1:] if argument != "--update"])
    if update:
        EXPECTED.write_text(json.dumps(recorded(found), indent=2) + "\n", encoding="utf-8")
        print(f"Benchmark: {len(found['parts'])} parts recorded")
        return 0
    problems = problems_of(json.loads(EXPECTED.read_text(encoding="utf-8")), found)
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Benchmark: {len(found['parts'])} parts, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
