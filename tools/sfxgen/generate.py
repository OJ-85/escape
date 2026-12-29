"""Writes assets/generated/audio and its manifest from the recipes.

    tools/sfxgen/run.sh            everything
    tools/sfxgen/run.sh combat     only IDs that contain a word

Every sound has its own random seed, taken from its ID, so changing one leaves the others alone.
"""

import json
import struct
import subprocess
import sys
import wave
import zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from music import LAYERS, RECIPES, SUITES
from sounds import LOOPS, ONE_SHOTS
from synth import RATE, unit

ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT / "assets/generated/audio"
PEAK = 10 ** (-3 / 20)
MUSIC_PEAK = 10 ** (-9 / 20)


def seeded(name: str) -> np.random.Generator:
    return np.random.default_rng(zlib.crc32(name.encode()))


def soften_ends(signal: np.ndarray) -> np.ndarray:
    """A one-shot must start and stop at zero, or it clicks."""
    signal = signal.copy()
    start, end = round(0.0008 * RATE), round(0.012 * RATE)
    signal[:start] *= np.linspace(0, 1, start)
    signal[-end:] *= np.linspace(1, 0, end)
    return signal


def pcm(signal: np.ndarray) -> bytes:
    return np.round(signal * 32767).astype("<i2").tobytes()


def write_wav(path: Path, signal: np.ndarray, loops: bool) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(pcm(signal))
    if loops:
        add_loop_marker(path, len(signal))


def add_loop_marker(path: Path, frames: int) -> None:
    """Adds the standard `smpl` chunk, which the engine reads on import."""
    header = struct.pack("<9I", 0, 0, 1_000_000_000 // RATE, 60, 0, 0, 0, 1, 0)
    body = header + struct.pack("<6I", 0, 0, 0, frames - 1, 0, 0)
    data = path.read_bytes() + b"smpl" + struct.pack("<I", len(body)) + body
    path.write_bytes(data[:4] + struct.pack("<I", len(data) - 8) + data[8:])


def write_ogg(path: Path, signal: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    command = [
        "ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1",
        "-i", "-", "-c:a", "libvorbis", "-q:a", "4", "-fflags", "+bitexact",
        "-flags:a", "+bitexact", str(path),
    ]
    subprocess.run(command, input=pcm(signal), check=True)


def make(asset_id: str) -> None:
    """Renders one file. The recipe is looked up here, so that this can run in any process."""
    kind, name = asset_id.split(".", 1)
    rng = seeded(asset_id)
    if kind == "music":
        write_ogg(target(asset_id), MUSIC_PEAK * unit(RECIPES[name.split(".")[1]](rng)))
    elif name in ONE_SHOTS:
        write_wav(target(asset_id), PEAK * soften_ends(unit(ONE_SHOTS[name](rng))), loops=False)
    elif is_long(name):
        write_ogg(target(asset_id), PEAK * unit(LOOPS[name](rng)))
    else:
        write_wav(target(asset_id), PEAK * unit(LOOPS[name](rng)), loops=True)


def is_long(name: str) -> bool:
    """Beds of many seconds are compressed. The engine cannot loop short compressed files well."""
    return name.startswith("ambience.")


def target(asset_id: str) -> Path:
    kind, name = asset_id.split(".", 1)
    parts = name.split(".")
    if kind == "music":
        return TARGET / "music" / parts[0] / f"{parts[1]}.ogg"
    return TARGET / parts[0] / (parts[1] + (".ogg" if is_long(name) else ".wav"))


def entry(asset_id: str) -> dict:
    return {
        "id": asset_id, "type": asset_id.split(".")[0],
        "path": target(asset_id).relative_to(ROOT).as_posix(),
        "origin": "generated", "licence": "project",
    }


def main() -> None:
    wanted = sys.argv[1] if len(sys.argv) > 1 else ""
    ids = [f"sfx.{name}" for name in [*ONE_SHOTS, *LOOPS]]
    ids += [f"music.{suite}.{layer}" for suite in SUITES for layer in LAYERS]
    with ProcessPoolExecutor() as pool:
        list(pool.map(make, [asset_id for asset_id in ids if wanted in asset_id]))
    manifest = ROOT / "assets/manifest/audio.json"
    lines = ",\n".join("  " + json.dumps(entry(asset_id)) for asset_id in ids)
    manifest.write_text(f"[\n{lines}\n]\n", encoding="utf-8")
    print(f"{len(ids)} entries in {manifest.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
