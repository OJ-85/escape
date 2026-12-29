"""Boats: engines, the hull, water, and the horn of a patrol craft."""

import numpy as np
from sounds import Recipe, Rng, click, hit
from synth import crackle, curve, decay, drive, filtered, mix, noise, struck, sweep, times, tone, unit


def engine_loop(rng: Rng, hertz: float, rough: float, wash: float) -> np.ndarray:
    """A diesel. Two seconds with whole numbers of turns, so that the end runs into the start."""
    t = times(2.0)
    turns = [np.sin(2 * np.pi * hertz * part * t) / part for part in (1, 2, 3, 4.5, 6)]
    beat = 0.55 + 0.45 * np.abs(np.sin(np.pi * hertz * t)) ** 3
    water = noise(rng, 2.0, 300, 2600) * wash * (0.8 + 0.2 * np.sin(2 * np.pi * 1.5 * t))
    return unit(filtered(drive(sum(turns) * beat, rough) + water, 40, 3200))


def lapping(rng: Rng) -> np.ndarray:
    """Small waves against a hull."""
    t = times(4.0)
    swell = 0.45 + 0.35 * np.sin(2 * np.pi * 0.5 * t) + 0.2 * np.sin(2 * np.pi * 1.25 * t + 1)
    return unit(noise(rng, 4.0, 250, 1500) * swell)


def horn(rng: Rng) -> np.ndarray:
    pipe = tone(np.full(len(times(1.1)), 233.0), "saw") + tone(np.full(len(times(1.1)), 277.0), "saw")
    return filtered(drive(pipe, 1.6), 120, 2400) * curve(1.1, (0, 0), (0.05, 1), (0.85, 0.9), (1.1, 0))


ONE_SHOTS: dict[str, Recipe] = {
    "boat.bump": lambda r: mix(0.9, (0, 1.0, hit(r, 0.6, 1.0, 0)), (0, 0.6, struck(0.8, 92, [1, 1.6, 2.7], 0.16)),
                               (0.03, 0.3, noise(r, 0.7, 400, 2600) * decay(0.7, 0.15))),
    "boat.hit": lambda r: mix(0.5, (0, 0.8, click(r, 1500, 0.01)), (0, 0.8, struck(0.45, 340, [1, 2.2, 3.7], 0.07))),
    "boat.wreck": lambda r: mix(3.0, (0, 1.0, hit(r, 1.0, 1.0, 0)), (0, 0.8, struck(1.6, 70, [1, 1.5, 2.6], 0.4)),
                                (0.1, 0.6, crackle(r, 1.4, 60, 0.005) * decay(1.4, 0.5)),
                                (0.5, 0.8, noise(r, 2.4, 150, 1400) * curve(2.4, (0, 0), (0.5, 1), (2.4, 0))),
                                (0.9, 0.4, sweep(1.6, 130, 45) * decay(1.6, 0.5, 0.1))),
    "boat.gate": lambda r: mix(0.9, (0, 0.7, struck(0.9, 660, [1, 2.0, 3.01], 0.25)), (0.12, 0.5, struck(0.7, 880, [1, 2.0], 0.2))),
    "boat.patrol_notice": horn,
}

LOOPS: dict[str, Recipe] = {
    "boat.slow": lambda r: engine_loop(r, 14, 1.4, 0.2),
    "boat.full": lambda r: engine_loop(r, 27, 2.4, 0.5),
    "boat.drift": lapping,
    "boat.patrol": lambda r: engine_loop(r, 21, 1.8, 0.35),
}
