"""Music that belongs to a moment instead of a region: the title, dens, the way out, the end.

The title, the way out and the ending share one theme: a climb that falls back, and in the ending
it does not fall back any more.
"""

import numpy as np
from band import (
    Rng, Score, bass, brass, chords, cluster, crowd, fiddle, hat, kick, n, pulse, snare, swells, tom,
)
from music import pad, pluck
from sounds_infected import bubbles
from synth import drive
from wide import hall

BEAT = 0.5
TITLE = chords("D2 A2 F3 A3", "Bb1 F2 D3 A3", "G2 D3 Bb3 D4", "A2 E3 A3 D4", "D2 A2 F3 C4", "F2 C3 A3 E4", "G2 D3 Bb3 F4", "A2 E3 B3 D4")
THEME = ((0, 2, "D4"), (2, 1, "E4"), (3, 1, "F4"), (4, 4, "A4"), (8, 2, "G4"), (10, 1, "F4"), (11, 5, "D4"),
         (16, 2, "D4"), (18, 1, "F4"), (19, 1, "G4"), (20, 4, "Bb4"), (24, 2, "A4"), (26, 6, "E4"))


def play_theme(rng: Rng, score: Score, start: float, gain: float, octave: int = 0) -> None:
    for beat, length, name in THEME:
        score.add(start + 2 * beat * BEAT, gain, fiddle(rng, n(name) + octave, 2 * length * BEAT + 0.3, bright=2200))


def title(rng: Rng) -> np.ndarray:
    score = Score(64.0)
    score.add(0, 0.12, swells(rng, 64.0, 200, 1300, 3))
    for index, chord in enumerate(TITLE):
        start = index * 8.0
        score.add(start, 0.34, pad(rng, chord, 11.0, 480))
        for step, voice in enumerate((0, 2, 3, 1, 2, 3)):
            if index >= 4 or step % 3 == 0:
                score.add(start + step * 1.25, 0.2, pluck(chord[voice] + 12))
    for beat, _, name in THEME[:7]:
        score.add(2 * beat * BEAT + 16, 0.26, pluck(n(name)))
    play_theme(rng, score, 32.0, 0.2)
    return hall(rng, score.sound, 1.6, 0.46)


def den_calm(rng: Rng) -> np.ndarray:
    """No melody down there. It has a pulse, but not yours."""
    score = Score(64.0)
    score.add(0, 0.2, cluster((n("D2"), n("Eb2"), n("A2"), n("Ab3"), n("D4")), 64.0))
    score.add(0, 0.5, swells(rng, 64.0, 40, 220, 11))
    for start in (3, 17, 29, 44, 55):
        score.add(start, 0.12, crowd(rng, n("D3") + rng.integers(-1, 3), 7.0))
    for start in rng.uniform(0, 64, 12):
        score.add(start, 0.12, bubbles(rng, 0.8, 4, 150, 600))
    return hall(rng, score.sound, 1.9, 0.55)


def den_unease(rng: Rng) -> np.ndarray:
    score = Score(64.0)
    for beat in range(64):
        score.add(beat * 1.0, 0.7, score.once(kick, 36, 0.12))
        score.add(beat * 1.0 + 0.27, 0.45, score.once(kick, 34, 0.1))
        if beat % 8 >= 5:
            score.add(beat + 0.5, 0.08, fiddle(rng, n("G#5") + beat % 2, 0.6, 0.0, 4200))
    score.add(0, 0.12, cluster((n("A3"), n("Bb3"), n("E4"), n("Eb4")), 64.0))
    return hall(rng, score.sound, 1.3, 0.42)


