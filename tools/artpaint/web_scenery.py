"""Use the first smaller mip of painted scenery in a freshly exported Godot web pack."""

import argparse
import hashlib
import re
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from web.split import read, write

PAINT = "assets/generated/painted/"
# CompressedTexture2D v1. The outer dimensions are the size used by the game.
# The inner dimensions describe the encoded pixels. Godot supports a size override.
HEADER = struct.Struct("<4sIII20xIHHII")
WEBP = 2


def half(data: bytes) -> bytes:
    if len(data) < HEADER.size:
        raise ValueError("truncated texture header")
    magic, version, width, height, codec, w, h, levels, _ = HEADER.unpack_from(data)
    if (magic, version, codec) != (b"GST2", 1, WEBP):
        raise ValueError("expected Godot 4.8 CompressedTexture2D with WebP mipmaps")
    if (width, height) != (w, h) or not min(w, h):
        raise ValueError("unexpected size override, possibly already reduced")
    if not levels or levels != max(w, h).bit_length() - 1:
        raise ValueError("incomplete mip chain")

    # Each level is a length-prefixed WebP. Preserve the compressed bytes verbatim.
    at = HEADER.size
    for level in range(levels + 1):
        if at + 16 > len(data):
            raise ValueError("truncated texture level")
        length, magic, size, kind = struct.unpack_from("<I4sI4s", data, at)
        if magic != b"RIFF" or kind != b"WEBP" or size + 8 != length:
            raise ValueError("invalid WebP level")
        at += 4 + length
        if level == 0:
            start = at
    if at != len(data):
        raise ValueError("texture payload length mismatch")
    header = bytearray(data[:HEADER.size])
    struct.pack_into("<HHI", header, 40, max(1, w // 2), max(1, h // 2), levels - 1)
    return bytes(header) + data[start:]


def scenery(files: dict[str, bytes]) -> set[str]:
    """Follow only painted CanvasTexture references. Portraits also live under sprite/."""
    targets = set()
    for name, data in files.items():
        if not name.startswith(PAINT) or not name.endswith(".tres"):
            continue
        if not data.startswith(b'[gd_resource type="CanvasTexture"'):
            continue
        paths = re.findall(rb'path="res://([^"]+\.png)"', data)
        if len(set(paths)) != 3:
            raise ValueError(f"{name} needs colour, normal and shine")
        for path in paths:
            source = path.decode()
            if not source.startswith(PAINT):
                raise ValueError(f"{name} refers outside the painted folder")
            match = re.search(rb'^path="res://(\.godot/imported/[^"]+\.ctex)"',
                              files.get(source + ".import", b""), re.MULTILINE)
            if not match or match[1].decode() not in files:
                raise ValueError(f"missing imported texture for {source}")
            targets.add(match[1].decode())
    if not targets:
        raise ValueError("no painted scenery in web export")
    return targets


def reduce_pack(path: Path) -> None:
    raw = path.read_bytes()
    entries = read(raw)
    targets = scenery({name: data for name, data, _, _ in entries})
    out = []
    for name, data, digest, flags in entries:
        if name in targets:
            try:
                data = half(data)
            except ValueError as error:
                raise ValueError(f"{name}: {error}") from error
            digest = hashlib.md5(data, usedforsecurity=False).digest()
        out.append((name, data, digest, flags))
    packed = write(raw, out)
    temp = path.with_suffix(".scenery.tmp")
    temp.write_bytes(packed)
    temp.replace(path)
    print(f"Web scenery: {len(targets)} textures, {len(raw) - len(packed)} bytes saved before gzip")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pack", type=Path)
    reduce_pack(parser.parse_args().pack)
