"""The generated music suites. A suite has four layers of equal length that fit on each other."""

import numpy as np
from synth import (
    RATE, crackle, curve, decay, drive, filtered, mix_loop, noise, space, struck, sweep, times,
    tone, unit, wobble,
)

Rng = np.random.Generator

BEAT = 0.5
SECONDS = 32.0
LAYERS = ("explore", "tension", "chase", "siege")


def note(semitones_from_a4: float) -> float:
    return 440.0 * 2 ** (semitones_from_a4 / 12)


# D minor, eight seconds for each chord: Dm, Bb, Gm, A without its third.
CHORDS = ((-31, -19, -16, -12), (-35, -23, -19, -16), (-26, -14, -11, -7), (-24, -12, -5, -12))


def pad(rng: Rng, pitches: tuple[int, ...], seconds: float, bright: float) -> np.ndarray:
    result = np.zeros(round(seconds * RATE))
    for pitch in pitches:
        for detune in (-0.07, 0.0, 0.06):
            hertz = note(pitch + detune) * (1 + 0.002 * wobble(rng, seconds, 0.8))
            result += tone(hertz, "saw")
    edge = curve(seconds, (0, 0), (seconds * 0.35, 1), (seconds * 0.6, 1), (seconds, 0))
    return unit(filtered(result, 50, bright)) * edge


def explore(rng: Rng) -> np.ndarray:
    parts = [(i * 8.0, 0.55, pad(rng, chord, 11.0, 480)) for i, chord in enumerate(CHORDS)]
    melody = ((1, 5), (5, 3), (7, 0), (13, 1), (17, -2), (21, -4), (25, -5), (27.5, 0))
    for start, pitch in melody:
        pluck = struck(4.0, note(pitch), [1, 2.0, 3.01, 4.03], 0.55, 1.2)
        parts.append((start, 0.3, filtered(pluck, 0, 2200)))
    return space(rng, mix_loop(SECONDS, *parts), 1.1, 0.45)


def tension(rng: Rng) -> np.ndarray:
    t = times(SECONDS)
    cluster = np.zeros(len(t))
    for index, pitch in enumerate((0, 1, 6, 7)):
        # Whole turns over the loop keep the seam closed.
        hertz = round(note(pitch) * SECONDS) / SECONDS
        swell = 0.5 - 0.5 * np.cos(2 * np.pi * (index + 1) * t / SECONDS + index)
        cluster += np.sin(2 * np.pi * hertz * t) * swell**2
    parts = []
    for beat in range(0, 64, 2):
        parts.append((beat * BEAT, 0.8, sweep(0.5, 62, 40) * decay(0.5, 0.09, 0.01)))
        if beat % 8 == 6:
            parts.append((beat * BEAT + 0.25, 0.12, struck(0.4, 1900, [1, 1.7], 0.03)))
    return space(rng, 0.09 * cluster + mix_loop(SECONDS, *parts), 0.8, 0.35)


def drum(rng: Rng, low: float, half: float) -> np.ndarray:
    skin = sweep(0.6, low * 2.4, low) * decay(0.6, half)
    return unit(skin + 0.25 * noise(rng, 0.6, 300, 3500) * decay(0.6, 0.012))


def chase(rng: Rng) -> np.ndarray:
    parts = []
    roots = (-31, -35, -26, -24)
    figure = (0, 0, 12, 0, 1, 0, 12, 3)
    for eighth in range(128):
        start = eighth * BEAT / 2
        root = roots[eighth // 32]
        bass = tone(np.full(round(0.2 * RATE), note(root + figure[eighth % 8])), "saw")
        parts.append((start, 0.4, filtered(bass, 40, 700) * decay(0.2, 0.06, 0.004)))
        if eighth % 8 in (0, 3, 6):
            parts.append((start, 0.9, drum(rng, 48, 0.06)))
        if eighth % 8 == 4:
            parts.append((start, 0.55, drum(rng, 105, 0.045)))
        shaker = noise(rng, 0.06, 5000) * decay(0.06, 0.012)
        parts.append((start, 0.12 if eighth % 2 else 0.05, shaker))
    return space(rng, drive(mix_loop(SECONDS, *parts), 1.6), 0.3, 0.15)


def siege(rng: Rng) -> np.ndarray:
    parts = []
    for bar in range(16):
        start = bar * 4 * BEAT
        parts.append((start, 1.0, drum(rng, 36, 0.16)))
        for offset in (1.5, 1.75) if bar % 2 else (1.0,):
            parts.append((start + offset, 0.6, drum(rng, 62, 0.09)))
        if bar % 4 == 3:
            clang = struck(3.0, 233, [1, 1.51, 2.32, 3.17, 4.61], 0.45)
            parts.append((start + 1.0, 0.22, clang))
    for index, pitch in enumerate((-31, -30, -31, -24)):
        horn = pad(rng, (pitch, pitch + 7), 9.0, 650)
        parts.append((index * 8.0, 0.5, drive(horn, 2.5)))
    embers = 0.05 * crackle(rng, SECONDS, 6, 0.003)
    return space(rng, mix_loop(SECONDS, *parts) + embers, 0.9, 0.3)


RECIPES = {"explore": explore, "tension": tension, "chase": chase, "siege": siege}
SUITES = ("millrace",)
