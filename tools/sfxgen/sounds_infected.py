"""The voices of the infected beyond the Husk and the Sprinter. Each type has its own timbre.

Every type has the sounds call, notice, special, attack, hurt, death and two steps.
"""

from collections.abc import Callable

import numpy as np
from synth import (
    crackle, curve, decay, drive, filtered, mix, noise, resonant, struck, sweep, tone, unit, wobble,
)

Rng = np.random.Generator
Recipe = Callable[[Rng], np.ndarray]
Points = list[tuple[float, float]]
Mouth = list[tuple[float, float, float]]

CRAWLER = [(340, 120, 1.0), (1350, 260, 0.7), (2700, 500, 0.4)]
SHRIEKER = [(1150, 260, 1.0), (2450, 380, 1.0), (3900, 700, 0.8)]
BLOATER = [(210, 90, 1.0), (520, 140, 0.7), (1100, 300, 0.2)]
LURKER = [(620, 90, 0.8), (1900, 160, 1.0), (3300, 300, 0.7)]
SPITTER = [(480, 150, 1.0), (1500, 260, 0.5), (4200, 900, 0.8)]
BRUTE = [(150, 70, 1.0), (390, 120, 0.8), (900, 260, 0.3)]


def throat(rng: Rng, seconds: float, pitch: Points, loud: Points, mouth: Mouth, rough: float,
           breath: float) -> np.ndarray:
    """A buzz and breath shaped by a mouth, like `voice` in sounds.py but with a deeper rattle."""
    hertz = curve(seconds, *pitch) * (1 + 0.05 * wobble(rng, seconds, 8))
    buzz = tone(hertz, "saw") * (1 + rough * wobble(rng, seconds, 30))
    air = breath * noise(rng, seconds, 300, 7000)
    return drive(resonant(unit(buzz) + air, mouth), 1 + 2 * rough) * curve(seconds, *loud)


def swell(seconds: float) -> Points:
    return [(0, 0), (seconds * 0.3, 1), (seconds * 0.7, 0.7), (seconds, 0)]


def burst(seconds: float) -> Points:
    return [(0, 0), (0.03, 1), (seconds * 0.5, 0.6), (seconds, 0)]


def thud(seconds: float, start: float, end: float, half: float) -> np.ndarray:
    return sweep(seconds, start, end) * decay(seconds, half)


def scrape(rng: Rng) -> np.ndarray:
    """A body dragged on its elbows."""
    drag = noise(rng, 0.6, 180, 1700) * curve(0.6, (0, 0), (0.2, 1), (0.35, 0.8), (0.6, 0))
    return mix(0.7, (0, 0.8, drag), (0.02, 0.6, thud(0.2, 120, 60, 0.02)))


def bubbles(rng: Rng, seconds: float, count: int, low: float, high: float) -> np.ndarray:
    parts = []
    for start in np.sort(rng.uniform(0, seconds - 0.15, count)):
        pitch = rng.uniform(low, high)
        pop = sweep(0.13, pitch, pitch * 1.9) * curve(0.13, (0, 0), (0.05, 1), (0.13, 0))
        parts.append((start, rng.uniform(0.4, 1.0), pop))
    return mix(seconds, *parts)


def clicking(rng: Rng, seconds: float, first: float, last: float) -> np.ndarray:
    """Dry clicks of a tongue whose pauses go from `first` to `last` seconds."""
    parts, start = [], 0.0
    while start < seconds - 0.08:
        parts.append((start, rng.uniform(0.6, 1), struck(0.07, 1500, [1, 1.7, 2.9], 0.006)))
        start += first + (last - first) * start / seconds
    return mix(seconds, *parts)


def splash(rng: Rng, seconds: float) -> np.ndarray:
    wet = noise(rng, seconds, 300, 4200) * decay(seconds, seconds * 0.12, 0.006)
    return mix(seconds, (0, 1, wet), (0.02, 0.6, bubbles(rng, seconds * 0.9, 9, 300, 900)))


def hiss(rng: Rng, seconds: float, low: float, high: float) -> np.ndarray:
    """Even from end to end, so that it loops."""
    return noise(rng, seconds, low, high) * (0.75 + 0.25 * wobble(rng, seconds, 5))


def pop(rng: Rng) -> np.ndarray:
    gas = noise(rng, 1.4, 700, 6000) * decay(1.4, 0.3, 0.05)
    return mix(1.6, (0, 1.2, thud(0.5, 150, 40, 0.07)), (0, 1, splash(rng, 0.9)), (0.05, 0.5, gas))


def masonry(rng: Rng) -> np.ndarray:
    rubble = crackle(rng, 1.2, 60, 0.006) * decay(1.2, 0.25, 0.02)
    return mix(1.4, (0, 1.3, thud(0.7, 110, 32, 0.09)), (0.01, 0.9, filtered(rubble, 150, 4000)),
               (0, 0.6, noise(rng, 0.5, 100, 2500) * decay(0.5, 0.05)))


