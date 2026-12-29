"""The generated music suites. A suite has four layers of equal length that fit on each other.

The Millrace suite is 96 seconds in D minor at 120 beats a minute: twelve chords of eight seconds,
in three parts. The second part thins out and the third is the fullest, in every layer at once, so
that a layer can fade in at any moment and still belong to what is playing.
"""

import numpy as np
from synth import (
    RATE, crackle, curve, decay, drive, filtered, mix_loop, noise, resonant, space, struck, sweep, times,
    tone, unit, wobble,
)

Rng = np.random.Generator

BEAT = 0.5
SECONDS = 96.0
CHORD = 8.0
LAYERS = ("explore", "tension", "chase", "siege")


def note(semitones_from_a4: float) -> float:
    return 440.0 * 2 ** (semitones_from_a4 / 12)


# Dm Bb Gm A, then Dm F C Gm, then Bb Gm Eb A. A never has its third, so it stays open.
CHORDS = (
    (-31, -19, -16, -12), (-35, -23, -19, -16), (-26, -14, -11, -7), (-24, -12, -5, -12),
    (-31, -19, -12, -7), (-28, -16, -12, -9), (-33, -21, -17, -14), (-26, -14, -11, -2),
    (-35, -23, -19, -11), (-26, -14, -11, -7), (-30, -18, -14, -11), (-24, -12, -5, -17),
)
ROOTS = tuple(chord[0] for chord in CHORDS)


def pad(rng: Rng, pitches: tuple[int, ...], seconds: float, bright: float) -> np.ndarray:
    result = np.zeros(round(seconds * RATE))
    for pitch in pitches:
        for detune in (-0.07, 0.0, 0.06):
            hertz = note(pitch + detune) * (1 + 0.002 * wobble(rng, seconds, 0.8))
            result += tone(hertz, "saw")
    edge = curve(seconds, (0, 0), (seconds * 0.35, 1), (seconds * 0.6, 1), (seconds, 0))
    return unit(filtered(result, 50, bright)) * edge


def bowed(rng: Rng, pitch: float, seconds: float, bright: float = 1500) -> np.ndarray:
    """A lone string player. The vibrato comes in late, as a tired hand would do it."""
    t = times(seconds)
    late = np.clip((t - 0.7) / 1.5, 0, 1)
    hertz = note(pitch) * (1 + 0.006 * late * np.sin(2 * np.pi * 5.1 * t))
    hertz *= 1 + 0.0015 * wobble(rng, seconds, 3)
    string = tone(hertz, "saw") + 0.25 * noise(rng, seconds, 1500, 4000)
    edge = curve(seconds, (0, 0), (0.5, 0.8), (seconds * 0.6, 1), (seconds, 0))
    return unit(filtered(string, note(pitch) * 0.8, bright)) * edge


def pluck(pitch: float, seconds: float = 4.0) -> np.ndarray:
    """An upright piano that nobody has tuned since it began."""
    left = struck(seconds, note(pitch), [1, 2.0, 3.01, 4.03, 5.08], 0.6, 1.2)
    right = struck(seconds, note(pitch + 0.13), [1, 2.01, 3.0], 0.5, 1.2)
    return filtered(unit(left + 0.6 * right), 0, 2400)


def explore(rng: Rng) -> np.ndarray:
    parts = []
    for index, chord in enumerate(CHORDS):
        thin = 0.38 if 4 <= index < 8 else 0.55
        parts.append((index * CHORD, thin, pad(rng, chord, 11.0, 420 if thin < 0.5 else 500)))
    piano = (
        (1, 5), (5, 3), (7, 0), (13, 1), (17, -2), (21, -4), (25, -5), (27.5, 0),
        (33, 5), (34, 8), (38, 7), (45, 3), (49, 3), (53, 0), (59, -2),
        (65, 5), (67, 6), (69, 5), (71, 1), (75, -2), (79, -4), (81, 6), (85, 3), (89, 0), (92, -5),
    )
    for start, pitch in piano:
        parts.append((start, 0.30, pluck(pitch)))
        if start >= 64:
            parts.append((start + 0.75, 0.10, pluck(pitch - 12)))
    strings = (
        (32, 7, -7), (39, 5, -4), (47, 7, -5), (55, 6, -2), (61.5, 4, -7),
        (72, 6, -2), (80, 6, -6), (87, 8, -5),
    )
    for start, seconds, pitch in strings:
        parts.append((start, 0.17, bowed(rng, pitch, seconds)))
    return space(rng, mix_loop(SECONDS, *parts), 1.2, 0.45)


