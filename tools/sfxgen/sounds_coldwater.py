"""The voices of Coldwater Valley: the Caller, the Cantor and the Deep Choir."""

from collections.abc import Callable

import numpy as np
from sounds_infected import burst, light_step, swell, throat, thud
from synth import RATE, curve, decay, mix, noise, resonant, times, tone, unit, wobble

Rng = np.random.Generator
Recipe = Callable[[Rng], np.ndarray]

# The open mouth of a person, for speech without words.
VOWELS = {
    "a": [(730, 130, 1.0), (1090, 160, 0.6), (2440, 300, 0.25)],
    "e": [(530, 110, 1.0), (1840, 220, 0.5), (2480, 300, 0.3)],
    "i": [(300, 90, 1.0), (2250, 260, 0.45), (3000, 350, 0.3)],
    "o": [(570, 110, 1.0), (840, 130, 0.7), (2410, 300, 0.15)],
}
CALLER = [(560, 140, 1.0), (1500, 260, 0.7), (2900, 500, 0.4)]
CANTOR = [(260, 70, 1.0), (640, 110, 0.7), (1180, 200, 0.35)]


def syllable(rng: Rng, seconds: float, pitch: float, vowel: str) -> np.ndarray:
    hertz = curve(seconds, (0, pitch * 1.06), (seconds * 0.4, pitch), (seconds, pitch * 0.86))
    buzz = tone(hertz * (1 + 0.015 * wobble(rng, seconds, 6)), "saw")
    breath = 0.18 * noise(rng, seconds, 600, 7000)
    loud = curve(seconds, (0, 0), (seconds * 0.18, 1), (seconds * 0.65, 0.8), (seconds, 0))
    return resonant(unit(buzz) + breath, VOWELS[vowel]) * loud


def plea(rng: Rng) -> np.ndarray:
    """Somebody who calls from far off, with the last word said a little too long."""
    parts, start = [], 0.0
    for vowel, seconds, pitch in (("e", 0.2, 212), ("o", 0.34, 236), ("a", 0.16, 205), ("i", 0.24, 226),
                                  ("e", 0.18, 198), ("i", 0.75, 188)):
        parts.append((start, 0.9, unit(syllable(rng, seconds, pitch, vowel))))
        start += seconds * 0.88 + (0.22 if vowel == "o" else 0.03)
    return mix(start + 0.3, *parts)


def two(rng: Rng, seconds: float, pitch: list, loud: list, rough: float) -> np.ndarray:
    """The borrowed voice with its own under it."""
    high = [(at, hertz * 1.98) for at, hertz in pitch]
    return mix(seconds + 0.05, (0, 1.0, throat(rng, seconds, pitch, loud, CALLER, rough, 0.6)),
               (0.02, 0.5, throat(rng, seconds, high, loud, VOWELS["a"], 0.1, 0.2)))


def choir(rng: Rng, seconds: float, hertz: float, loud: list) -> np.ndarray:
    """Three pipes of one chest, slightly apart."""
    parts = []
    for ratio, gain in ((1.0, 1.0), (1.503, 0.6), (2.006, 0.45)):
        path = curve(seconds, (0, hertz * ratio * 0.97), (seconds * 0.25, hertz * ratio), (seconds, hertz * ratio))
        parts.append((0, gain, tone(path * (1 + 0.006 * wobble(rng, seconds, 5)), "saw")))
    air = 0.25 * noise(rng, seconds, 200, 3000)
    return resonant(mix(seconds, *parts) + air, CANTOR) * curve(seconds, *loud)


def hum(rng: Rng) -> np.ndarray:
    """Every wave and every beat fits the length, so that it loops."""
    seconds = 6.0
    at = times(seconds)
    total = np.zeros_like(at)
    for hertz, gain, beat in ((98.0, 1.0, 1), (98.5, 0.8, 2), (147.0, 0.7, 3), (196.5, 0.5, 2), (294.0, 0.25, 5)):
        swelling = 0.8 + 0.2 * np.sin(2 * np.pi * beat * at / seconds + hertz)
        for partial in range(1, 5):
            total += gain / partial**1.4 * np.sin(2 * np.pi * hertz * partial * at) * swelling
    breath = np.fft.irfft(np.fft.rfft(rng.standard_normal(len(at)))
                          * (np.abs(np.fft.rfftfreq(len(at), 1 / RATE) - 420) < 260), len(at))
    return unit(total) + 0.08 * unit(breath)


def many(rng: Rng, seconds: float, pitch: list, loud: list, rough: float) -> np.ndarray:
    """Five throats that try to be one."""
    parts = []
    for index, ratio in enumerate((0.5, 1.0, 1.26, 1.5, 2.01)):
        path = [(at, hertz * ratio * (1 + 0.01 * index)) for at, hertz in pitch]
        voice = CANTOR if ratio < 1.2 else VOWELS["o"]
        parts.append((0.03 * index, 1.0 - 0.13 * index, throat(rng, seconds, path, loud, voice, rough, 0.5)))
    return mix(seconds + 0.15, *parts)


