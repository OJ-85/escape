"""Checks that music and backgrounds are wide and bright enough, that a small speaker keeps the
weight of a chase, and that no two infected have the same voice.

The numbers come from tools/sfxgen/character.json, which tools/sfxgen/run.sh writes.
"""

import json
import sys
from itertools import combinations
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TABLE = ROOT / "tools/sfxgen/character.json"
# In decibels. Two channels that are alike have a width of -90.
NARROWEST = -20.0
DULLEST = -26.0
SMALL_SPEAKER_LOSS = 4.5
MOST_ALIKE = 0.9


def alike(one: list[float], other: list[float]) -> float:
    """The correlation of two spectra in decibels: 1 is the same voice."""
    middle_one, middle_other = sum(one) / len(one), sum(other) / len(other)
    pairs = [(a - middle_one, b - middle_other) for a, b in zip(one, other)]
    scale = (sum(a * a for a, _ in pairs) * sum(b * b for _, b in pairs)) ** 0.5
    return sum(a * b for a, b in pairs) / scale


def main() -> int:
    table = json.loads(TABLE.read_text(encoding="utf-8"))
    problems = []
    for name, loop in table["loops"].items():
        if loop["width"] < NARROWEST:
            problems.append(f"{name} is nearly mono: its sides differ by {loop['width']} dB")
        if name.startswith("music.") and loop["air"] < DULLEST:
            problems.append(f"{name} is dull: {loop['air']} dB between 2 and 8 kHz")
        if name.endswith((".chase", ".siege")) and loop["small_speaker_loss"] > SMALL_SPEAKER_LOSS:
            problems.append(f"{name} loses {loop['small_speaker_loss']} LU on a small speaker")
    for one, other in combinations(sorted(table["voices"]), 2):
        likeness = alike(table["voices"][one], table["voices"][other])
        if likeness > MOST_ALIKE:
            problems.append(f"{one} and {other} sound alike: {likeness:.2f}")
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Character: {len(table['loops'])} loops, {len(table['voices'])} voices, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
