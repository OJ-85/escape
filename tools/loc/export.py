#!/usr/bin/env python3
"""Writes a table for a translator: every text with where it is shown, who says it, and what is
already translated.

  python3 tools/loc/export.py de                 build/loc/escape_de.csv, all texts
  python3 tools/loc/export.py de --open          only what is new or changed since
  python3 tools/loc/export.py de --only=ui,flow  only these files of content/text

Next to it come glossary.csv and guide.md, which every translator needs too.
"""

import argparse
import csv
import shutil
import sys
from pathlib import Path

from loc_context import contexts, of_key, people
from loc_texts import ROOT, SOURCE, english, mark, translation, write_rows

HEADER = ["key", "file", "what", "speaker", "state", "english", "translation"]
OUT = ROOT / "build/loc"
SKIPPED_FILES = {"example_feature"}


def table(locale: str, only: set[str]) -> list[dict[str, str]]:
    known = contexts()
    done = translation(locale)
    rows = []
    for file, texts in english().items():
        if file in SKIPPED_FILES or (only and file not in only):
            continue
        for key, text in texts.items():
            old = done.get(file, {}).get(key)
            state = "new"
            if old is not None:
                state = "done" if old[SOURCE] == mark(text) else "changed"
            what, speaker = known.get(key) or of_key(key)
            rows.append(
                {
                    "key": key, "file": file, "what": what, "speaker": speaker, "state": state,
                    "english": text, "translation": old[locale] if old else "",
                }
            )
    return rows


def write_glossary(path: Path) -> None:
    with (ROOT / "tools/loc/glossary.csv").open(newline="", encoding="utf-8") as handle:
        rows = list(csv.DictReader(handle))
    rows += [{"term": name, "note": who, "keep": "yes"} for name, who in people().items()]
    write_rows(path, ["term", "keep", "note"], rows)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("locale", help="such as de, pt_BR or zh_CN")
    parser.add_argument("--open", action="store_true", help="only new and changed texts")
    parser.add_argument("--only", default="", help="files of content/text, with commas")
    options = parser.parse_args()
    rows = table(options.locale, set(filter(None, options.only.split(","))))
    words = {state: 0 for state in ("new", "changed", "done")}
    # A text that comes twice is paid for once.
    for text, state in {row["english"]: row["state"] for row in rows}.items():
        words[state] += len(text.split())
    if options.open:
        rows = [row for row in rows if row["state"] != "done"]
    # The engine would take the tables for translations of its own.
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / ".gdignore").touch()
    path = OUT / f"escape_{options.locale}.csv"
    write_rows(path, HEADER, rows)
    write_glossary(OUT / "glossary.csv")
    shutil.copy(ROOT / "tools/loc/guide.md", OUT / "guide.md")
    count = ", ".join(f"{number} words {state}" for state, number in words.items())
    print(f"{path.relative_to(ROOT)}: {len(rows)} texts. {count}, without repeats.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
