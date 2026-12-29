"""Writes PNG files the same way every time: fixed filter, fixed level, no metadata."""

import struct
import zlib
from pathlib import Path

import numpy as np

COLOUR_TYPES = {1: 0, 3: 2, 4: 6}


def to_bytes(image) -> np.ndarray:
    # Rounding first removes the last few bits, so 0.4999999 and 0.5 end up the same.
    return np.floor(np.round(np.clip(image, 0.0, 1.0) * 255.0, 6) + 0.5).astype(np.uint8)


def encode(pixels: np.ndarray) -> bytes:
    height, width, channels = pixels.shape
    # The "up" filter stores the difference to the row above, which suits soft textures.
    above = np.vstack([np.zeros((1, width, channels), np.uint8), pixels[:-1]])
    rows = (pixels - above).reshape(height, width * channels)
    data = np.hstack([np.full((height, 1), 2, np.uint8), rows]).tobytes()
    header = struct.pack(">IIBBBBB", width, height, 8, COLOUR_TYPES[channels], 0, 0, 0)
    chunks = [(b"IHDR", header), (b"IDAT", zlib.compress(data, 9)), (b"IEND", b"")]
    result = b"\x89PNG\r\n\x1a\n"
    for kind, body in chunks:
        result += struct.pack(">I", len(body)) + kind + body
        result += struct.pack(">I", zlib.crc32(kind + body))
    return result


def size_of(path: Path) -> tuple[int, int]:
    with path.open("rb") as file:
        return struct.unpack(">II", file.read(24)[16:24])
