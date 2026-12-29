"""The contact sheets in docs/style/sheets: every asset at a quarter of its size, in ID order."""

import struct
import zlib

import numpy as np

from .png import encode
from .registry import Asset

WIDTH = 1024
GAP = 12
BACKGROUND = 58


def _decode(data: bytes, channels: int) -> np.ndarray:
    """Reads back what png.encode wrote. It is not a general PNG reader."""
    width, height = struct.unpack(">II", data[16:24])
    length = struct.unpack(">I", data[33:37])[0]
    rows = np.frombuffer(zlib.decompress(data[41 : 41 + length]), np.uint8)
    rows = rows.reshape(height, width * channels + 1)[:, 1:]
    return np.cumsum(rows, axis=0, dtype=np.uint8).reshape(height, width, channels)


def _thumbnail(asset: Asset, files: dict[str, bytes]) -> np.ndarray:
    path = next(p for p in files if p.endswith(".png") and p[:-4].endswith(asset.name.split(".")[-1]))
    channels = 3 if asset.kind == "tile" else 4
    image = _decode(files[path], channels).astype(np.int64)
    alpha = image[..., 3:] if channels == 4 else np.full(image.shape[:2] + (1,), 255)
    flat = (image[..., :3] * alpha + BACKGROUND * (255 - alpha)) // 255
    height, width = (size - size % 4 for size in flat.shape[:2])
    blocks = flat[:height, :width].reshape(height // 4, 4, width // 4, 4, 3)
    return blocks.sum(axis=(1, 3)) // 16


def draw(assets: list[Asset], made: dict[str, dict[str, bytes]]) -> bytes:
    placed, x, y, row = [], GAP, GAP, 0
    for asset in assets:
        image = _thumbnail(asset, made[asset.id])
        height, width = image.shape[:2]
        if x + width + GAP > WIDTH:
            x, y, row = GAP, y + row + GAP, 0
        placed.append((x, y, image))
        x, row = x + width + GAP, max(row, height)
    page = np.full((y + row + GAP, WIDTH, 3), BACKGROUND, np.uint8)
    for left, top, image in placed:
        page[top : top + image.shape[0], left : left + image.shape[1]] = image
    return encode(page)
