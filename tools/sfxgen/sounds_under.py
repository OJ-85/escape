"""The gallery below the Line: stone that gives way, and what still works down there."""

from collections.abc import Callable

import numpy as np
from sounds import click, creak
from sounds_infected import masonry, thud
from synth import crackle, curve, filtered, mix, mix_loop, noise, struck, sweep, wobble

Rng = np.random.Generator
Recipe = Callable[[Rng], np.ndarray]

IRON = [1.0, 2.76, 5.4, 8.9]


def collapse(rng: Rng) -> np.ndarray:
    """Props that snap one after the other, then the roof."""
    parts = [(0.0, 0.7, creak(rng, 0.9, 210, 90))]
    for at in (0.55, 0.8, 0.95, 1.05):
        parts.append((at, 0.8, thud(0.25, 260, 90, 0.03)))
        parts.append((at, 0.5, crackle(rng, 0.25, 260, 0.003)))
    for at in (1.1, 1.5, 2.0, 2.7):
        parts.append((at, 1.2 - at * 0.25, thud(1.1, 74, 24, 0.3)))
        parts.append((at, 0.5, masonry(rng)))
    return mix(4.2, *parts, (1.1, 0.5, filtered(crackle(rng, 2.8, 130, 0.006), 0, 2200)))


def rumble(rng: Rng) -> np.ndarray:
    """Every part wraps round the end, so that it loops."""
    seconds = 5.0
    bed = noise(rng, seconds + 0.6, 24, 130)
    fade = curve(seconds + 0.6, (0, 0), (0.6, 1), (seconds, 1), (seconds + 0.6, 0))
    parts = [(0.0, 1.0, bed * fade)]
    for at in rng.uniform(0, seconds, 16):
        parts.append((at, rng.uniform(0.25, 0.6), thud(0.8, rng.uniform(60, 110), 28, 0.12)))
    for at in rng.uniform(0, seconds, 9):
        parts.append((at, rng.uniform(0.15, 0.35), filtered(crackle(rng, 0.7, 120, 0.005), 0, 3000)))
    return mix_loop(seconds, *parts)


def crank(rng: Rng) -> np.ndarray:
    """Four turns of a dry handle, and a relay that takes."""
    parts = []
    for turn in range(4):
        parts.append((turn * 0.27, 0.5, creak(rng, 0.24, 420, 520)))
        parts.append((turn * 0.27 + 0.16, 0.5, click(rng, 900)))
    parts.append((1.15, 0.9, struck(0.5, 240, IRON, 0.06)))
    hum = sweep(0.8, 48, 100, "saw") * curve(0.8, (0, 0), (0.3, 1), (0.8, 0))
    return mix(2.1, *parts, (1.2, 0.35, filtered(hum, 0, 900)))


def lamps_out(rng: Rng) -> np.ndarray:
    seconds = 1.5
    hum = sweep(seconds, 100, 31, "saw") * curve(seconds, (0, 1), (0.8, 0.5), (seconds, 0))
    flutter = 0.65 + 0.35 * wobble(rng, seconds, 14)
    return mix(1.9, (0, 0.8, filtered(hum * flutter, 0, 1200)), (1.0, 0.8, struck(0.7, 190, IRON, 0.12)))


ONE_SHOTS: dict[str, Recipe] = {
    "under.collapse": collapse,
    "under.crank": crank,
    "under.lamps_out": lamps_out,
    "under.crack": lambda r: mix(0.8, (0, 0.8, creak(r, 0.4, 300, 160)), (0.3, 1.0, thud(0.25, 280, 100, 0.03)),
                                 (0.3, 0.5, crackle(r, 0.4, 200, 0.004))),
    "under.rock": lambda r: mix(1.2, (0, 1.0, thud(0.6, 120, 38, 0.09)), (0.0, 0.8, masonry(r))),
    "under.charge_set": lambda r: mix(0.8, (0, 0.7, struck(0.4, 340, IRON, 0.05)), (0.25, 0.9, click(r, 1300)),
                                      (0.4, 0.4, filtered(crackle(r, 0.35, 300, 0.002), 1500, 9000))),
}
LOOPS: dict[str, Recipe] = {"under.rumble": rumble}
