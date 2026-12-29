"""Mines, and the hunter drone Gavel."""

import numpy as np
from sounds import Recipe, Rng, click, hit
from synth import (
    crackle, curve, decay, drive, filtered, mix, noise, struck, sweep, times, tone, unit,
)


def rotors(rng: Rng, seconds: float, start: float, end: float) -> np.ndarray:
    """Four heavy rotors that are never quite in step."""
    parts = []
    for ratio in (1.0, 1.013, 0.988, 2.02):
        pitch = np.geomspace(start, end, len(times(seconds))) * ratio
        parts.append((0, 0.5 / ratio, tone(pitch, "saw")))
    wash = noise(rng, seconds, 150, 1800) * 0.5
    return filtered(mix(seconds, *parts, (0, 1.0, wash)), 60, 2600)


def rotor_loop(rng: Rng) -> np.ndarray:
    """Whole numbers of turns, so that the end runs into the start."""
    t = times(2.0)
    parts = [np.sin(2 * np.pi * hertz * t) / (1 + index) for index, hertz in enumerate((62, 63, 125, 187.5, 250))]
    chop = 0.7 + 0.3 * np.sin(2 * np.pi * 15.5 * t)
    return unit(filtered(sum(parts) * chop + noise(rng, 2.0, 200, 1600) * 0.35 * chop, 50, 2600))


def slam(rng: Rng) -> np.ndarray:
    metal = struck(1.4, 118, [1, 1.52, 2.4, 3.8, 5.1], 0.22)
    return mix(1.8, (0, 1.0, hit(rng, 1.2, 1.0, 0)), (0, 0.8, metal), (0, 0.9, sweep(0.6, 95, 30) * decay(0.6, 0.12)),
               (0.05, 0.4, crackle(rng, 1.0, 70, 0.004) * decay(1.0, 0.25)))


def beeps(seconds: float, pitch: float, gaps: list[float]) -> np.ndarray:
    short = np.sin(2 * np.pi * pitch * times(0.06)) * curve(0.06, (0, 0), (0.005, 1), (0.05, 1), (0.06, 0))
    return mix(seconds, *[(at, 0.8, short) for at in gaps])


MILITARY: dict[str, Recipe] = {
    "military.mine_tick": lambda r: mix(0.08, (0, 1.0, click(r, 1900, 0.006))),
    "military.mine_click": lambda r: mix(0.5, (0, 1.0, click(r, 620, 0.02)), (0.05, 0.5, beeps(0.4, 2300, [0, 0.1, 0.2, 0.3]))),
    "military.mine_disarmed": lambda r: mix(0.7, (0, 0.7, click(r, 500, 0.02)), (0.25, 0.8, click(r, 340, 0.03)),
                                            (0.3, 0.3, sweep(0.35, 700, 200) * decay(0.35, 0.08))),
    "gavel.notice": lambda r: mix(1.6, (0, 0.8, drive(sweep(0.7, 210, 420, "saw"), 2) * decay(0.7, 0.4, 0.05)),
                                  (0.75, 0.9, drive(sweep(0.8, 210, 160, "saw"), 2) * decay(0.8, 0.3, 0.05))),
    "gavel.mark": lambda r: beeps(1.1, 1480, [0, 0.24, 0.44, 0.6, 0.72, 0.81, 0.88, 0.94, 1.0]),
    "gavel.dive": lambda r: rotors(r, 0.7, 90, 420) * curve(0.7, (0, 0), (0.1, 0.7), (0.65, 1), (0.7, 0)),
    "gavel.slam": slam,
    "gavel.rise": lambda r: rotors(r, 1.4, 38, 130) * curve(1.4, (0, 0), (0.6, 1), (1.4, 0)),
    "gavel.hurt": lambda r: mix(0.7, (0, 1, hit(r, 0.5, 1.0, 0)), (0, 0.6, struck(0.6, 410, [1, 2.3, 3.9], 0.08))),
    "gavel.death": lambda r: mix(3.4, (0, 0.8, rotors(r, 2.0, 160, 28) * curve(2.0, (0, 1), (2, 0.2))),
                                 (0.2, 0.6, crackle(r, 2.4, 50, 0.005)), (1.7, 1.0, slam(r))),
}

MILITARY_LOOPS: dict[str, Recipe] = {"gavel.rotors": rotor_loop}
