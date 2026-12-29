"""The sounds of the Signal route: the transmitter of Channel 9, its reels and its feed line."""

from collections.abc import Callable

import numpy as np
from sounds_infected import thud
from synth import crackle, curve, decay, filtered, mix, noise, struck, sweep, tone, unit, wobble

Rng = np.random.Generator
Recipe = Callable[[Rng], np.ndarray]

STEEL = [1.0, 2.41, 3.9, 5.2, 7.3]
GLASS = [1.0, 2.76, 5.4, 8.1]


def carrier(rng: Rng, seconds: float) -> np.ndarray:
    """Mains hum with a thin whine of the valve on top."""
    low = tone(curve(seconds, (0, 100), (seconds, 100)), "saw") + 0.6 * tone(curve(seconds, (0, 200), (seconds, 200)))
    whine = 0.12 * tone(1960 + 6 * wobble(rng, seconds, 2))
    return filtered(low, 60, 700) + whine


def hum(rng: Rng) -> np.ndarray:
    """Swells and falls, so that one follows another without a seam."""
    seconds = 4.4
    return carrier(rng, seconds) * curve(seconds, (0, 0), (0.5, 1), (3.9, 1), (seconds, 0))


def on_air(rng: Rng) -> np.ndarray:
    """A contactor falls in, the transformer takes the load and the valve comes up."""
    rise = carrier(rng, 3.0) * curve(3.0, (0, 0), (0.15, 0.4), (1.6, 1), (3.0, 0))
    glow = sweep(2.4, 300, 1960) * curve(2.4, (0, 0), (1.8, 0.5), (2.4, 0))
    return mix(3.2, (0, 1.0, thud(0.3, 130, 45, 0.05)), (0.01, 0.5, struck(0.5, 520, STEEL, 0.07)),
               (0.1, 0.8, unit(rise)), (0.3, 0.12, glow))


def reel(rng: Rng) -> np.ndarray:
    """A reel onto its hub, the lever, and the tape running up to speed."""
    flutter = noise(rng, 1.1, 900, 5200) * (0.6 + 0.4 * tone(curve(1.1, (0, 6), (1.1, 24)))) * curve(1.1, (0, 0), (0.6, 1), (1.1, 0))
    return mix(1.8, (0, 0.7, thud(0.15, 260, 120, 0.03)), (0.3, 0.6, struck(0.2, 900, STEEL, 0.02)), (0.42, 0.4, unit(flutter)))


def reel_out(rng: Rng) -> np.ndarray:
    """The loose end of a tape that slaps against the machine and slows down."""
    parts = []
    at, pause = 0.0, 0.09
    while at < 1.5:
        slap = noise(rng, 0.05, 700, 5000) * decay(0.05, 0.012)
        parts.append((at, 0.8 - 0.35 * at, unit(slap)))
        at += pause
        pause *= 1.13
    return mix(1.8, *parts)


def trip(rng: Rng) -> np.ndarray:
    """A breaker far above goes, and the hum falls with it."""
    fall = filtered(tone(curve(1.3, (0, 100), (0.2, 96), (1.3, 28)), "saw"), 40, 700) * curve(1.3, (0, 1), (1.3, 0))
    spark = crackle(rng, 0.4, 110, 0.003) * decay(0.4, 0.09)
    return mix(1.6, (0, 0.9, thud(0.2, 200, 70, 0.03)), (0, 0.6, struck(0.9, 330, STEEL, 0.16)), (0.02, 0.5, spark), (0.05, 0.6, unit(fall)))


def breaker(rng: Rng) -> np.ndarray:
    return mix(1.3, (0, 0.4, struck(0.2, 700, STEEL, 0.02)), (0.12, 1.0, thud(0.25, 180, 60, 0.04)),
               (0.13, 0.6, struck(0.9, 400, STEEL, 0.15)), (0.2, 0.25, crackle(rng, 0.25, 60, 0.002)))


def struck_rack(rng: Rng, pitch: float) -> np.ndarray:
    """Fists on a steel cabinet with glass in it."""
    return mix(0.7, (0, 1.0, thud(0.25, 150, 55, 0.04)), (0, 0.6, struck(0.5, pitch, STEEL, 0.07)),
               (rng.uniform(0.02, 0.06), 0.2, struck(0.3, pitch * 6, GLASS, 0.04)))


ONE_SHOTS: dict[str, Recipe] = {
    "signal.hum": hum,
    "signal.on_air": on_air,
    "signal.reel": reel,
    "signal.reel_out": reel_out,
    "signal.trip": trip,
    "signal.breaker": breaker,
    "signal.struck_1": lambda r: struck_rack(r, 230),
    "signal.struck_2": lambda r: struck_rack(r, 262),
    "signal.struck_3": lambda r: struck_rack(r, 205),
}
