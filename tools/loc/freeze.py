#!/usr/bin/env python3
"""The texts are frozen, because every change costs a translation in every language.

  python3 tools/loc/freeze.py                 shows what differs from the frozen texts
  python3 tools/loc/freeze.py --accept ui     takes over the texts of content/text/ui.csv
  python3 tools/loc/freeze.py --accept        takes over all texts
"""

import argparse
import sys

from loc_texts import FROZEN, english, mark


def frozen(file: str) -> dict[str, str]:
    path = FROZEN / f"{file}.txt"
    if not path.exists():
        return {}
    return dict(line.split(" ") for line in path.read_text(encoding="utf-8").splitlines())


def changes() -> list[tuple[str, str, str, int]]:
    """File, key, what happened, and how many words have to be translated for it."""
    result = []
    source = english()
    for file, texts in source.items():
        old = frozen(file)
        for key, text in texts.items():
            if old.get(key) != mark(text):
                what = "changed" if key in old else "new"
                result.append((file, key, what, len(text.split())))
        result += [(file, key, "gone", 0) for key in old if key not in texts]
    for path in sorted(FROZEN.glob("*.txt")):
        if path.stem not in source:
            result += [(path.stem, key, "gone", 0) for key in frozen(path.stem)]
    return result


def accept(files: list[str]) -> None:
    source = english()
    FROZEN.mkdir(exist_ok=True)
    for file in files or sorted(set(source) | {path.stem for path in FROZEN.glob("*.txt")}):
        path = FROZEN / f"{file}.txt"
        if file in source:
            lines = [f"{key} {mark(text)}\n" for key, text in source[file].items()]
            path.write_text("".join(lines), encoding="utf-8")
        else:
            path.unlink(missing_ok=True)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--accept", nargs="*", metavar="FILE")
    options = parser.parse_args()
    found = changes()
    for file, key, what, words in found:
        print(f"{file}.csv: {key} is {what}, {words} words")
    print(f"{len(found)} differences, {sum(each[3] for each in found)} words to translate")
    if options.accept is not None:
        accept(options.accept)
        print("Taken over.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