def tension(rng: Rng) -> np.ndarray:
    t = times(SECONDS)
    cluster = np.zeros(len(t))
    for index, pitch in enumerate((0, 1, 6, 7)):
        # Whole turns over the loop keep the seam closed.
        hertz = round(note(pitch) * SECONDS) / SECONDS
        swell = 0.5 - 0.5 * np.cos(2 * np.pi * (index + 3) * t / SECONDS + index)
        cluster += np.sin(2 * np.pi * hertz * t) * swell**2
    parts = []
    for beat in range(0, 192, 2):
        middle = 64 <= beat < 128
        thud = sweep(0.5, 62, 40) * decay(0.5, 0.09, 0.01)
        parts.append((beat * BEAT, 0.5 if middle else 0.8, thud))
        if beat >= 128:
            parts.append((beat * BEAT + 0.28, 0.45, thud))
        if beat % 8 == 6:
            parts.append((beat * BEAT + 0.25, 0.12, struck(0.4, 1900, [1, 1.7], 0.03)))
    for tick in range(64, 128):
        # A clock in an empty house, slightly uneven like the real thing.
        high = 3100 if tick % 2 else 2600
        parts.append((tick * BEAT + 0.012 * (tick % 2), 0.10, struck(0.15, high, [1, 1.53], 0.012)))
    for start, pitch in ((13, -19), (29, -18), (46, -12), (61, -18), (76, -7), (92, -6)):
        # Played backwards, so that it grows and then is not there.
        scrape = struck(4.0, note(pitch), [1, 1.41, 2.09, 2.83, 3.9], 0.9)[::-1]
        parts.append((start - 4.0, 0.16, filtered(scrape, 150, 3000)))
    for start, pitch in ((22, 1), (54, 6), (70, 1), (86, 13)):
        parts.append((start, 0.07, bowed(rng, pitch, 5.0, 3200)))
    return space(rng, 0.09 * cluster + mix_loop(SECONDS, *parts), 0.9, 0.35)


def drum(rng: Rng, low: float, half: float) -> np.ndarray:
    skin = sweep(0.6, low * 2.4, low) * decay(0.6, half)
    return unit(skin + 0.25 * noise(rng, 0.6, 300, 3500) * decay(0.6, 0.012))


def stab(rng: Rng, root: int, seconds: float = 0.7) -> np.ndarray:
    """Low brass, cut short."""
    brass = sum(tone(np.full(round(seconds * RATE), note(root + step)), "saw") for step in (0, 7, 12))
    bite = curve(seconds, (0, 0), (0.03, 1), (0.2, 0.7), (seconds, 0))
    return drive(filtered(brass, 60, 1100), 2.2) * bite


