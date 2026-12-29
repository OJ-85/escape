"""Brennock: a city that went dark with the jukebox still on.

96 seconds in E minor at 100 beats a minute: ten chords of four bars. An electric piano and a
muted trumpet by day, a train that never arrives at dusk, and a breakbeat over the rooftops.
"""

import numpy as np
from band import (
    Rng, Score, bass, brass, chords, cluster, crowd, hat, keys, kick, muted, n, siren, snare, swells, tom,
)
from music import pad
from synth import drive
from wide import hall

SECONDS = 96.0
BEAT = 0.6
CHORD = 16 * BEAT
CHORDS = chords(
    "E2 B2 G3 D4 F#4", "C2 G2 E3 B3 D4", "A2 E3 G3 C4 B4", "B1 F#2 A3 E4 F#4",
    "E2 B2 G3 D4 F#4", "G2 D3 B3 F#4 A4", "C2 G2 E3 B3 F#4",
    "A2 E3 C4 G4 B4", "F#2 C3 A3 E4 G4", "B1 F#2 A3 D#4 A4",
)
# Start in beats, length in beats, note.
TRUMPET = (
    (18, 3, "B4"), (21, 1, "A4"), (22, 6, "G4"), (50, 2, "F#4"), (52, 1.5, "A4"), (53.5, 7, "E4"),
    (82, 2, "D5"), (84, 2, "B4"), (86, 7, "A4"), (114, 1.5, "G4"), (115.5, 1.5, "B4"), (117, 7, "E5"),
    (130, 3, "D5"), (133, 1, "C5"), (134, 6, "A4"), (147, 2, "F#4"), (149, 8, "D#4"),
)


def explore(rng: Rng) -> np.ndarray:
    score = Score(SECONDS)
    for index, chord in enumerate(CHORDS):
        start = index * CHORD
        score.add(start, 0.22, pad(rng, chord[1:4], CHORD + 3, 620))
        for beat, root in ((0, chord[0]), (6.5, chord[1]), (8, chord[0]), (14.5, chord[0] + 7)):
            score.add(start + beat * BEAT, 0.42, bass(root))
        for step in sorted(rng.choice(np.arange(1, 32), 7, replace=False)):
            # A little late, as in a bar shortly before closing.
            late = 0.03 if step % 2 else 0.0
            score.add(start + step * BEAT / 2 + late, rng.uniform(0.12, 0.26), keys(rng.choice(chord[2:]) + 12 * (rng.random() < 0.2)))
        for pitch in chord[2:]:
            score.add(start + rng.uniform(0, 0.05), 0.2, keys(pitch, 5.0, 1.0))
    for beat, length, name in TRUMPET:
        score.add(beat * BEAT, 0.17, muted(rng, n(name), length * BEAT))
    return hall(rng, score.sound, 1.1, 0.42)


def tension(rng: Rng) -> np.ndarray:
    score = Score(SECONDS)
    score.add(0, 0.13, cluster((n("E3"), n("F3"), n("B3"), n("A#4")), SECONDS))
    # The subway under the street: it swells and passes five times.
    score.add(0, 0.5, swells(rng, SECONDS, 32, 110, 5))
    rail = hat(rng, 0.02)
    for beat in range(160):
        if beat % 4 in (0, 1):
            score.add(beat * BEAT + (0.08 if beat % 4 else 0), 0.42, score.once(kick, 40, 0.07))
        score.add(beat * BEAT, 0.05 if beat % 2 else 0.09, rail)
        if beat % 16 in (6, 6.5, 13):
            score.add((beat + 0.5) * BEAT, 0.07, rail)
    for index, chord in enumerate(CHORDS):
        if index % 2:
            score.add(index * CHORD + 4 * BEAT, 0.09, muted(rng, chord[-1] + 13, 6 * BEAT))
        score.add(index * CHORD, 0.2, keys(chord[0] + 12, 6, 3.0))
    return hall(rng, score.sound, 1.0, 0.38)


def chase(rng: Rng) -> np.ndarray:
    score = Score(SECONDS)
    snap, ghost, tick = snare(rng), snare(rng, 230, 0.02), hat(rng)
    kicks = ((0, 2, 10, 11), (0, 3, 6, 10))
    riff = (0, None, 0, 12, None, 0, 3, None, 0, None, 10, 12, None, 7, 5, 3)
    for bar in range(40):
        root = CHORDS[bar // 4][0]
        for step in range(16):
            at = (bar * 4 + step / 4) * BEAT
            if step in kicks[bar % 2]:
                score.add(at, 0.9, score.once(kick, 47, 0.08))
            if step in (4, 12):
                score.add(at, 0.62, snap)
            elif step in (7, 9, 15):
                score.add(at, 0.16, ghost)
            score.add(at, 0.13 if step % 4 == 2 else 0.06, tick)
            if riff[step] is not None:
                score.add(at, 0.5, score.once(low_note, root + riff[step]))
        if bar % 4 == 3:
            for step in range(8, 16):
                score.add((bar * 4 + step / 4) * BEAT, 0.4, score.once(tom, rng, 130 - 9 * (step - 8), 0.07))
        if bar >= 8 and bar % 2 == 0:
            for beat in (0, 1.5) if bar % 4 else (0, 0.75, 1.5):
                for pitch in CHORDS[bar // 4][2:]:
                    score.add((bar * 4 + beat) * BEAT, 0.13, score.once(brass, pitch, 0.32, 1900))
    return hall(rng, drive(score.sound, 1.7), 0.25, 0.13)


def low_note(pitch: float) -> np.ndarray:
    return brass(pitch, 0.22, 650, 2.6)


def siege(rng: Rng) -> np.ndarray:
    score = Score(SECONDS)
    deep, high = tom(rng, 46, 0.2), tom(rng, 92, 0.1)
    for bar in range(40):
        for beat, gain, drum in ((0, 1.0, deep), (1.5, 0.6, high), (2, 0.8, deep), (3, 0.5, high), (3.5, 0.6, high)):
            score.add((bar * 4 + beat) * BEAT, gain, drum)
        if bar % 4 == 3:
            for step in range(6):
                score.add((bar * 4 + 2.5 + step / 4) * BEAT, 0.3 + step * 0.07, high)
    for index, chord in enumerate(CHORDS):
        start = index * CHORD
        score.add(start, 0.42, brass(chord[0], 6 * BEAT, 520, 2.5))
        score.add(start + 8 * BEAT, 0.36, brass(chord[1], 6 * BEAT, 520, 2.5))
        score.add(start, 0.26, crowd(rng, chord[2], CHORD + 1))
        if index % 3 == 2:
            # The alarm of a car that somebody ran into.
            score.add(start + 4 * BEAT, 0.05, siren(n("B4"), n("F5"), 1.2))
            score.add(start + 6 * BEAT, 0.05, siren(n("B4"), n("F5"), 1.2))
    return hall(rng, score.sound, 0.8, 0.28)


SUITES = {"brennock": {"explore": explore, "tension": tension, "chase": chase, "siege": siege}}
