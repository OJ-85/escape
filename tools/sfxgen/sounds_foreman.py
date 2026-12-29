"""The Foreman of the refinery: a voice inside a steel drum, and the plate he wears."""

from collections.abc import Callable

import numpy as np
from sounds_infected import burst, heavy_step, swell, throat, thud
from synth import crackle, filtered, mix, struck

Rng = np.random.Generator
Recipe = Callable[[Rng], np.ndarray]

DRUM = [(150, 50, 1.0), (390, 90, 0.9), (880, 160, 0.4)]
STEEL = [1.0, 1.83, 2.71, 3.9, 5.36]


def voice(rng: Rng, seconds: float, pitch: list, loud: list, ring: float = 0.25) -> np.ndarray:
    """A deep throat. The plate around it rings along."""
    parts = [(0, 1.0, throat(rng, seconds, pitch, loud, DRUM, 1.2, 0.5))]
    for at in rng.uniform(0, seconds * 0.7, 3):
        parts.append((at, ring * rng.uniform(0.5, 1), struck(0.5, rng.uniform(150, 260), STEEL, 0.12)))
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
