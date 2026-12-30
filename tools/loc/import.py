#!/usr/bin/env python3
"""Takes a translated table back into content/text/<locale>/.

  python3 tools/loc/import.py de build/loc/escape_de.csv --name=Deutsch

The columns `key`, `english` and `translation` are needed, others may be missing. Nothing is
written while a text has a fault. Texts without a translation stay English.
"""

import argparse
import json
import sys
from pathlib import Path

from loc_texts import SOURCE, TEXT, english, faults, mark, translation, write_rows


def read(path: Path) -> list[dict[str, str]]:
    import csv

    # Spreadsheets add a mark at the start, and some of them write semicolons.
    text = path.read_text(encoding="utf-8-sig")
    first = text.split("\n", 1)[0]
    delimiter = max(",;\t", key=first.count)
    rows = list(csv.DictReader(text.splitlines(keepends=True), delimiter=delimiter))
    missing = {"key", "english", "translation"} - set(rows[0] if rows else {})
    if missing:
        sys.exit(f"{path} has no column {', '.join(sorted(missing))}")
    return rows


def merge(locale: str, rows: list[dict[str, str]]) -> tuple[dict, list[str], list[str]]:
    """The files of the translation, what is wrong, and what is worth a look."""
    source = english()
    file_of = {key: file for file, texts in source.items() for key in texts}
    result = {file: dict(done) for file, done in translation(locale).items()}
    wrong, notes = [], []
    for row in rows:
        key, text = row["key"], (row["translation"] or "").replace("\r\n", "\n")
        if not text.strip():
            continue
        if key not in file_of:
            notes.append(f"{key} is no longer in the game and was left out")
            continue
        now = source[file_of[key]][key]
        wrong += [f"{key} {fault}: {text}" for fault in faults(now, text)]
        if row["english"] != now:
            notes.append(f"{key} was translated from an older English text")
        result.setdefault(file_of[key], {})[key] = {
            "keys": key, locale: text, SOURCE: mark(row["english"]),
        }
    return result, wrong, notes


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("locale")
    parser.add_argument("table", type=Path)
    parser.add_argument("--name", help="what the language calls itself, needed the first time")
    options = parser.parse_args()
    folder = TEXT / options.locale
    about = folder / "language.json"
    if not about.exists() and not options.name:
        sys.exit("A new language needs --name, such as --name=Deutsch")
    files, wrong, notes = merge(options.locale, read(options.table))
    for note in notes:
        print(f"Note: {note}")
    for fault in wrong:
        print(f"ERROR: {fault}")
    if wrong:
        print(f"{len(wrong)} faults, so nothing was written.")
        return 1
    source = english()
    for file, rows in files.items():
        ordered = [rows[key] for key in source.get(file, {}) if key in rows]
        if ordered:
            write_rows(folder / f"{file}.csv", ["keys", options.locale, SOURCE], ordered)
    facts = json.loads(about.read_text(encoding="utf-8")) if about.exists() else {}
    if options.name:
        facts["name"] = options.name
    about.write_text(json.dumps(facts, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    done = sum(len(rows) for rows in files.values())
    print(f"{done} of {sum(map(len, source.values()))} texts are translated.")
    print("Next: python3 tools/loc/fonts.py, make import, then LOC_LANGUAGE="
          f"{options.locale} make scenario FEATURE=loc")
    return 0


if __name__ == "__main__":
    sys.exit(main())
