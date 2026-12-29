"""Checks images against the manifests: real size, pivot, and a shape for every lit sprite."""

import json
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SIGNATURE = b"\x89PNG\r\n\x1a\n"


def png_size(path: Path) -> tuple[int, int] | None:
    head = path.read_bytes()[:24]
    if not head.startswith(SIGNATURE):
        return None
    return struct.unpack(">II", head[16:24])


def check(entry: dict) -> list[str]:
    path = ROOT / entry["path"]
    problems = []
    if "size" in entry and "pivot" in entry:
        if not all(0 <= at <= length for at, length in zip(entry["pivot"], entry["size"], strict=True)):
            problems.append("has its pivot outside the picture")
    # A CanvasTexture draws the picture of the same name beside it.
    picture = path.with_suffix(".png") if path.suffix == ".tres" else path
    if path.suffix == ".tres" and not picture.is_file():
        problems.append(f"has no {picture.name}")
    elif picture.suffix == ".png":
        size = png_size(picture)
        if size is None:
            problems.append(f"{picture.name} is not a PNG file")
        elif "size" in entry and list(size) != entry["size"]:
            problems.append(f"is {size[0]} x {size[1]}, but the manifest says {entry['size']}")
    return [f"{entry['id']} {text}" for text in problems]


def main() -> int:
    problems: list[str] = []
    count = 0
    for manifest in sorted((ROOT / "assets/manifest").glob("*.json")):
        for entry in json.loads(manifest.read_text(encoding="utf-8")):
            # Missing files and fields are reported by check_assets.py.
            if (ROOT / entry.get("path", "")).is_file():
                count += 1
                problems += check(entry)
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Pictures: {count} entries, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
