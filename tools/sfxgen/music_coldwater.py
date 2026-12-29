"""Coldwater Valley: a hymn that everybody knows, and what has been singing it lately.

96 seconds in D Dorian, in three-four time at 90 beats a minute: twelve chords of four bars.
Harmonium, fiddle and banjo by day. The Choir takes the tune over once it is dark.
"""

import numpy as np
from band import (
    Rng, Score, anvil, chords, cluster, crowd, fiddle, kick, n, picked, reed, swells, tom,
)
from synth import crackle, drive, filtered, noise, decay, struck
from wide import hall

SECONDS = 96.0
BEAT = 2.0 / 3.0
BAR = 3 * BEAT
CHORD = 4 * BAR
CHORDS = chords(
    "D2 A2 F3 A3", "G2 B2 D3 G3", "D2 A2 F3 D4", "A2 E3 C3 A3",
    "F2 C3 F3 A3", "C2 G2 E3 C4", "G2 D3 B2 G3", "A2 E3 A3 C4",
    "D2 A2 F3 D4", "F2 C3 A3 F4", "G2 D3 B3 G4", "D2 A2 E3 A3",
)
# The hymn: start and length in beats, from the start of the loop.
HYMN = (
    (0, 2, "D4"), (2, 1, "F4"), (3, 2, "G4"), (5, 1, "F4"), (6, 5, "D4"), (12, 2, "G4"), (14, 1, "A4"), (15, 2, "B4"), (17, 1, "A4"), (18, 5, "G4"),
    (24, 2, "A4"), (26, 1, "F4"), (27, 2, "D4"), (29, 1, "E4"), (30, 5, "F4"), (36, 2, "E4"), (38, 1, "D4"), (39, 8, "C4"),
    (48, 2, "F4"), (50, 1, "G4"), (51, 2, "A4"), (53, 1, "C5"), (54, 5, "A4"), (60, 2, "G4"), (62, 1, "E4"), (63, 8, "C4"),
    (72, 2, "B4"), (74, 1, "A4"), (75, 2, "G4"), (77, 1, "D4"), (78, 5, "G4"), (84, 2, "A4"), (86, 1, "G4"), (87, 8, "E4"),
    (96, 2, "D5"), (98, 1, "C5"), (99, 2, "A4"), (101, 1, "F4"), (102, 5, "D4"), (108, 2, "F4"), (110, 1, "A4"), (111, 8, "C5"),
    (120, 2, "B4"), (122, 1, "G4"), (123, 2, "D4"), (125, 1, "F4"), (126, 5, "G4"), (132, 2, "F4"), (134, 1, "E4"), (135, 8, "D4"),
)


def explore(rng: Rng) -> np.ndarray:
    score = Score(SECONDS)
    for index, chord in enumerate(CHORDS):
        start = index * CHORD
        for pitch in chord:
            score.add(start, 0.13, reed(rng, pitch, CHORD + 0.6, 1100))
        if index not in (4, 5, 6, 7):
            for bar in range(4):
                pattern = (chord[0] + 12, chord[2] + 12, chord[3] + 12, chord[1] + 12, chord[3] + 12)
                for place, pitch in zip((0, 1, 1.5, 2, 2.5), pattern):
                    if rng.random() < 0.8:
                        score.add(start + bar * BAR + place * BEAT + rng.uniform(0, 0.02), rng.uniform(0.12, 0.2), picked(pitch))
    for start, length, name in HYMN:
        # The first third is left to the harmonium, then the fiddle remembers the tune.
        if start < 48:
            score.add(start * BEAT, 0.16, reed(rng, n(name), length * BEAT + 0.3, 2000))
        else:
            score.add(start * BEAT, 0.2, fiddle(rng, n(name), length * BEAT + 0.15))
    return hall(rng, score.sound, 1.2, 0.36)


