"""Instruments and helpers for the music suites. See also the instruments in music.py."""

from collections.abc import Callable, Iterable

import numpy as np
from synth import (
    RATE, curve, decay, drive, filtered, noise, resonant, struck, sweep, times, tone, unit, wobble,
)

Rng = np.random.Generator
NAMES = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}


def n(name: str) -> int:
    """`Eb3` as semitones from A4, which is what every instrument takes."""
    shift = name.count("#") - name.count("b")
    return NAMES[name[0]] + shift + 12 * (int(name[-1]) - 4)


def notes(text: str) -> tuple[int, ...]:
    return tuple(n(name) for name in text.split())


def chords(*texts: str) -> tuple[tuple[int, ...], ...]:
    return tuple(notes(text) for text in texts)


def hertz(pitch: float) -> float:
    return 440.0 * 2 ** (pitch / 12)


class Score:
    """A loop that parts are written into. What hangs over the end comes back in at the start."""

    def __init__(self, seconds: float) -> None:
        self.seconds = seconds
        self.sound = np.zeros(round(seconds * RATE))
        self._kept: dict = {}

    def add(self, at: float, gain: float, part: np.ndarray) -> None:
        first = round((at % self.seconds) * RATE) % len(self.sound)
        part = gain * part
        while len(part) > 0:
            here = part[: len(self.sound) - first]
            self.sound[first : first + len(here)] += here
            part, first = part[len(here) :], 0

    def once(self, instrument: Callable, *values: object) -> np.ndarray:
        """Renders a note the first time, then repeats it. For drums and fast figures."""
        key = (instrument, *values)
        if key not in self._kept:
            self._kept[key] = instrument(*values)
        return self._kept[key]


def held(seconds: float, rise: float, fall: float) -> np.ndarray:
    return curve(seconds, (0, 0), (rise, 1), (seconds - fall, 0.85), (seconds, 0))


# --- Keys


def keys(pitch: float, seconds: float = 3.5, bite: float = 1.6) -> np.ndarray:
    """An electric piano from a hotel bar: a bell that melts into a hum."""
    t, base = times(seconds), hertz(pitch)
    bell = bite * decay(seconds, 0.18, 0.001) * np.sin(2 * np.pi * base * 2 * t)
    body = np.sin(2 * np.pi * base * t + bell) * decay(seconds, 0.75, 0.004)
    tine = 0.12 * np.sin(2 * np.pi * base * 7.02 * t) * decay(seconds, 0.06, 0.001)
    return (body + tine) * (1 + 0.18 * np.sin(2 * np.pi * 4.3 * t)) * curve(seconds, (0, 1), (seconds - 0.1, 1), (seconds, 0))


def reed(rng: Rng, pitch: float, seconds: float, bright: float = 1700) -> np.ndarray:
    """A harmonium with a leak: two reeds that beat against each other."""
    t, base, result = times(seconds), hertz(pitch), 0.0
    for detune, gain in ((1.0, 1.0), (1.0035, 0.7), (2.002, 0.3)):
        for partial in range(1, 9):
            result = result + gain / partial**1.1 * np.sin(2 * np.pi * base * detune * partial * t + partial)
    bellows = 1 + 0.12 * wobble(rng, seconds, 2.5)
    return unit(filtered(result, 0, bright) * bellows) * held(seconds, 0.35, 0.5)


def glass(pitch: float, seconds: float = 5.0) -> np.ndarray:
    return struck(seconds, hertz(pitch), [1, 2.76, 5.4], 1.1, 1.5) * curve(seconds, (0, 0), (0.02, 1), (seconds, 0))


# --- Strings and wind


def picked(pitch: float, seconds: float = 1.8, bright: float = 0.75) -> np.ndarray:
    """A banjo or a gut string: every partial dies faster than the one below it."""
    t, base, result = times(seconds), hertz(pitch), 0.0
    for partial in range(1, 15):
        if base * partial < 9000:
            shape = np.sin(np.pi * partial * 0.18) * bright**partial
            result = result + shape * np.sin(2 * np.pi * base * partial * (1 + 0.0002 * partial**2) * t) * 0.5 ** (t * (1.6 + partial * 1.3))
    return unit(result) * curve(seconds, (0, 0), (0.002, 1), (seconds - 0.05, 1), (seconds, 0))


def bass(pitch: float, seconds: float = 1.4) -> np.ndarray:
    """A double bass, played with the thumb."""
    return filtered(picked(pitch, seconds, 0.6), 0, 900) + 0.5 * np.sin(2 * np.pi * hertz(pitch) * times(seconds)) * decay(seconds, 0.3, 0.01)


def fiddle(rng: Rng, pitch: float, seconds: float, slide: float = -1.0, bright: float = 2600) -> np.ndarray:
    """Slides into the note, as an old player would."""
    t = times(seconds)
    path = pitch + slide * np.exp(-t / 0.07) + 0.16 * np.clip((t - 0.35) / 0.8, 0, 1) * np.sin(2 * np.pi * 5.4 * t)
    string = tone(440 * 2 ** (path / 12) * (1 + 0.0015 * wobble(rng, seconds, 4)), "saw")
    box = resonant(string, [(290, 90, 0.9), (520, 140, 1.0), (1150, 300, 0.6), (2500, 700, 0.35)])
    return unit(filtered(box + 0.012 * noise(rng, seconds, 1500, 5000), 180, bright)) * held(seconds, min(0.12, seconds / 4), min(0.35, seconds / 2))


