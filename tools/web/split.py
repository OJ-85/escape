"""Moves the music out of an exported game pack into a pack of its own.

The browser starts the game without it and adds it when it has arrived, see
game/audio/audio_late_music.gd. The layout read here is version 3 and 4 of Godot's pack format.
"""

import struct
from pathlib import Path

MUSIC = "assets/generated/audio/music/"
# The menu plays this at once, so it stays. game/audio/audio_late_music.gd knows the same name.
STAYS = MUSIC + "title/"
HEAD = 112
RELATIVE = 2

Entry = tuple[str, bytes, bytes, int]


def read(raw: bytes) -> list[Entry]:
    magic, version = struct.unpack_from("<4sI", raw)
    flags, base, table = struct.unpack_from("<IQQ", raw, 20)
    if magic != b"GDPC" or version not in (3, 4) or flags != RELATIVE:
        raise ValueError(f"unknown pack format: {magic!r}, version {version}, flags {flags}")
    (count,) = struct.unpack_from("<I", raw, table)
    at = table + 4
    entries = []
    for _ in range(count):
        (length,) = struct.unpack_from("<I", raw, at)
        name = raw[at + 4 : at + 4 + length].rstrip(b"\0").decode()
        at += 4 + length
        start, size, digest, mode = struct.unpack_from("<QQ16sI", raw, at)
        at += 36
        entries.append((name, raw[base + start : base + start + size], digest, mode))
    return entries


def write(head: bytes, entries: list[Entry]) -> bytes:
    body = bytearray()
    table = bytearray(struct.pack("<I", len(entries)))
    for name, data, digest, mode in entries:
        path = name.encode()
        path += b"\0" * (-len(path) % 4)
        table += struct.pack("<I", len(path)) + path
        table += struct.pack("<QQ16sI", len(body), len(data), digest, mode)
        body += data + b"\0" * (-len(data) % 16)
    start = head[:24] + struct.pack("<QQ", HEAD, HEAD + len(body)) + head[40:HEAD]
    return bytes(start + body + table)


def split(pack: Path, music: Path) -> int:
    """Returns how many pieces of music moved."""
    raw = pack.read_bytes()
    entries = read(raw)
    late = set()
    for name, data, _, _ in entries:
        if name.startswith(MUSIC) and not name.startswith(STAYS) and name.endswith(".import"):
            target = data.decode().split('path="res://', 1)[1].split('"', 1)[0]
            late |= {name, target}
    if not late:
        raise ValueError(f"no music under {MUSIC} in {pack}")
    music.write_bytes(write(raw, [entry for entry in entries if entry[0] in late]))
    pack.write_bytes(write(raw, [entry for entry in entries if entry[0] not in late]))
    return len(late) // 2
