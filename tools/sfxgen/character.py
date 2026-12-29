"""What the loudness does not tell: how wide and how bright the music is, what a small speaker
leaves of it, and how much the voices of two enemies have in common.

`run.sh` writes the numbers to character.json. tools/validate/check_character.py judges them.
"""

import json
from collections.abc import Iterable
from pathlib import Path

import numpy as np
from loudness import integrated, read
from synth import RATE, filtered

HERE = Path(__file__).resolve().parent
TABLE = HERE / "character.json"
# Thirds of an octave, more or less, from the deepest growl to the highest hiss.
BANDS = np.geomspace(50, 10000, 25)
SMALL_SPEAKER = 200.0
# Nobody hears what is this far below the rest of a voice.
UNHEARD = -45.0


def power(signal: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    return np.fft.rfftfreq(signal.shape[-1], 1 / RATE), np.abs(np.fft.rfft(signal)) ** 2


def decibels(part: float, whole: float) -> float:
    return round(float(10 * np.log10(max(part / whole, 1e-9))), 1)


def of_loop(path: Path) -> dict[str, float]:
    signal = np.atleast_2d(read(path))
    middle, side = signal.mean(axis=0), (signal[0] - signal[-1]) / 2
    hertz, spectrum = power(signal)
    spectrum = spectrum.sum(axis=0)
    return {
        # The difference between the sides, against what they share.
        "width": decibels(np.sum(side**2), np.sum(middle**2)),
        "air": decibels(spectrum[(hertz > 2000) & (hertz < 8000)].sum(), spectrum.sum()),
        "small_speaker_loss": round(integrated(signal) - integrated(filtered(signal, SMALL_SPEAKER)), 1),
    }


def of_voice(paths: Iterable[Path]) -> list[float]:
    """The average share of each band, in decibels. Steps are not part of a voice."""
    shares = []
    for path in paths:
        hertz, spectrum = power(read(path))
        shares.append([spectrum[(hertz >= low) & (hertz < high)].sum() / spectrum.sum() for low, high in zip(BANDS, BANDS[1:])])
    return [max(decibels(share, 1.0), UNHEARD) for share in np.mean(shares, axis=0)]


def write(pool, files: dict[str, Path], kinds: list[str]) -> None:
    """`kinds` are the infected with a voice, such as `foreman`."""
    loops = sorted(key for key in files if key.startswith(("music.", "sfx.ambience.")))
    voices = {
        kind: [files[key] for key in sorted(files) if key.startswith(f"sfx.infected.{kind}_") and "_step" not in key]
        for kind in kinds
    }
    rows = [("loops", key, value) for key, value in zip(loops, pool.map(of_loop, [files[key] for key in loops]))]
    rows += [("voices", kind, value) for kind, value in zip(voices, pool.map(of_voice, voices.values()))]
    parts = []
    for part in ("loops", "voices"):
        lines = ",\n".join(f'    "{key}": {json.dumps(value)}' for name, key, value in rows if name == part)
        parts.append(f'  "{part}": {{\n{lines}\n  }}')
    TABLE.write_text("{\n" + ",\n".join(parts) + "\n}\n", encoding="utf-8")
