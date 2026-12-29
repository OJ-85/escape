"""The sounds of the dens: the way in, the wiring, the growths and the pack as a whole."""

from collections.abc import Callable

import numpy as np
from sounds_infected import CRAWLER, bubbles, burst, heavy_step, splash, swell, throat, thud
from synth import crackle, curve, decay, drive, filtered, mix, mix_loop, noise, struck, sweep, tone, unit, wobble

Rng = np.random.Generator
Recipe = Callable[[Rng], np.ndarray]

MOTHER = [(210, 80, 1.0), (560, 140, 0.8), (1250, 280, 0.4)]
IRON = [1.0, 2.32, 3.17, 4.61, 6.13]


def way_in(rng: Rng) -> np.ndarray:
    """An iron door and the draught from below."""
    draught = filtered(noise(rng, 2.6, 60, 700), 0, 500) * curve(2.6, (0, 0), (0.7, 1), (2.6, 0))
    return mix(2.6, (0, 0.8, thud(0.5, 90, 40, 0.08)), (0.05, 0.35, struck(0.9, 140, IRON, 0.2)),
               (0.1, 0.8, unit(draught)))


def throw(rng: Rng) -> np.ndarray:
    """A heavy lever, then tubes that catch one after the other."""
    parts = [(0.0, 1.0, thud(0.25, 160, 60, 0.04)), (0.02, 0.5, struck(0.5, 420, IRON, 0.08))]
    for start in (0.35, 0.52, 0.8):
        parts.append((start, 0.3, struck(0.2, rng.uniform(1800, 2600), IRON, 0.02)))
    hum = tone(curve(1.8, (0, 100), (1.8, 100)), "saw") * curve(1.8, (0, 0), (0.4, 1), (1.8, 0))
    return mix(1.9, *parts, (0.1, 0.25, filtered(hum, 0, 900)))


def trip(rng: Rng) -> np.ndarray:
    spark = crackle(rng, 0.5, 90, 0.003) * decay(0.5, 0.12)
    fall = tone(curve(0.7, (0, 100), (0.7, 38)), "saw") * decay(0.7, 0.2)
    return mix(0.9, (0, 0.9, spark), (0, 0.6, thud(0.2, 220, 80, 0.03)), (0.05, 0.4, unit(fall)))


def pack_wakes(rng: Rng) -> np.ndarray:
    """Many throats at once, near and far."""
    parts = []
    for start in np.sort(rng.uniform(0, 1.0, 9)):
        pitch = rng.uniform(80, 190)
        length = rng.uniform(0.9, 1.6)
        path = [(0, pitch), (length * 0.4, pitch * 1.5), (length, pitch * 0.8)]
        parts.append((start, rng.uniform(0.3, 1), throat(rng, length, path, burst(length), CRAWLER, 0.8, 0.8)))
    return drive(mix(2.8, *parts), 1.6)


def den_dies(rng: Rng) -> np.ndarray:
    """A long breath out."""
    air = noise(rng, 4.0, 120, 1400) * curve(4.0, (0, 0), (0.5, 1), (4.0, 0))
    low = tone(curve(4.0, (0, 62), (4.0, 34))) * curve(4.0, (0, 0), (0.4, 1), (4.0, 0))
    return mix(4.0, (0, 0.6, unit(air)), (0, 0.8, low))


def cut(rng: Rng) -> np.ndarray:
    tear = noise(rng, 0.7, 400, 4200) * curve(0.7, (0, 0), (0.08, 1), (0.3, 0.3), (0.42, 0.9), (0.7, 0))
    return mix(0.9, (0, 0.8, unit(tear)), (0.1, 0.6, bubbles(rng, 0.7, 9, 160, 500)))


def heart(rng: Rng) -> np.ndarray:
    """Two slow beats. The length is twice `heart.beat_seconds` in the tuning file."""
    beat = 1.15
    parts = []
    for start in (0.0, beat):
        parts += [(start, 1.0, heavy_step(rng)), (start + 0.26, 0.6, thud(0.3, 62, 36, 0.07))]
    return mix_loop(2 * beat, *parts)