def heavy_step(rng: Rng) -> np.ndarray:
    grit = noise(rng, 0.4, 200, 2400) * decay(0.4, 0.04)
    return mix(0.5, (0, 1.2, thud(0.45, 85, 34, 0.06)), (0.01, 0.35, grit))


def wet_step(rng: Rng) -> np.ndarray:
    return mix(0.4, (0, 0.9, thud(0.3, 110, 45, 0.04)), (0.02, 0.6, splash(rng, 0.3)))


def light_step(rng: Rng, low: float) -> np.ndarray:
    return mix(0.2, (0, 0.8, noise(rng, 0.14, low, 6000) * decay(0.14, 0.012)),
               (0, 0.5, thud(0.14, 190, 90, 0.014)))


SOUNDS: dict[str, Recipe] = {
    "crawler_call": lambda r: throat(r, 1.4, [(0, 58), (1.4, 48)], swell(1.4), CRAWLER, 0.9, 0.9),
    "crawler_notice": lambda r: throat(
        r, 0.8, [(0, 70), (0.3, 140), (0.8, 90)], burst(0.8), CRAWLER, 0.9, 0.5),
    "crawler_special": lambda r: mix(
        0.7, (0, 1, throat(r, 0.55, [(0, 90), (0.55, 190)], burst(0.55), CRAWLER, 0.8, 0.4)),
        (0, 0.5, scrape(r))),
    "crawler_attack": lambda r: throat(
        r, 0.4, [(0, 130), (0.4, 80)], burst(0.4), CRAWLER, 0.9, 0.6),
    "crawler_hurt": lambda r: throat(r, 0.35, [(0, 170), (0.35, 90)], burst(0.35), CRAWLER, 0.7, 0.4),
    "crawler_death": lambda r: throat(r, 1.3, [(0, 130), (1.3, 40)], burst(1.3), CRAWLER, 0.9, 0.8),
    "crawler_step_1": scrape,
    "crawler_step_2": scrape,
    # High, thin and trembling
    "shrieker_call": lambda r: throat(
        r, 1.6, [(0, 420), (0.5, 520), (1.0, 440), (1.6, 380)], swell(1.6), SHRIEKER, 0.15, 0.2),
    "shrieker_notice": lambda r: throat(
        r, 0.6, [(0, 500), (0.6, 900)], burst(0.6), SHRIEKER, 0.3, 0.3),
    "shrieker_special": lambda r: throat(
        r, 1.0, [(0, 300), (1.0, 640)], [(0, 0), (0.8, 0.7), (1.0, 0)], SHRIEKER, 0.3, 1.2),
    "shrieker_scream": lambda r: mix(
        2.2,
        (0, 1, throat(r, 2.1, [(0, 700), (0.15, 1250), (1.5, 1130), (2.1, 600)],
                      [(0, 0), (0.05, 1), (1.6, 0.9), (2.1, 0)], SHRIEKER, 0.5, 0.35)),
        (0, 0.6, throat(r, 2.0, [(0, 760), (0.2, 1330), (2.0, 800)], swell(2.0), SHRIEKER, 0.6, 0.2))),
    "shrieker_attack": lambda r: throat(
        r, 0.35, [(0, 820), (0.35, 500)], burst(0.35), SHRIEKER, 0.6, 0.4),
    "shrieker_hurt": lambda r: throat(
        r, 0.3, [(0, 1000), (0.3, 620)], burst(0.3), SHRIEKER, 0.4, 0.3),
    "shrieker_death": lambda r: throat(
        r, 1.3, [(0, 1100), (0.4, 700), (1.3, 160)], burst(1.3), SHRIEKER, 0.6, 0.5),
    "shrieker_step_1": lambda r: light_step(r, 1300),
    "shrieker_step_2": lambda r: light_step(r, 1300),
    # Deep and full of liquid
    "bloater_call": lambda r: mix(
        2.0, (0, 0.8, throat(r, 1.8, [(0, 46), (1.8, 40)], swell(1.8), BLOATER, 0.6, 0.3)),
        (0, 0.7, bubbles(r, 1.9, 14, 90, 260))),
    "bloater_notice": lambda r: mix(
        1.2, (0, 1, throat(r, 1.1, [(0, 50), (0.4, 78), (1.1, 48)], swell(1.1), BLOATER, 0.7, 0.3)),
        (0.1, 0.5, bubbles(r, 0.9, 8, 110, 300))),
    "bloater_special": lambda r: mix(
        1.2, (0, 0.8, bubbles(r, 1.1, 26, 120, 520)), (0, 0.6, hiss(r, 1.1, 500, 4000))),
    "bloater_attack": lambda r: throat(r, 0.7, [(0, 62), (0.7, 45)], burst(0.7), BLOATER, 0.9, 0.5),
    "bloater_hurt": lambda r: mix(
        0.5, (0, 0.8, splash(r, 0.4)),
        (0, 0.7, throat(r, 0.4, [(0, 85), (0.4, 55)], burst(0.4), BLOATER, 0.6, 0.3))),
    "bloater_death": pop,
    "bloater_step_1": wet_step,
    "bloater_step_2": wet_step,
    # Dry clicks from above
    "lurker_call": lambda r: clicking(r, 0.9, 0.16, 0.05),
    "lurker_notice": lambda r: mix(
        0.7, (0, 0.8, clicking(r, 0.5, 0.05, 0.03)),
        (0.1, 0.7, throat(r, 0.5, [(0, 260), (0.5, 430)], burst(0.5), LURKER, 0.7, 0.6))),
    "lurker_special": lambda r: clicking(r, 0.35, 0.035, 0.02),
    "lurker_attack": lambda r: throat(
        r, 0.45, [(0, 420), (0.45, 230)], burst(0.45), LURKER, 0.8, 0.8),
    "lurker_hurt": lambda r: throat(r, 0.3, [(0, 520), (0.3, 300)], burst(0.3), LURKER, 0.6, 0.5),
    "lurker_death": lambda r: mix(
        1.3, (0, 1, throat(r, 1.0, [(0, 480), (1.0, 100)], burst(1.0), LURKER, 0.8, 0.7)),
        (0.6, 0.5, clicking(r, 0.6, 0.05, 0.16))),
    "lurker_step_1": lambda r: light_step(r, 2200),
    "lurker_step_2": lambda r: light_step(r, 2200),
    "lurker_land": lambda r: mix(
        0.6, (0, 1, thud(0.4, 140, 45, 0.05)), (0, 0.6, noise(r, 0.4, 300, 3500) * decay(0.4, 0.04))),
    # A wet hiss with a gurgle under it
    "spitter_call": lambda r: mix(
        1.4, (0, 0.6, throat(r, 1.3, [(0, 95), (1.3, 82)], swell(1.3), SPITTER, 0.7, 1.4)),
        (0.2, 0.4, bubbles(r, 1.0, 7, 300, 800))),
    "spitter_notice": lambda r: throat(
        r, 0.8, [(0, 120), (0.3, 210), (0.8, 130)], burst(0.8), SPITTER, 0.7, 1.2),
    "spitter_special": lambda r: mix(
        0.7, (0, 0.8, bubbles(r, 0.65, 16, 250, 900)),
        (0, 0.6, throat(r, 0.6, [(0, 90), (0.6, 170)], swell(0.6), SPITTER, 0.8, 0.8))),
    "spitter_spit": lambda r: mix(
        0.4, (0, 1, noise(r, 0.25, 700, 7000) * decay(0.25, 0.03, 0.01)),
        (0, 0.5, thud(0.2, 300, 110, 0.03))),
    "spitter_attack": lambda r: throat(
        r, 0.4, [(0, 210), (0.4, 130)], burst(0.4), SPITTER, 0.8, 1.0),
    "spitter_hurt": lambda r: throat(r, 0.3, [(0, 260), (0.3, 160)], burst(0.3), SPITTER, 0.6, 0.8),
    "spitter_death": lambda r: mix(
        1.4, (0, 0.9, throat(r, 1.2, [(0, 230), (1.2, 60)], burst(1.2), SPITTER, 0.8, 1.0)),
        (0.3, 0.5, bubbles(r, 1.0, 12, 250, 800))),
    "spitter_step_1": lambda r: light_step(r, 700),
    "spitter_step_2": lambda r: light_step(r, 700),
    "acid_splash": lambda r: mix(
        0.9, (0, 1, splash(r, 0.5)), (0.05, 0.6, hiss(r, 0.8, 2500, 9000) * decay(0.8, 0.2, 0.05))),
    # So low that it is felt
    "brute_call": lambda r: throat(r, 2.0, [(0, 34), (0.8, 40), (2.0, 30)], swell(2.0), BRUTE, 0.7, 0.5),
    "brute_notice": lambda r: throat(
        r, 1.6, [(0, 42), (0.5, 74), (1.6, 40)], swell(1.6), BRUTE, 1.0, 0.6),
    "brute_special": lambda r: throat(
        r, 1.0, [(0, 45), (0.8, 98), (1.0, 90)], [(0, 0), (0.7, 1), (1.0, 0)], BRUTE, 1.0, 0.7),
    "brute_attack": lambda r: throat(r, 0.7, [(0, 72), (0.7, 42)], burst(0.7), BRUTE, 1.0, 0.6),
    "brute_hurt": lambda r: throat(r, 0.5, [(0, 80), (0.5, 48)], burst(0.5), BRUTE, 0.8, 0.4),
    "brute_death": lambda r: mix(
        2.6, (0, 1, throat(r, 1.9, [(0, 78), (1.9, 26)], burst(1.9), BRUTE, 1.0, 0.7)),
        (1.7, 0.9, heavy_step(r))),
    "brute_step_1": heavy_step,
    "brute_step_2": heavy_step,
    "brute_smash": masonry,
}

INFECTED: dict[str, Recipe] = {f"infected.{name}": recipe for name, recipe in SOUNDS.items()}

INFECTED_LOOPS: dict[str, Recipe] = {
    "infected.gas": lambda r: hiss(r, 4.0, 500, 3800),
    "infected.acid": lambda r: hiss(r, 4.0, 2600, 9500) + 0.8 * filtered(crackle(r, 4.0, 40, 0.002), 1500),
}
