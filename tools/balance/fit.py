#!/usr/bin/env python3
"""What the measured nights say about how much a home holds: for content/balance/run.json.

    tools/balance/fit.py nights.csv [more.csv ...]

For each night it looks for the pressure (points of the night times the damage of the difficulty)
at which half of the homes fall. The spread is the same for all, and a weak guess in favour of the
strength of its neighbours keeps a few lucky nights from deciding everything.
"""

import csv
import json
import math
import sys

MEASURED_AT = json.load(open("content/balance/run.json", encoding="utf-8"))["measured_at"]


def below(x):
    return min(max(0.5 * (1.0 + math.erf(x / math.sqrt(2.0))), 1e-6), 1 - 1e-6)


def main(paths):
    nights = {}
    for path in paths:
        with open(path, encoding="utf-8") as file:
            for row in csv.DictReader(file):
                pressure = float(row["budget"]) * float(row["damage_taken"]) / MEASURED_AT
                nights.setdefault(row["night"], []).append(
                    (pressure, row["survived"] == "1", float(row["damage"]))
                )
    ratios = [1.0 + 0.05 * step for step in range(0, 81)]
    best = None
    for spread in (0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0):
        total, holds = 0.0, {}
        for night, rows in nights.items():
            usual = sorted(p for p, _, _ in rows)[len(rows) // 2]
            scores = []
            for ratio in ratios:
                # The guess: a home holds about twice the usual night, give or take a factor 1.6.
                score = -((math.log(ratio / 2.0) / 0.5) ** 2) / 2
                for pressure, held, _ in rows:
                    lost = below(math.log(pressure / (usual * ratio)) / spread)
                    score += math.log(1 - lost if held else lost)
                scores.append((score, ratio))
            score, ratio = max(scores)
            total += score
            holds[night] = usual * ratio
        if best is None or total > best[0]:
            best = (total, spread, holds)
    _, spread, holds = best
    print(f"night_spread {spread}")
    for night, rows in nights.items():
        # Damage of the nights that were survived, for each point of pressure.
        kept = [(p, d) for p, held, d in rows if held]
        harm = sum(d for _, d in kept) / sum(p for p, _ in kept)
        lost = sum(not held for _, held, _ in rows)
        print(
            f"{night:<16} holds {holds[night]:5.0f}   damage at that pressure "
            f"{harm * holds[night]:4.0f}   lost {lost} of {len(rows)}"
        )


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