def out_tension(rng: Rng) -> np.ndarray:
    score = Score(64.0)
    for step in range(256):
        chord = TITLE[step // 32]
        score.add(step * BEAT / 2, 0.26, score.once(pulse, chord[0] + (12, 19, 24, 12)[step % 4], 0.24, 700 + 100 * (step // 32)))
        if step % 4 == 0:
            score.add(step * BEAT / 2, 0.55, score.once(kick, 44, 0.08))
    for index, chord in enumerate(TITLE):
        score.add(index * 8.0, 0.22, pad(rng, chord[1:], 10.0, 600))
    return hall(rng, score.sound, 0.8, 0.3)


def out_chase(rng: Rng) -> np.ndarray:
    """The theme at a run."""
    score = Score(64.0)
    snap, tick = snare(rng), hat(rng)
    for step in range(512):
        at, place, bar = step * BEAT / 4, step % 16, step // 16
        chord = TITLE[step // 64]
        if place in (0, 6, 8) or (bar % 2 and place == 11):
            score.add(at, 0.95, score.once(kick, 47, 0.08))
        if place in (4, 12):
            score.add(at, 0.55, snap)
        score.add(at, 0.1 if step % 2 == 0 else 0.05, tick)
        if place % 2 == 0:
            score.add(at, 0.34, score.once(brass, chord[0] + 12 * (place in (6, 14)), 0.2, 900))
        if bar % 4 == 3 and place >= 8:
            score.add(at, 0.42, score.once(tom, rng, 140 - 6 * place, 0.08))
        if place in (0, 3, 6, 10):
            for pitch in chord[1:]:
                score.add(at, 0.1, score.once(brass, pitch + 12, 0.25, 1700))
    for start in (0.0, 32.0):
        play_theme(rng, score, start, 0.24, 12 if start else 0)
    return hall(rng, drive(score.sound, 1.5), 0.4, 0.18)


def out_siege(rng: Rng) -> np.ndarray:
    """On top of the run, when it is now or never."""
    score = Score(64.0)
    war = tom(rng, 48, 0.2)
    for beat in range(128):
        score.add(beat * BEAT, 1.0 if beat % 4 == 0 else 0.4, war)
    for index, chord in enumerate(TITLE):
        for pitch, gain in zip(chord, (0.34, 0.26, 0.26, 0.2)):
            score.add(index * 8.0, gain, crowd(rng, pitch + 12, 8.6, "a"))
        score.add(index * 8.0, 0.32, brass(chord[0], 7.0, 620, 2.4))
    return hall(rng, score.sound, 1.1, 0.32)


HOME = chords(
    "D2 A2 F#3 A3", "G2 D3 B3 D4", "B1 F#2 D3 A3", "A2 E3 A3 C#4", "G2 D3 B3 F#4", "D2 A2 F#3 D4",
    "E2 B2 G3 D4", "A2 E3 A3 E4", "B1 F#2 D3 F#4", "G2 D3 B3 D4", "D2 A2 F#3 E4", "D2 A2 F#3 A3",
)
MORNING = ((32, 2, "D4"), (34, 1, "E4"), (35, 1, "F#4"), (36, 4, "A4"), (40, 2, "B4"), (42, 1, "A4"), (43, 5, "F#4"),
           (48, 2, "D4"), (50, 1, "F#4"), (51, 1, "A4"), (52, 4, "D5"), (56, 2, "C#5"), (58, 1, "A4"), (59, 5, "E4"),
           (64, 2, "F#4"), (66, 1, "A4"), (67, 1, "B4"), (68, 4, "D5"), (72, 3, "E5"), (75, 1, "D5"), (76, 9, "D5"))


def ending(rng: Rng) -> np.ndarray:
    """The theme in major. Mostly piano, because everyone is tired."""
    score = Score(96.0)
    for index, chord in enumerate(HOME):
        start = index * 8.0
        score.add(start, 0.3, pad(rng, chord, 11.0, 560))
        score.add(start, 0.2, bass(chord[0] + 12, 3.0))
        for step, voice in enumerate((0, 2, 3, 1, 3, 2)):
            score.add(start + step * 1.25 + 0.01 * step, 0.22, pluck(chord[voice] + 12))
    for beat, length, name in MORNING:
        score.add(beat, 0.2, fiddle(rng, n(name), length + 0.4, bright=2400))
        if beat >= 64:
            score.add(beat, 0.14, crowd(rng, n(name) - 12, length + 0.5, "a"))
    return hall(rng, score.sound, 1.7, 0.42)


SUITES = {
    "title": {"explore": title},
    "den": {"explore": den_calm, "tension": den_unease},
    "way_out": {"tension": out_tension, "chase": out_chase, "siege": out_siege},
    "ending": {"explore": ending},
}