def tension(rng: Rng) -> np.ndarray:
    score = Score(SECONDS)
    score.add(0, 0.12, cluster((n("D3"), n("Eb3"), n("A3"), n("G#4")), SECONDS))
    score.add(0, 0.25, swells(rng, SECONDS, 90, 500, 6))
    for index, chord in enumerate(CHORDS):
        start = index * CHORD
        # Someone hums the hymn, too low and too slow.
        score.add(start, 0.32, crowd(rng, chord[0] + 12, CHORD * 0.8))
        score.add(start + BAR, 0.16, crowd(rng, chord[1] + 13 * (index % 4 == 3), CHORD * 0.7))
        for tremble in range(24):
            score.add(start + tremble * BAR / 12, 0.05 + 0.002 * tremble, score.once(fiddle, rng, n("A4") + index % 2, 0.16, 0.0))
    for bar in range(48):
        score.add(bar * BAR, 0.4, score.once(kick, 42, 0.08))
        if bar % 4 == 3:
            score.add(bar * BAR + 2 * BEAT, 0.3, score.once(kick, 42, 0.08))
        if bar % 8 == 5:
            # The rocking chair on the porch.
            wood = filtered(struck(0.4, 210, [1, 1.7, 2.6], 0.03), 0, 1800)
            score.add(bar * BAR + BEAT, 0.15, wood)
            score.add(bar * BAR + 2 * BEAT, 0.1, wood)
    return hall(rng, score.sound, 1.2, 0.4)


def chase(rng: Rng) -> np.ndarray:
    """A reel in six-eight, played by someone who runs."""
    score = Score(SECONDS)
    stomp, clap = tom(rng, 66, 0.07), noise(rng, 0.2, 900, 6000) * decay(0.2, 0.018)
    figures = ((0, 7, 12, 10, 7, 3), (0, 3, 7, 12, 7, 3), (12, 10, 7, 5, 3, 2), (0, 7, 14, 15, 14, 12))
    for eighth in range(576):
        at, place, bar = eighth * BEAT / 4, eighth % 12, eighth // 12
        root = CHORDS[bar // 4][0]
        figure = figures[(bar + bar // 4) % 4]
        score.add(at, 0.24, score.once(fiddle, rng, root + 24 + figure[eighth % 6], 0.17, 0.0, 3400))
        if place in (0, 6):
            score.add(at, 0.9, score.once(kick, 48, 0.08))
        if place in (3, 9):
            score.add(at, 0.42, clap)
        if place in (5, 8, 11):
            score.add(at, 0.4, stomp)
        if place % 3 == 0:
            score.add(at, 0.42, score.once(picked, root + 12 + 7 * (place in (3, 9)), 0.5))
        if bar >= 16 and place in (0, 3, 6):
            for step in (12, 15, 19) if bar // 4 % 3 else (12, 16, 19):
                score.add(at, 0.1, score.once(reed, rng, root + step, 0.3, 2600))
    return hall(rng, drive(score.sound, 1.5), 0.3, 0.15)


def siege(rng: Rng) -> np.ndarray:
    score = Score(SECONDS)
    big, low = kick(36, 0.2), tom(rng, 60, 0.14)
    for bar in range(48):
        start = bar * BAR
        score.add(start, 1.0, big)
        score.add(start + 2 * BEAT, 0.55, low)
        if bar % 2:
            score.add(start + 2.5 * BEAT, 0.5, low)
        if bar % 8 == 0:
            # The church bell, a semitone under everything.
            score.add(start, 0.2, anvil(138.6, 0.9))
    for start, length, name in HYMN:
        for octave, gain in ((-24, 0.42), (-12, 0.3), (0, 0.1 if start < 96 else 0.22)):
            score.add(start * BEAT, gain, crowd(rng, n(name) + octave, length * BEAT + 0.9, "a" if start >= 96 else "o"))
    embers = 0.04 * crackle(rng, SECONDS, 5, 0.003)
    return hall(rng, score.sound + embers, 1.4, 0.36)


SUITES = {"coldwater": {"explore": explore, "tension": tension, "chase": chase, "siege": siege}}
