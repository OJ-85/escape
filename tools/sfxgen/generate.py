"""Writes assets/generated/audio, its manifests and the loudness tables from the recipes.

    tools/sfxgen/run.sh              everything
    tools/sfxgen/run.sh combat       only IDs that contain a word
    tools/sfxgen/run.sh --measure    no sounds, only the loudness of all sound files

Every module here named `sounds*.py` or `music*.py` is picked up by itself. It may have
`ONE_SHOTS` and `LOOPS`, recipes by asset ID without `sfx.`, and `SUITES`, recipes by suite and
layer. Each module has a manifest and a loudness table of its own, so that branches which add
sounds do not get in each other's way.

Every sound has its own random seed, taken from its ID, so changing one leaves the others alone.
"""

import importlib
import json
import subprocess
import sys
import wave
import zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import character
import numpy as np
import wide
from loudness import integrated, loudest_moment, read
from synth import RATE, unit

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
TARGET = ROOT / "assets/generated/audio"
MANIFESTS = ROOT / "assets/manifest"
TABLES = HERE / "loudness"
PEAK = 10 ** (-3 / 20)
# Loudness of the music by layer, so that every suite sits at the same place in the mix.
MUSIC_LUFS = {"explore": -23.0, "tension": -24.0, "chase": -18.0, "siege": -18.0}
MUSIC_PEAK = 10 ** (-2 / 20)
MUSIC_QUALITY = 0
EFFECT_QUALITY = 7
BED_QUALITY = 4
IMPORT = '[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[params]\n\nloop=true\n'


class Module:
    def __init__(self, name: str) -> None:
        self.name = name
        code = importlib.import_module(name)
        self.one_shots: dict = getattr(code, "ONE_SHOTS", {})
        self.loops: dict = getattr(code, "LOOPS", {})
        self.suites: dict = getattr(code, "SUITES", {})

    def ids(self) -> list[str]:
        music = [f"music.{suite}.{layer}" for suite, layers in self.suites.items() for layer in layers]
        return [f"sfx.{name}" for name in [*self.one_shots, *self.loops]] + music


def modules() -> list[Module]:
    names = sorted(path.stem for path in HERE.glob("*.py") if path.stem.startswith(("sounds", "music")))
    return [Module(name) for name in names]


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
    """One row or two, with the channels of each moment side by side."""
    return np.round(signal * 32767).astype("<i2").tobytes(order="F")


def write_wav(path: Path, signal: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(pcm(signal))


def write_ogg(path: Path, signal: np.ndarray, quality: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    command = [
        "ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", str(signal.ndim),
        "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), "-fflags", "+bitexact",
        "-flags:a", "+bitexact", str(path),
    ]
    subprocess.run(command, input=pcm(signal), check=True)
    settings = Path(f"{path}.import")
    if not settings.exists():
        # The engine fills in the rest when it imports the file.
        settings.write_text(IMPORT, encoding="utf-8")


def layer_of(name: str) -> str:
    """`explore_2` is a second piece for the layer `explore`."""
    return name.partition("_")[0]


def levelled(signal: np.ndarray, layer: str) -> np.ndarray:
    """Music at the loudness of its layer, unless its peaks forbid it."""
    signal = unit(signal)
    gain = 10 ** ((MUSIC_LUFS[layer] - integrated(signal)) / 20)
    return signal * min(gain, MUSIC_PEAK)


def make(module_name: str, asset_id: str) -> None:
    """Renders one file. The recipe is looked up here, so that this can run in any process."""
    module = Module(module_name)
    kind, name = asset_id.split(".", 1)
    rng = seeded(asset_id)
    path = target(asset_id, module)
    if kind == "music":
        suite, layer = name.split(".")
        piece = wide.finished(rng, module.suites[suite][layer](rng), layer_of(layer))
        write_ogg(path, levelled(piece, layer_of(layer)), MUSIC_QUALITY)
    elif name.startswith("ambience."):
        # Backgrounds have no place in the world, so they can surround the player.
        write_ogg(path, PEAK * unit(wide.bed(rng, module.loops[name])), BED_QUALITY)
    elif name in module.one_shots:
        write_wav(path, PEAK * soften_ends(unit(module.one_shots[name](rng))))
    else:
        # The engine reads past the end of a looped WAV file, which clicks. Ogg files loop cleanly.
        write_ogg(path, PEAK * unit(module.loops[name](rng)), EFFECT_QUALITY)


def target(asset_id: str, module: Module) -> Path:
    kind, name = asset_id.split(".", 1)
    parts = name.split(".")
    if kind == "music":
        return TARGET / "music" / parts[0] / f"{parts[1]}.ogg"
    return TARGET / parts[0] / (parts[1] + (".ogg" if name in module.loops else ".wav"))


def write_manifest(module: Module) -> None:
    lines = [
        json.dumps({
            "id": asset_id, "type": asset_id.split(".")[0],
            "path": target(asset_id, module).relative_to(ROOT).as_posix(),
            "origin": "generated", "licence": "project",
        })
        for asset_id in module.ids()
    ]
    text = ",\n".join("  " + line for line in lines)
    (MANIFESTS / f"audio_{module.name}.json").write_text(f"[\n{text}\n]\n", encoding="utf-8")


def measure(path: Path) -> tuple[float, int]:
    """Loops by their average, everything else by its loudest moment. With the file's checksum."""
    signal = read(path)
    value = integrated(signal) if path.suffix == ".ogg" else loudest_moment(signal)
    return round(value, 1), zlib.crc32(path.read_bytes())


def write_tables(pool: ProcessPoolExecutor) -> None:
    """One table for each manifest that has sounds, so replaced files are measured too."""
    TABLES.mkdir(exist_ok=True)
    wanted = set()
    files: dict[str, Path] = {}
    for manifest in sorted(MANIFESTS.glob("*.json")):
        entries = json.loads(manifest.read_text(encoding="utf-8"))
        paths = {e["id"]: ROOT / e["path"] for e in entries if e["type"] in ("sfx", "music")}
        if not paths:
            continue
        files |= paths
        rows = zip(sorted(paths), pool.map(measure, [paths[key] for key in sorted(paths)], chunksize=8))
        text = ",\n".join(f'  "{key}": [{value}, {checksum}]' for key, (value, checksum) in rows)
        table = TABLES / manifest.name
        table.write_text(f"{{\n{text}\n}}\n", encoding="utf-8")
        wanted.add(table)
    for stale in set(TABLES.glob("*.json")) - wanted:
        stale.unlink()
    # An enemy with a notice cry has a voice. A brood or a loose voice belongs to its mother.
    kinds = {key.split(".")[2].removesuffix("_notice") for key in files if key.startswith("sfx.infected.") and key.endswith("_notice")}
    character.write(pool, files, sorted(kinds))


def main() -> None:
    words = sys.argv[1:]
    found = modules()
    owners: dict[str, str] = {}
    for module in found:
        for asset_id in module.ids():
            if asset_id in owners:
                sys.exit(f"{asset_id} is in both {owners[asset_id]}.py and {module.name}.py")
            owners[asset_id] = module.name
    with ProcessPoolExecutor() as pool:
        if words != ["--measure"]:
            wanted = [key for key in owners if not words or any(word in key for word in words)]
            # Music takes longest, so it goes first and no core waits for it at the end.
            wanted.sort(key=lambda key: not key.startswith("music."))
            list(pool.map(make, [owners[key] for key in wanted], wanted))
            for module in found:
                write_manifest(module)
        write_tables(pool)
    print(f"{len(owners)} sounds in {len(found)} modules")


if __name__ == "__main__":
    main()
