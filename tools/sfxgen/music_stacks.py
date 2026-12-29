"""The Stacks: the port and the refinery play by themselves, and mostly out of tune.

96 seconds in C sharp Phrygian at 80 beats a minute: eight chords of four bars. Foghorns, bowed
plate and pipes by day. When it gets dangerous, the machines find a common beat.
"""

import numpy as np
from band import (
    Rng, Score, anvil, brass, chords, cluster, crowd, foghorn, glass, kick, n, pulse, steam, swells, tom,
)
from music import pad, pluck
from synth import drive, filtered, resonant, struck, tone, unit, wobble
from wide import hall

SECONDS = 96.0
BEAT = 0.75
CHORD = 16 * BEAT
CHORDS = chords(
    "C#2 G#2 E3 B3", "D2 A2 F#3 C#4", "C#2 G#2 E3 D#4", "B1 F#2 D3 A3",
    "A1 E2 C#3 G#3", "D2 A2 F#3 E4", "F#1 C#2 A2 E3", "G#1 D2 B2 F#3",
)


def bowed_plate(rng: Rng, pitch: float, seconds: float) -> np.ndarray:
    """A steel plate, drawn over with a wire."""
    base = 440 * 2 ** (pitch / 12)
    scratch = tone(base * (1 + 0.004 * wobble(rng, seconds, 6)), "saw") * (1 + 0.5 * wobble(rng, seconds, 14))
    ring = resonant(scratch, [(base * ratio, 18, gain) for ratio, gain in ((1, 1.0), (2.76, 0.7), (5.4, 0.5), (8.93, 0.25))])
    return unit(ring) * np.sin(np.pi * np.linspace(0, 1, len(ring))) ** 1.5


def pipe(pitch: float) -> np.ndarray:
    return filtered(struck(2.5, 440 * 2 ** (pitch / 12), [1, 2.32, 4.25, 6.63], 0.35, 1.0), 0, 2800)


def explore(rng: Rng) -> np.ndarray:
    score = Score(SECONDS)
    for index, chord in enumerate(CHORDS):
        start = index * CHORD
        score.add(start, 0.36, pad(rng, chord[:3], CHORD + 4, 330))
        score.add(start + 5, 0.13, bowed_plate(rng, chord[3] + 12, 7.0))
        for beat in sorted(rng.choice(np.arange(2, 30), 5, replace=False)):
            score.add(start + beat * BEAT / 2, rng.uniform(0.1, 0.2), pipe(rng.choice(chord[2:]) + 12))
    for index, start, name in ((0, 1.5, "C#2"), (3, 2.0, "B1"), (6, 1.0, "F#1")):
        score.add(index * CHORD + start, 0.36, foghorn(rng, n(name) + 12, 7.0))
    # A short tune on a piano in the seamen's mission.
    for beat, name in ((36, "G#4"), (37.5, "A4"), (39, "E4"), (44, "D4"), (68, "C#5"), (70, "B4"), (71, "G#4"), (76, "A4"),
                       (100, "E4"), (101.5, "F#4"), (103, "D4"), (108, "C#4")):
        score.add(beat * BEAT, 0.24, pluck(n(name)))
    return hall(rng, score.sound, 1.6, 0.5)


def tension(rng: Rng) -> np.ndarray:
    score = Score(SECONDS)
    score.add(0, 0.1, cluster((n("C#3"), n("D3"), n("G#3"), n("G4")), SECONDS))
    score.add(0, 0.16, swells(rng, SECONDS, 200, 900, 8))
    piston = kick(38, 0.06)
    hiss = steam(rng, 0.5)
    for step in range(256):
        at, root = step * BEAT / 2, CHORDS[step // 32][0]
        score.add(at, 0.3 if step % 4 else 0.42, score.once(pulse, root + 12, 0.3, 260 + 60 * (step // 32 % 4)))
        if step % 8 in (0, 5):
            score.add(at, 0.5, piston)
        if step % 16 == 13:
            score.add(at, 0.07, hiss)
        if step % 32 == 22:
            score.add(at, 0.1, score.once(anvil, 610.0, 0.3))
    for index in (1, 3, 5, 7):
        score.add(index * CHORD, 0.14, bowed_plate(rng, CHORDS[index][3] + 13, 9.0))
    return hall(rng, score.sound, 1.1, 0.35)


def grind(pitch: float) -> np.ndarray:
    return drive(brass(pitch, 0.2, 1100, 3.5), 2.5)


def chase(rng: Rng) -> np.ndarray:
    """The same bars counted twice as fast."""
    score = Score(SECONDS)
    hammer, plate, drum = anvil(340, 0.06), anvil(870, 0.03), tom(rng, 74, 0.08)
    hiss = steam(rng, 0.3)
    figure = (0, 0, 12, 0, 1, 0, 0, 12, 0, 0, 13, 0, 1, 12, 7, 6)
    for step in range(512):
        at, place, bar = step * BEAT / 4, step % 16, step // 16
        root = CHORDS[step // 64][0]
        while root < n("A1"):
            root += 12
        score.add(at, 0.4, score.once(grind, root + figure[place]))
        if place in (0, 4, 8, 12):
            score.add(at, 0.95, score.once(kick, 46, 0.08))
        if place in (4, 12):
            score.add(at, 0.36, hammer)
            score.add(at, 0.2, hiss)
        if place in (3, 6, 11, 14):
            score.add(at, 0.13, plate)
        if bar % 4 == 3 and place >= 10:
            score.add(at, 0.5, drum)
        if bar >= 8 and place in (0, 3) and bar % 2 == 0:
            score.add(at, 0.26, score.once(brass, root + 24, 0.3, 1600))
            score.add(at, 0.2, score.once(brass, root + 30, 0.3, 1600))
    return hall(rng, drive(score.sound, 1.6), 0.3, 0.14)


def siege(rng: Rng) -> np.ndarray:
    score = Score(SECONDS)
    pile, answer = kick(33, 0.22), tom(rng, 58, 0.16)
    for bar in range(32):
        start = bar * 4 * BEAT
        score.add(start, 1.0, pile)
        score.add(start, 0.3, score.once(anvil, 196.0, 0.4))
        for beat in (1, 2.5, 3) if bar % 2 else (1.5, 2, 3.5):
            score.add(start + beat * BEAT, 0.55, answer)
        if bar % 4 == 2:
            score.add(start + 2 * BEAT, 0.12, steam(rng, 1.4))
    for index, chord in enumerate(CHORDS):
        start = index * CHORD
        score.add(start, 0.5, brass(chord[0] + 12 * (chord[0] < n("A1")), 7 * BEAT, 420, 3.0))
        score.add(start + 8 * BEAT, 0.42, brass(chord[1], 7 * BEAT, 420, 3.0))
        score.add(start + 4 * BEAT, 0.18, crowd(rng, chord[2], 11 * BEAT))
        if index % 2:
            score.add(start, 0.3, foghorn(rng, chord[0] + 13, 8.0))
        score.add(start + 14 * BEAT, 0.06, glass(chord[3] + 25, 3.0))
    return hall(rng, drive(score.sound, 1.3), 0.9, 0.28)


SUITES = {"stacks": {"explore": explore, "tension": tension, "chase": chase, "siege": siege}}
