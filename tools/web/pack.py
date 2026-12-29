#!/usr/bin/env python3
"""Makes a web export ready for hosts that limit the size of a file.

Replaces index.wasm and index.pck with gzipped parts and tells index.html about them.
The music becomes a file of its own, which the page fetches once the game runs.
Usage: tools/web/pack.py build/web
"""

import gzip
import json
import sys
from pathlib import Path

from split import split

MUSIC = "music.pck"
PART_BYTES = 15_000_000
BIG = ("index.wasm", "index.pck", MUSIC)
SLOT = "const FILES = {};"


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


def main() -> int:
    folder = Path(sys.argv[1])
    page = folder / "index.html"
    html = page.read_text(encoding="utf-8")
    if html.count(SLOT) != 1:
        print(f"{page} does not have the line {SLOT}", file=sys.stderr)
        return 1
    split(folder / "index.pck", folder / MUSIC)
    files = pack(folder)
    page.write_text(html.replace(SLOT, f"const FILES = {json.dumps(files)};"), encoding="utf-8")
    for name, file in files.items():
        print(f"{name}: {file['size']} bytes, {file['packed']} packed, {len(file['parts'])} parts")
    return 0


if __name__ == "__main__":
    sys.exit(main())
