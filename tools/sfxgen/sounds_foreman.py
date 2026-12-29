"""The Foreman of the refinery: the plate he wears speaks for him."""

from collections.abc import Callable

import numpy as np
from sounds_infected import burst, heavy_step, swell, throat, thud
from synth import crackle, curve, filtered, mix, noise, resonant, struck, tone, unit, wobble

Rng = np.random.Generator
Recipe = Callable[[Rng], np.ndarray]

DRUM = [(150, 50, 1.0), (390, 90, 0.9), (880, 160, 0.4)]
STEEL = [1.0, 1.83, 2.71, 3.9, 5.36]


def groan(rng: Rng, seconds: float, start: float, end: float) -> np.ndarray:
    """Plate that bends: it sticks, slips and rings, and the slips come faster as it gives."""
    slips = tone(curve(seconds, (0, start), (seconds * 0.6, end), (seconds, start)) * (1 + 0.25 * wobble(rng, seconds, 7)), "saw")
    base = rng.uniform(390, 470)
    plate = [(base * ratio, 26 + 9 * index, 1.0 / (1 + 0.25 * index)) for index, ratio in enumerate(STEEL)]
    return unit(resonant(slips, plate))


def chain(rng: Rng, seconds: float, links: int) -> np.ndarray:
    parts = []
    for at in np.sort(rng.uniform(0, seconds * 0.85, links)):
        parts.append((at, rng.uniform(0.3, 1), struck(0.16, rng.uniform(1900, 3600), [1, 1.41, 2.2], 0.02)))
    return mix(seconds, *parts)


def voice(rng: Rng, seconds: float, pitch: list, loud: list, ring: float = 0.25) -> np.ndarray:
    """Not a throat: the plate he wears groans, a chain runs, and a valve lets go of his breath.
    What is left of the man is far behind it."""
    slowest, fastest = min(value for _, value in pitch), max(value for _, value in pitch)
    steam = noise(rng, seconds, 1600, 7000) * curve(seconds, (0, 0), (seconds * 0.55, 0.15), (seconds * 0.7, 1), (seconds, 0))
    parts = [
        (0, 1.0, groan(rng, seconds, slowest * 0.4, fastest * 0.8) * curve(seconds, *loud)),
        (0, 0.22, throat(rng, seconds, pitch, loud, DRUM, 1.2, 0.5)),
        (0, 0.3, chain(rng, seconds, max(3, round(9 * seconds)))),
        (0, 0.22, steam),
    ]
    for at in rng.uniform(0, seconds * 0.7, 3):
        parts.append((at, 1.6 * ring * rng.uniform(0.5, 1), struck(0.5, rng.uniform(300, 560), STEEL, 0.12)))
    return mix(seconds + 0.3, *parts)


def slam(rng: Rng) -> np.ndarray:
    dust = filtered(crackle(rng, 1.0, 160, 0.004), 0, 2600)
    return mix(1.5, (0, 1.0, thud(0.7, 90, 28, 0.14)), (0.01, 0.7, struck(1.1, 118, STEEL, 0.25)),
               (0.05, 0.4, dust))


def crack(rng: Rng) -> np.ndarray:
    """Weld seams that give, then plate on the floor."""
    parts = [(0, 1.0, thud(0.3, 240, 70, 0.04)), (0, 0.7, crackle(rng, 0.3, 200, 0.003))]
    for at in (0.05, 0.3, 0.52, 0.66):
        parts.append((at, 0.8 - at * 0.7, struck(0.7, rng.uniform(300, 620), STEEL, 0.14)))
    return mix(1.5, *parts)


VOICE = "infected.foreman"
ONE_SHOTS: dict[str, Recipe] = {
    f"{VOICE}_call": lambda r: voice(r, 2.0, [(0, 42), (0.9, 55), (2.0, 36)], swell(2.0), 0.4),
    f"{VOICE}_notice": lambda r: voice(r, 1.3, [(0, 50), (0.4, 92), (1.3, 48)], swell(1.3)),
    f"{VOICE}_special": lambda r: voice(r, 1.0, [(0, 46), (0.9, 105), (1.0, 100)], [(0, 0), (0.8, 1), (1.0, 0)]),
    f"{VOICE}_attack": lambda r: voice(r, 0.6, [(0, 88), (0.6, 46)], burst(0.6), 0.15),
    f"{VOICE}_hurt": lambda r: voice(r, 0.45, [(0, 98), (0.45, 62)], burst(0.45), 0.5),
    f"{VOICE}_daze": lambda r: voice(r, 1.6, [(0, 150), (0.3, 170), (1.6, 60)], burst(1.6), 0.6),
    f"{VOICE}_death": lambda r: mix(
        3.6, (0, 1, voice(r, 2.8, [(0, 130), (1.0, 84), (2.8, 24)], burst(2.8))), (2.5, 1.0, slam(r)),
        (2.9, 0.6, heavy_step(r))),
    "foreman.slam": slam,
    "foreman.crack": crack,
}
