"""Checks the sound files: format, level, clean ends and loop settings."""

import array
import json
import math
import sys
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LAYERS = ("explore", "tension", "chase", "siege")
# A second piece for the calm layer. The game takes turns.
SECOND = "explore_2"
MINIMUM_SOUNDS = 60
PEAK_LIMIT_DB = -1.0
QUIETEST_PEAK_DB = -24.0
# A one-shot that starts or ends above this share of full scale clicks.
END_LIMIT = 0.01


def decibels(amplitude: float) -> float:
    return 20 * math.log10(max(amplitude, 1e-6))


def check_wav(path: Path) -> list[str]:
    with wave.open(str(path), "rb") as file:
        if (file.getnchannels(), file.getsampwidth(), file.getframerate()) != (1, 2, 44100):
            return ["must be 16 bit mono at 44100 Hz"]
        samples = array.array("h", file.readframes(file.getnframes()))
    if sys.byteorder == "big":
        samples.byteswap()
    problems = []
    peak = decibels(max(abs(value) for value in samples) / 32768)
    if not QUIETEST_PEAK_DB <= peak <= PEAK_LIMIT_DB:
        problems.append(f"peaks at {peak:.1f} dB")
    if max(abs(samples[0]), abs(samples[-1])) / 32768 > END_LIMIT:
        problems.append("starts or ends with a click")
    return problems


def check_ogg(path: Path, sides: int) -> list[str]:
    head = path.read_bytes()[:200]
    # The first packet of a Vorbis file names the number of channels.
    if head[head.index(b"\x01vorbis") + 11] != sides:
        return [f"must have {sides} channel{'s' if sides > 1 else ''}"]
    settings = Path(f"{path}.import")
    if settings.is_file() and "loop=true" in settings.read_text(encoding="utf-8").splitlines():
        return []
    return ["is a loop, so its .import file needs loop=true"]


def main() -> int:
    problems: list[str] = []
    sounds = 0
    suites: dict[str, set[str]] = {}
    for manifest in sorted((ROOT / "assets/manifest").glob("*.json")):
        for entry in json.loads(manifest.read_text(encoding="utf-8")):
            path = ROOT / entry["path"]
            if entry["type"] not in ("sfx", "music") or not path.is_file():
                continue
            if entry["type"] == "sfx":
                sounds += 1
            else:
                suite, _, layer = entry["id"].rpartition(".")
                suites.setdefault(suite, set()).add(layer)
            # Music and backgrounds surround the player. Everything else has a place in the world.
            sides = 2 if entry["id"].startswith(("music.", "sfx.ambience.")) else 1
            found = check_wav(path) if path.suffix == ".wav" else check_ogg(path, sides)
            problems += [f"{entry['id']} {text}" for text in found]
    for suite, layers in suites.items():
        if unknown := layers - {*LAYERS, SECOND}:
            problems.append(f"{suite} has unknown layers: {', '.join(sorted(unknown))}")
    for region in sorted((ROOT / "content/regions").glob("*.json")):
        # The game plays the suite with the name of the region.
        if suites.get(f"music.{region.stem}") != {*LAYERS, SECOND}:
            problems.append(f"music.{region.stem} needs exactly the layers {', '.join(LAYERS)}, {SECOND}")
    if sounds < MINIMUM_SOUNDS:
        problems.append(f"only {sounds} sounds, expected at least {MINIMUM_SOUNDS}")
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Audio: {sounds} sounds, {len(suites)} music suites, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
