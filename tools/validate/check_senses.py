"""Keeps the game as light and as dark as the style that was approved.

It measures the golden pictures of a street in play. Each has a range for the average
brightness, from 0 to 255, and a limit for the share of pixels that are nearly black.
"""

import struct
import sys
import zlib
from pathlib import Path

FOLDER = Path(__file__).resolve().parents[2] / "tests/golden/senses"
NEARLY_BLACK = 16
# Name: least and most average brightness, most nearly black pixels. The approved pictures have
# 97 by day, with light rooms in view, and 23 with 59% nearly black at night.
LIMITS = {
    "street_morning": (62, 115, 0.03),
    "street_noon": (68, 120, 0.03),
    "street_dusk": (28, 60, 0.30),
    "street_night": (12, 30, 0.75),
    "street_night_torch": (13, 34, 0.75),
}


def rows(path: Path):
    """The rows of an 8-bit RGB picture as bytes. The engine writes no other kind here."""
    data = path.read_bytes()
    width, height, depth, colour, _, _, interlace = struct.unpack(">IIBBBBB", data[16:29])
    if (depth, colour, interlace) != (8, 2, 0):
        raise ValueError("not a plain 8-bit RGB picture")
    packed, at = b"", 8
    while at < len(data):
        size, kind = struct.unpack(">I4s", data[at : at + 8])
        if kind == b"IDAT":
            packed += data[at + 8 : at + 8 + size]
        at += size + 12
    raw, stride, before = zlib.decompress(packed), width * 3, bytearray(width * 3)
    for y in range(height):
        start = y * (stride + 1)
        before = _unfilter(raw[start], bytearray(raw[start + 1 : start + 1 + stride]), before)
        yield before


def _unfilter(kind: int, line: bytearray, up: bytearray) -> bytearray:
    for i in range(len(line)):
        left = line[i - 3] if i >= 3 else 0
        corner = up[i - 3] if i >= 3 else 0
        if kind == 1:
            line[i] = (line[i] + left) & 255
        elif kind == 2:
            line[i] = (line[i] + up[i]) & 255
        elif kind == 3:
            line[i] = (line[i] + (left + up[i]) // 2) & 255
        elif kind == 4:
            guess = left + up[i] - corner
            near = min((abs(guess - v), n, v) for n, v in enumerate((left, up[i], corner)))
            line[i] = (line[i] + near[2]) & 255
    return line


def measure(path: Path) -> tuple[float, float]:
    total = black = count = 0
    for number, row in enumerate(rows(path)):
        if number % 4:
            continue
        for i in range(0, len(row), 12):
            luma = 0.299 * row[i] + 0.587 * row[i + 1] + 0.114 * row[i + 2]
            total += luma
            black += luma < NEARLY_BLACK
            count += 1
    return total / count, black / count


def main() -> int:
    failed = False
    for name, (least, most, most_black) in LIMITS.items():
        luma, black = measure(FOLDER / f"{name}.png")
        good = least <= luma <= most and black <= most_black
        failed |= not good
        wanted = f"wanted {least} to {most} and at most {most_black:.0%}"
        print(f"{'ok  ' if good else 'FAIL'} {name}: {luma:.1f}, nearly black {black:.0%}, {wanted}")
    return failed


if __name__ == "__main__":
    sys.exit(main())