def chase(rng: Rng) -> np.ndarray:
    parts = []
    figures = ((0, 0, 12, 0, 1, 0, 12, 3), (0, 12, 0, 7, 0, 12, 1, 0), (0, 0, 12, 1, 3, 1, 12, 7))
    kicks = ((0, 3, 6), (0, 5), (0, 2, 3, 6))
    big, small, tom = drum(rng, 48, 0.06), drum(rng, 105, 0.045), drum(rng, 78, 0.07)
    for eighth in range(384):
        start, step = eighth * BEAT / 2, eighth % 8
        part, bar = eighth // 128, eighth // 8
        root = ROOTS[eighth // 32]
        pitch = note(root + figures[part][step])
        bass = filtered(tone(np.full(round(0.2 * RATE), pitch), "saw"), 40, 700)
        parts.append((start, 0.4, bass * decay(0.2, 0.06, 0.004)))
        if step in kicks[part]:
            parts.append((start, 0.9, big))
        if step == 4:
            parts.append((start, 0.55, small))
        if bar % 4 == 3 and step >= 4:
            # A fill leads into every new chord.
            parts.append((start, 0.45, tom))
            parts.append((start + BEAT / 4, 0.3, tom))
        shaker = noise(rng, 0.06, 5000) * decay(0.06, 0.012)
        parts.append((start, 0.12 if eighth % 2 else 0.05, shaker))
        if part == 2:
            parts.append((start + BEAT / 4, 0.05, shaker))
        if part and bar % 2 == 0 and step in (0, 3):
            parts.append((start, 0.3, stab(rng, root + 12)))
    for index in (5, 7, 8, 9, 10, 11):
        for eighth in range(0, 32, 2):
            # Strings saw at the top of the chord.
            top = CHORDS[index][3] + 12 + (eighth % 8 == 6)
            short = bowed(rng, top, 0.6, 2600) * decay(0.6, 0.09, 0.01)
            parts.append((index * CHORD + eighth * BEAT / 2, 0.22, unit(short)))
    return space(rng, drive(mix_loop(SECONDS, *parts), 1.6), 0.3, 0.15)


def voices(rng: Rng, pitch: int, seconds: float) -> np.ndarray:
    """People humming behind a wall, or something that has learned to."""
    crowd = np.zeros(round(seconds * RATE))
    for detune in (-0.16, -0.05, 0.04, 0.17):
        hertz = note(pitch + detune) * (1 + 0.006 * wobble(rng, seconds, 4))
        crowd += tone(hertz, "saw")
    throat = resonant(crowd, [(420, 120, 1.0), (760, 140, 0.45), (2500, 300, 0.06)])
    return unit(throat) * curve(seconds, (0, 0), (seconds * 0.4, 1), (seconds * 0.7, 1), (seconds, 0))


def siege(rng: Rng) -> np.ndarray:
    parts = []
    big, second = drum(rng, 36, 0.16), drum(rng, 62, 0.09)
    for bar in range(48):
        start, part = bar * 4 * BEAT, bar // 16
        parts.append((start, 1.0, big))
        offsets = (1.5, 1.75) if bar % 2 else (1.0,)
        for offset in offsets if part < 2 else (0.75, 1.0, 1.5, 1.75):
            parts.append((start + offset, 0.6, second))
        if bar % 4 == 3:
            clang = struck(3.0, 233, [1, 1.51, 2.32, 3.17, 4.61], 0.45)
            parts.append((start + 1.0, 0.22, clang))
    for index, root in enumerate(ROOTS):
        if index in (4, 5, 6, 7):
            parts.append((index * CHORD, 0.62, voices(rng, root + 12, 9.5)))
            parts.append((index * CHORD + 2, 0.34, voices(rng, root + 19, 7.5)))
        else:
            parts.append((index * CHORD, 0.5, drive(pad(rng, (root, root + 7), 9.0, 650), 2.5)))
        if index >= 8:
            parts.append((index * CHORD, 0.3, voices(rng, root + 24, 9.5)))
            parts.append((index * CHORD + 6, 0.35, stab(rng, root + 12, 1.4)))
    for start in (30, 62, 94):
        # A far siren that never gets to the end of its cry.
        siren = sweep(5.0, 311, 466, "saw") * curve(5.0, (0, 0), (2.5, 1), (5.0, 0))
        parts.append((start - 5.0, 0.07, filtered(siren, 250, 1400)))
    embers = 0.05 * crackle(rng, SECONDS, 6, 0.003)
    return space(rng, mix_loop(SECONDS, *parts) + embers, 0.9, 0.3)


RECIPES = {"explore": explore, "tension": tension, "chase": chase, "siege": siege}
SUITES = ("millrace",)
