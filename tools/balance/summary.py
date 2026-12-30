#!/usr/bin/env python3
"""Tables from the files that the balance tools write.

    tools/balance/summary.py nights build/balance/nights.csv
"""

import collections
import csv
import sys


def nights(path):
    groups = collections.OrderedDict()
    with open(path, encoding="utf-8") as file:
        for row in csv.DictReader(file):
            groups.setdefault((row["night"], row["mode"]), []).append(row)
    print(f"{'night':<16}{'mode':<10}{'budget':>7}{'units':>6}{'held':>7}{'least':>7}{'damage':>8}{'left':>6}")
    for (night, mode), rows in sorted(groups.items()):
        mean = lambda key: sum(float(row[key]) for row in rows) / len(rows)
        held = sum(int(row["survived"]) for row in rows)
        print(
            f"{night:<16}{mode:<10}{mean('budget'):>7.0f}{mean('units'):>6.0f}"
            f"{held:>4}/{len(rows):<2}{mean('least_health'):>7.2f}{mean('damage'):>8.0f}"
            f"{mean('medicine_left'):>6.1f}"
        )


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] != "nights":
        sys.exit(__doc__)
    nights(sys.argv[2])