def suck(rng: Rng, seconds: float) -> np.ndarray:
    """Something heavy and wet that comes off the floor."""
    pull = noise(rng, seconds, 500, 5200) * np.clip(wobble(rng, seconds, 28) + 0.2, 0, 1)
    lips = sweep(seconds, 260, 1500) * np.clip(wobble(rng, seconds, 45) + 0.1, 0, 1)
    return unit(pull + 0.5 * lips) * curve(seconds, (0, 0), (seconds * 0.8, 1), (seconds, 0)) ** 1.6


def mother(rng: Rng, seconds: float, pitch: list, loud: list, rough: float = 1.0) -> np.ndarray:
    """Wet movement first: flesh that slides, sucks and drips. In it a woman's voice, and only
    under both the deep one."""
    high = [(at + 0.04, hertz * 3.1) for at, hertz in pitch]
    parts = [
        (0, 0.22, throat(rng, seconds, pitch, loud, MOTHER, rough, 0.6)),
        (0.05, 0.5, throat(rng, seconds, high, loud, CRAWLER, rough * 0.6, 0.8)),
        (0, 0.45, bubbles(rng, seconds, max(4, round(15 * seconds)), 420, 1500) * curve(seconds, *loud)),
    ]
    length = min(0.55, seconds * 0.7)
    for at in np.arange(0, seconds - length + 0.01, 0.6):
        parts.append((at, rng.uniform(0.6, 0.9), suck(rng, length)))
        parts.append((at + length * 0.8, 0.5, splash(rng, 0.35)))
    return mix(seconds + 0.1, *parts)


def brood_call(rng: Rng) -> np.ndarray:
    """A long wail, and wet things that answer it."""
    wail = mother(rng, 2.4, [(0, 60), (0.7, 150), (1.6, 128), (2.4, 70)], swell(2.4))
    return mix(2.8, (0, 1.0, wail), (0.8, 0.5, bubbles(rng, 1.8, 16, 200, 700)))


def crash(rng: Rng) -> np.ndarray:
    planks = [(at, rng.uniform(0.3, 0.7), struck(0.3, rng.uniform(180, 420), [1, 1.7, 2.6], 0.05))
              for at in rng.uniform(0.02, 0.5, 7)]
    return mix(1.2, (0, 1.0, thud(0.5, 110, 36, 0.1)), (0, 0.6, crackle(rng, 0.6, 120, 0.004)), *planks)


VOICE = "infected.den_mother"
DEN_MOTHER: dict[str, Recipe] = {
    f"{VOICE}_call": lambda r: mother(r, 2.2, [(0, 48), (1.0, 62), (2.2, 40)], swell(2.2), 0.6),
    f"{VOICE}_notice": lambda r: mother(r, 1.4, [(0, 58), (0.4, 120), (1.4, 60)], swell(1.4)),
    f"{VOICE}_special": lambda r: mother(r, 0.9, [(0, 55), (0.8, 140), (0.9, 130)], [(0, 0), (0.7, 1), (0.9, 0)]),
    f"{VOICE}_attack": lambda r: mother(r, 0.6, [(0, 110), (0.6, 58)], burst(0.6)),
    f"{VOICE}_hurt": lambda r: mother(r, 0.45, [(0, 125), (0.45, 80)], burst(0.45), 0.8),
    f"{VOICE}_daze": lambda r: mother(r, 1.5, [(0, 190), (0.3, 230), (1.5, 90)], burst(1.5)),
    f"{VOICE}_death": lambda r: mix(
        3.6, (0, 1, mother(r, 3.0, [(0, 170), (1.0, 110), (3.0, 28)], burst(3.0))), (2.6, 0.9, heavy_step(r))),
    f"{VOICE}_brood": brood_call,
    "den_mother.crash": crash,
}

ONE_SHOTS: dict[str, Recipe] = {
    **DEN_MOTHER,
    "dens.enter": way_in,
    "dens.throw": throw,
    "dens.trip": trip,
    "dens.wake": pack_wakes,
    "dens.cleared": den_dies,
    "dens.cut": cut,
}

LOOPS: dict[str, Recipe] = {"dens.heart": heart}
