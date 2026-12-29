"""The Buffer: nobody lives here, and the only voices are on the radio.

96 seconds around F sharp at 140 beats a minute: fourteen chords of four bars. Cold tones and
call signs by day, a sequencer under the searchlights, then snare drums.
"""

import numpy as np
from band import (
    Rng, Score, beep, brass, chords, cluster, crowd, glass, hat, kick, n, pulse, siren, snare, swells, tom,
)
from music import pad
from synth import drive, filtered, noise
from wide import hall

SECONDS = 96.0
BEAT = 60.0 / 140.0
CHORD = 16 * BEAT
CHORDS = chords(
    "F#2 C#3 G#3 A3", "F#2 C#3 G#3 B3", "D2 A2 F#3 E4", "D2 A2 F#3 C#4", "B1 F#2 D3 C#4", "B1 F#2 E3 A3", "C#2 G#2 F#3 B3",
    "F#2 C#3 A3 G#4", "G2 D3 F#3 B3", "G2 D3 A3 C#4", "E2 B2 G3 F#4", "D2 A2 F#3 E4", "C#2 G#2 D3 G#3", "C#2 G#2 F3 B3",
)
MORSE = {"F": "..-.", "C": "-.-.", "A": ".-", "S": "...", "O": "---"}


def call_sign(score: Score, at: float, gain: float, text: str, pitch: float) -> None:
    for letter in text:
        for sign in MORSE[letter]:
            length = 0.07 if sign == "." else 0.21
            score.add(at, gain, beep(pitch, length))
            at += length + 0.07
        at += 0.16


def explore(rng: Rng) -> np.ndarray:
    score = Score(SECONDS)
    score.add(0, 0.12, swells(rng, SECONDS, 300, 1500, 4))
    for index, chord in enumerate(CHORDS):
        start = index * CHORD
        score.add(start, 0.4, pad(rng, chord, CHORD + 4, 380))
        for beat in sorted(rng.choice(np.arange(0, 16), 3, replace=False)):
            score.add(start + beat * BEAT, rng.uniform(0.08, 0.16), glass(rng.choice(chord[2:]) + 12))
    for start, length, name in ((14, 6, "C#4"), (21, 5, "B3"), (42, 7, "A3"), (50, 5, "G#3"), (62, 6, "F#4"), (69, 7, "D4"), (84, 9, "C#4")):
        # A bugle call, or the memory of one.
        score.add(start, 0.1, filtered(brass(n(name), length, 700, 1.2), 150, 900))
    for at, text in ((9, "FCA"), (36, "A"), (57, "FCA"), (79, "SOS")):
        call_sign(score, at, 0.035, text, n("F#5"))
    return hall(rng, score.sound, 1.7, 0.5)


def tension(rng: Rng) -> np.ndarray:
    score = Score(SECONDS)
    score.add(0, 0.09, cluster((n("F#3"), n("G3"), n("C#4"), n("C5")), SECONDS))
    figure = (0, 12, 7, 0, 13, 7, 0, 12)
    tick = hat(rng, 0.008)
    for step in range(448):
        at, index = step * BEAT / 2, step // 32
        # The filter opens and closes once in four chords.
        bright = 300 + 100 * round(4 - 4 * np.cos(2 * np.pi * step / 128))
        score.add(at, 0.28, score.once(pulse, CHORDS[index][0] + 12 + figure[step % 8], 0.26, bright))
        if step % 16 in (0, 3):
            score.add(at, 0.5, score.once(kick, 42, 0.08))
        if step % 2:
            score.add(at, 0.05, tick)
    static = filtered(noise(rng, 1.2, 500, 3000), 500, 3000)
    for at in (10, 31, 52, 73, 90):
        score.add(at, 0.035, static * np.linspace(1, 0, len(static)))
        call_sign(score, at + 0.4, 0.05, "FA", n("C6"))
    return hall(rng, score.sound, 0.8, 0.3)


def chase(rng: Rng) -> np.ndarray:
    score = Score(SECONDS)
    beat_drum, roll, tick = snare(rng, 200, 0.045), snare(rng, 240, 0.02), hat(rng)
    march = (1.0, 0, 0.35, 0.35, 0.7, 0, 0.35, 0, 1.0, 0.3, 0.35, 0.3, 0.7, 0.35, 0.5, 0.5)
    figure = (0, 0, 12, 0, 7, 0, 12, 1, 0, 0, 12, 0, 8, 7, 1, 12)
    for step in range(896):
        at, place, bar = step * BEAT / 4, step % 16, step // 16
        chord = CHORDS[step // 64]
        if march[place]:
            score.add(at, 0.42 * march[place], beat_drum if march[place] > 0.6 else roll)
        if place in (0, 6, 8) or (bar % 2 and place == 14):
            score.add(at, 0.9, score.once(kick, 48, 0.08))
        if step % 2 == 0:
            score.add(at, 0.4, score.once(pulse, chord[0] + 12 + figure[place], 0.2, 1300))
        score.add(at, 0.05, tick)
        if bar % 4 == 3 and place >= 8:
            score.add(at, 0.2 + 0.03 * place, roll)
        if bar >= 16 and bar % 4 in (0, 2) and place in (0, 3, 6):
            for pitch in chord[1:]:
                score.add(at, 0.15, score.once(brass, pitch, 0.28, 1700))
    return hall(rng, drive(score.sound, 1.6), 0.28, 0.13)


def siege(rng: Rng) -> np.ndarray:
    score = Score(SECONDS)
    war, reply, roll = tom(rng, 44, 0.22), tom(rng, 80, 0.12), snare(rng, 190, 0.04)
    for bar in range(56):
        start = bar * 4 * BEAT
        for beat, gain, drum in ((0, 1.0, war), (1, 0.45, reply), (1.5, 0.45, reply), (2, 0.85, war), (3, 0.5, reply)):
            score.add(start + beat * BEAT, gain, drum)
        if bar % 4 == 3:
            for step in range(12):
                score.add(start + (1 + step / 4) * BEAT, 0.08 + 0.022 * step, roll)
    for index, chord in enumerate(CHORDS):
        start = index * CHORD
        score.add(start, 0.42, brass(chord[0], 10 * BEAT, 560, 2.6))
        score.add(start + 11 * BEAT, 0.36, brass(chord[0] + 1, 4 * BEAT, 560, 2.6))
        if index >= 7:
            score.add(start, 0.24, crowd(rng, chord[1], CHORD))
            score.add(start, 0.2, brass(chord[2], 6 * BEAT, 900, 1.8))
    for start in (6, 38, 70):
        score.add(start, 0.1, siren(n("F#3"), n("C5"), 9.0))
    return hall(rng, score.sound, 0.9, 0.28)


SUITES = {"buffer": {"explore": explore, "tension": tension, "chase": chase, "siege": siege}}