def song(rng: Rng) -> np.ndarray:
    """A slow chord of many, with whole waves and beats in its length, so that it loops."""
    seconds = 8.0
    at = times(seconds)
    total = np.zeros_like(at)
    chord = ((55.0, 1.0, 1), (82.5, 0.8, 2), (110.25, 0.8, 1), (130.75, 0.6, 3), (165.0, 0.5, 2), (261.5, 0.22, 5))
    for hertz, gain, beat in chord:
        swelling = 0.7 + 0.3 * np.sin(2 * np.pi * beat * at / seconds + hertz)
        for partial in range(1, 6):
            total += gain / partial**1.3 * np.sin(2 * np.pi * hertz * partial * at + hertz) * swelling
    breath = np.fft.irfft(np.fft.rfft(rng.standard_normal(len(at)))
                          * (np.abs(np.fft.rfftfreq(len(at), 1 / RATE) - 500) < 300), len(at))
    return unit(total) + 0.07 * unit(breath)


def mine_horn(rng: Rng) -> np.ndarray:
    """A compressed-air horn that has not been serviced for a year."""
    seconds = 2.6
    loud = curve(seconds, (0, 0), (0.12, 1), (2.0, 0.9), (seconds, 0))
    parts = []
    for hertz, gain in ((116.0, 1.0), (146.0, 0.8), (174.5, 0.6)):
        path = curve(seconds, (0, hertz * 0.8), (0.2, hertz), (2.0, hertz), (seconds, hertz * 0.72))
        parts.append((0, gain, np.tanh(2.2 * tone(path * (1 + 0.004 * wobble(rng, seconds, 9)), "saw"))))
    return mix(seconds, *parts) * loud + 0.15 * noise(rng, seconds, 400, 5000) * loud


COLDWATER: dict[str, Recipe] = {
    "coldwater.mine_horn": mine_horn,
    "infected.deep_choir_call": lambda r: many(r, 2.2, [(0, 92), (1.1, 98), (2.2, 87)], swell(2.2), 0.2),
    "infected.deep_choir_notice": lambda r: many(r, 1.4, [(0, 98), (0.4, 147), (1.4, 92)], burst(1.4), 0.4),
    "infected.deep_choir_special": lambda r: mix(
        1.6, (0, 1, noise(r, 1.4, 200, 3000) * curve(1.4, (0, 0), (1.2, 1), (1.4, 0))),
        (0.3, 0.9, many(r, 1.1, [(0, 73), (1.1, 165)], [(0, 0), (1.0, 1), (1.1, 0)], 0.3))),
    "infected.deep_choir_attack": lambda r: many(r, 0.7, [(0, 130), (0.7, 70)], burst(0.7), 0.8),
    "infected.deep_choir_hurt": lambda r: many(r, 0.5, [(0, 175), (0.5, 110)], burst(0.5), 0.6),
    "infected.deep_choir_broken": lambda r: many(r, 1.8, [(0, 220), (0.3, 185), (1.8, 60)], burst(1.8), 0.9),
    "infected.deep_choir_voices": lambda r: many(r, 1.7, [(0, 110), (0.8, 196), (1.7, 165)], swell(1.7), 0.5),
    "infected.deep_choir_death": lambda r: mix(
        3.6, (0, 1, many(r, 3.2, [(0, 196), (1.0, 131), (3.2, 41)], burst(3.2), 0.6)),
        (0.4, 0.8, thud(0.6, 70, 34, 0.12))),
    "infected.caller_call": plea,
    "infected.caller_notice": lambda r: two(r, 0.8, [(0, 190), (0.3, 260), (0.8, 110)], burst(0.8), 0.6),
    "infected.caller_special": lambda r: two(r, 0.5, [(0, 170), (0.5, 330)], burst(0.5), 0.9),
    "infected.caller_attack": lambda r: two(r, 0.4, [(0, 240), (0.4, 130)], burst(0.4), 0.8),
    "infected.caller_hurt": lambda r: two(r, 0.35, [(0, 300), (0.35, 180)], burst(0.35), 0.4),
    "infected.caller_death": lambda r: two(r, 1.6, [(0, 280), (0.5, 210), (1.6, 60)], burst(1.6), 0.7),
    "infected.caller_step_1": lambda r: light_step(r, 900),
    "infected.caller_step_2": lambda r: light_step(r, 900),
    "infected.cantor_call": lambda r: choir(r, 2.0, 98, swell(2.0)),
    "infected.cantor_notice": lambda r: choir(r, 1.0, 131, burst(1.0)),
    "infected.cantor_special": lambda r: mix(
        1.3, (0, 1, noise(r, 1.2, 250, 2600) * curve(1.2, (0, 0), (1.0, 1), (1.2, 0))),
        (0.5, 0.6, choir(r, 0.75, 92, [(0, 0), (0.65, 1), (0.75, 0)]))),
    "infected.cantor_attack": lambda r: throat(r, 0.4, [(0, 150), (0.4, 95)], burst(0.4), CANTOR, 0.8, 0.8),
    "infected.cantor_hurt": lambda r: choir(r, 0.4, 175, burst(0.4)),
    "infected.cantor_death": lambda r: mix(
        2.2, (0, 1, choir(r, 2.0, 82, burst(2.0))),
        (0.2, 0.7, throat(r, 1.7, [(0, 140), (1.7, 38)], burst(1.7), CANTOR, 0.8, 1.0))),
    "infected.cantor_step_1": lambda r: mix(
        0.35, (0, 0.8, light_step(r, 500)), (0, 0.6, thud(0.25, 100, 50, 0.03))),
    "infected.cantor_step_2": lambda r: mix(
        0.35, (0, 0.8, noise(r, 0.25, 300, 2500) * decay(0.25, 0.03)), (0, 0.6, thud(0.25, 105, 52, 0.03))),
}

COLDWATER_LOOPS: dict[str, Recipe] = {"infected.cantor_hum": hum, "infected.deep_choir_song": song}