def muted(rng: Rng, pitch: float, seconds: float) -> np.ndarray:
    """A trumpet with a mute, two streets away."""
    t = times(seconds)
    path = pitch - 0.7 * np.exp(-t / 0.05) + 0.13 * np.clip((t - 0.5) / 0.7, 0, 1) * np.sin(2 * np.pi * 5 * t)
    lips = tone(440 * 2 ** (path / 12), "saw")
    voice = resonant(lips, [(hertz(pitch), 160, 0.7), (1250, 420, 1.0), (2300, 600, 0.35)])
    return unit(voice + 0.02 * noise(rng, seconds, 900, 4000)) * held(seconds, 0.07, min(0.5, seconds / 2))


def brass(pitch: float, seconds: float, bright: float = 1000, amount: float = 2.0) -> np.ndarray:
    count = round(seconds * RATE)
    horns = sum(tone(np.full(count, hertz(pitch + detune)), "saw") for detune in (-0.08, 0.0, 0.09))
    return drive(filtered(horns, 45, bright), amount) * held(seconds, min(0.06, seconds / 4), min(0.3, seconds / 2))


def foghorn(rng: Rng, pitch: float, seconds: float = 6.0) -> np.ndarray:
    path = pitch - 0.8 + 0.8 * np.clip(times(seconds) / 0.5, 0, 1)
    horn = sum(tone(440 * 2 ** ((path + step) / 12), "saw") for step in (0, 0.1, 12.05))
    return unit(filtered(horn + 0.2 * noise(rng, seconds, 60, 600), 40, 480)) * held(seconds, 0.6, 1.8)


def crowd(rng: Rng, pitch: float, seconds: float, vowel: str = "o") -> np.ndarray:
    """A choir of people who were not a choir a year ago."""
    mouths = {"o": [(430, 110, 1.0), (820, 130, 0.5), (2500, 300, 0.06)], "a": [(720, 140, 1.0), (1120, 170, 0.6), (2600, 350, 0.12)]}
    voices = sum(
        tone(hertz(pitch + detune) * (1 + 0.005 * wobble(rng, seconds, 4)), "saw") for detune in (-0.2, -0.09, 0.03, 0.12, 0.21)
    )
    return unit(resonant(voices, mouths[vowel])) * held(seconds, seconds * 0.25, seconds * 0.35)


# --- Machines


def pulse(pitch: float, seconds: float = 0.24, bright: float = 900) -> np.ndarray:
    """One step of a sequencer."""
    count = round(seconds * RATE)
    wave = tone(np.full(count, hertz(pitch)), "square") + 0.7 * tone(np.full(count, hertz(pitch + 0.07)), "saw")
    return unit(filtered(wave, 30, bright)) * decay(seconds, seconds * 0.28, 0.003) * curve(seconds, (0, 1), (seconds * 0.9, 1), (seconds, 0))


def beep(pitch: float, seconds: float) -> np.ndarray:
    return np.sin(2 * np.pi * hertz(pitch) * times(seconds)) * held(seconds, 0.004, 0.006)


def siren(low: float, high: float, seconds: float) -> np.ndarray:
    path = curve(seconds, (0, low), (seconds * 0.45, high), (seconds * 0.6, high), (seconds, low))
    return filtered(tone(440 * 2 ** (path / 12), "saw"), 200, 1500) * curve(seconds, (0, 0), (seconds * 0.4, 1), (seconds, 0))


# --- Drums


def kick(low: float = 45, half: float = 0.09) -> np.ndarray:
    return unit(sweep(0.6, low * 3.2, low) * decay(0.6, half) + 0.15 * sweep(0.6, 2500, 200) * decay(0.6, 0.004))


def snare(rng: Rng, body: float = 185, half: float = 0.05) -> np.ndarray:
    return unit(0.6 * sweep(0.4, body * 1.4, body) * decay(0.4, 0.035) + noise(rng, 0.4, 900, 8500) * decay(0.4, half))


def hat(rng: Rng, half: float = 0.012) -> np.ndarray:
    return noise(rng, 0.25, 6000) * decay(0.25, half)


def tom(rng: Rng, low: float, half: float = 0.12) -> np.ndarray:
    return unit(sweep(0.8, low * 1.9, low) * decay(0.8, half) + 0.2 * noise(rng, 0.8, 200, 2500) * decay(0.8, 0.015))


def anvil(pitch: float, half: float = 0.12) -> np.ndarray:
    return struck(1.4, pitch, [1, 1.47, 2.09, 2.56, 3.93, 5.1], half, 0.5)


def steam(rng: Rng, seconds: float = 0.9) -> np.ndarray:
    return noise(rng, seconds, 1800, 9000) * curve(seconds, (0, 0), (0.05, 1), (seconds * 0.5, 0.4), (seconds, 0))


# --- Beds


def swells(rng: Rng, seconds: float, low: float, high: float, turns: int) -> np.ndarray:
    """Air that comes and goes a whole number of times in the loop."""
    return noise(rng, seconds, low, high) * (0.5 - 0.5 * np.cos(2 * np.pi * turns * times(seconds) / seconds)) ** 1.5


def cluster(pitches: Iterable[float], seconds: float) -> np.ndarray:
    """Notes too close to each other, each with its own slow breath."""
    t, result = times(seconds), np.zeros(round(seconds * RATE))
    for index, pitch in enumerate(pitches):
        whole = round(hertz(pitch) * seconds) / seconds
        result += np.sin(2 * np.pi * whole * t) * (0.5 - 0.5 * np.cos(2 * np.pi * (index + 2) * t / seconds + index)) ** 2
    return unit(result)
