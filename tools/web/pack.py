#!/usr/bin/env python3
"""Makes a web export ready for hosts that limit the size of a file.

Replaces index.wasm and index.pck with gzipped parts and tells index.html about them.
The music becomes a file of its own, which the page fetches once the game runs.
Usage: tools/web/pack.py build/web
"""

import csv
import gzip
import json
import sys
from pathlib import Path

from split import split

MUSIC = "music.pck"
PART_BYTES = 15_000_000
BIG = ("index.wasm", "index.pck", MUSIC)
SLOT = "const FILES = {};"
TEXT_SLOT = "const TEXTS = {};"
TEXT = Path(__file__).resolve().parents[2] / "content/text"


def pack(folder: Path) -> dict[str, dict[str, object]]:
    files: dict[str, dict[str, object]] = {}
    for name in BIG:
        path = folder / name
        raw = path.read_bytes()
        # A fixed time stamp, so the same build gives the same files.
        packed = gzip.compress(raw, compresslevel=9, mtime=0)
        parts = []
        for number, start in enumerate(range(0, len(packed), PART_BYTES)):
            part = f"{path.stem}.{path.suffix[1:]}.{number}.bin"
            (folder / part).write_bytes(packed[start : start + PART_BYTES])
            parts.append(part)
        files[name] = {"size": len(raw), "packed": len(packed), "parts": parts}
        path.unlink()
    return files


def texts() -> dict[str, dict[str, str]]:
    """What the page itself says, for each language. The keys come without their `web.`."""
    result = {}
    folders = {"en": TEXT} | {file.parent.name: file.parent for file in TEXT.glob("*/language.json")}
    for locale, folder in folders.items():
        path = folder / "web.csv"
        if path.exists():
            with path.open(newline="", encoding="utf-8") as handle:
                rows = [row for row in csv.reader(handle) if row][1:]
            result[locale] = {row[0].removeprefix("web."): row[1] for row in rows if row[1]}
    return result


def main() -> int:
    folder = Path(sys.argv[1])
    page = folder / "index.html"
    html = page.read_text(encoding="utf-8")
    for slot in (SLOT, TEXT_SLOT):
        if html.count(slot) != 1:
            print(f"{page} does not have the line {slot}", file=sys.stderr)
            return 1
    # "<" could end the script that the texts are in.
    said = json.dumps(texts(), ensure_ascii=False).replace("<", "\\u003c")
    html = html.replace(TEXT_SLOT, f"const TEXTS = {said};")
    split(folder / "index.pck", folder / MUSIC)
    files = pack(folder)
    page.write_text(html.replace(SLOT, f"const FILES = {json.dumps(files)};"), encoding="utf-8")
    for name, file in files.items():
        print(f"{name}: {file['size']} bytes, {file['packed']} packed, {len(file['parts'])} parts")
    return 0


if __name__ == "__main__":
    sys.exit(main())
