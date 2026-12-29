"""Fails when third-party material has no row in the licence ledger.

Everything under assets/licensed, assets/commissioned and each folder in addons needs a
row in assets/ledger/<feature>.csv. A row for a folder covers everything inside it.
"""

import csv
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
COLUMNS = ["path", "name", "author", "source", "licence"]
# Import side files that the engine writes beside an asset.
IGNORED_SUFFIXES = {".import", ".uid"}


def read_ledger(problems: list[str]) -> set[str]:
    covered: set[str] = set()
    for ledger in sorted((ROOT / "assets/ledger").glob("*.csv")):
        with ledger.open(newline="", encoding="utf-8") as handle:
            reader = csv.DictReader(handle)
            if reader.fieldnames != COLUMNS:
                problems.append(f"{ledger.name}: the header must be {','.join(COLUMNS)}")
                continue
            for number, row in enumerate(reader, start=2):
                if not all((row[column] or "").strip() for column in COLUMNS):
                    problems.append(f"{ledger.name}:{number}: every column needs a value")
                elif not (ROOT / row["path"]).exists():
                    problems.append(f"{ledger.name}:{number}: {row['path']} does not exist")
                else:
                    covered.add(row["path"].rstrip("/"))
    return covered


def third_party_files() -> list[Path]:
    files = [path for path in (ROOT / "addons").glob("*") if path.is_dir()]
    for folder in ("licensed", "commissioned"):
        for path in (ROOT / "assets" / folder).rglob("*"):
            if path.is_file() and path.suffix not in IGNORED_SUFFIXES:
                files.append(path)
    return files


def main() -> int:
    problems: list[str] = []
    covered = read_ledger(problems)
    for path in third_party_files():
        relative = path.relative_to(ROOT)
        if not any(str(p) in covered for p in (relative, *relative.parents)):
            problems.append(f"{relative} has no row in assets/ledger")
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Licence ledger: {len(covered)} entries, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
