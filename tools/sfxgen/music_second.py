"""A second calm piece for every region: the same chords and length as the first, so that every
other layer fits on it, but other instruments and another tune. The game takes turns.
"""

import music_brennock as brennock
import music_buffer as buffer
import music_coldwater as coldwater
import music_stacks as stacks
import numpy as np
from band import Rng, Score, bass, cluster, crowd, fiddle, glass, keys, kick, n, picked, pulse, reed, swells
from music import CHORD, CHORDS, SECONDS, bowed, pad, pluck
from wide import hall

# Start in seconds, length in seconds, note.
CRADLE = (
    (2, 3, "F5"), (5, 1.5, "E5"), (6.5, 4, "D5"), (18, 3, "D5"), (21, 1.5, "C5"), (22.5, 4, "Bb4"),
    (34, 3, "A4"), (37, 1.5, "D5"), (38.5, 5, "C5"), (66, 3, "Bb4"), (69, 1.5, "D5"), (70.5, 5, "G5"),
    (82, 3, "G5"), (85, 1.5, "Eb5"), (87, 6, "E5"),
)


def millrace(rng: Rng) -> np.ndarray:
    """A music box in a house where nobody winds it, and a string that answers from the yard."""
    score = Score(SECONDS)
    for index, chord in enumerate(CHORDS):
        start = index * CHORD
        score.add(start, 0.3, pad(rng, chord[:3], CHORD + 3, 340))
        for step, voice in enumerate((1, 2, 3, 2)):
            if rng.random() < 0.7:
                # The spring runs down: the last notes of a bar come late.
                score.add(start + step * 1.5 + 0.06 * step**2, 0.13, glass(chord[voice] + 24, 3.0))
    for start, length, name in CRADLE:
        score.add(start, 0.24, glass(n(name), 4.0))
        if start >= 34:
            score.add(start + 4.0, 0.12, bowed(rng, n(name) - 12, length + 2.0, 1100))
    return hall(rng, score.sound, 1.5, 0.5)


def night_bus(rng: Rng) -> np.ndarray:
    """Brennock: only the electric piano and a bass, and somebody who hums along."""
    score = Score(brennock.SECONDS)
    beat = brennock.BEAT
    score.add(0, 0.16, swells(rng, brennock.SECONDS, 90, 420, 3))
    for index, chord in enumerate(brennock.CHORDS):
        start = index * brennock.CHORD
        for place, step in ((0, 0), (3, 7), (6, 12), (8, 0), (11, 7), (14, -1)):
            score.add(start + place * beat, 0.34, bass(chord[0] + step, 1.8))
        for pitch in chord[1:]:
            score.add(start + 2 * beat + rng.uniform(0, 0.06), 0.17, keys(pitch, 5.0, 0.8))
            score.add(start + 10 * beat + rng.uniform(0, 0.06), 0.11, keys(pitch, 5.0, 0.8))
        if index % 2:
            score.add(start + 4 * beat, 0.16, crowd(rng, chord[2] + 12, 5.0))
            score.add(start + 11 * beat, 0.13, crowd(rng, chord[3], 4.0))
    return hall(rng, score.sound, 1.3, 0.42)


def mission(rng: Rng) -> np.ndarray:
    """The Stacks: an accordion in the seamen's mission, and the tide."""
    score = Score(stacks.SECONDS)
    score.add(0, 0.2, swells(rng, stacks.SECONDS, 160, 900, 7))
    for index, chord in enumerate(stacks.CHORDS):
        start = index * stacks.CHORD
        score.add(start, 0.26, pad(rng, chord[:2], stacks.CHORD + 3, 280))
        for step, voice in enumerate((1, 2, 3, 2)):
            score.add(start + step * 4 * stacks.BEAT, 0.13, reed(rng, chord[voice] + 12, 4.4 * stacks.BEAT, 1500))
        for late in (3.2, 8.7):
            score.add(start + late, 0.13, stacks.pipe(chord[3] + 24))
    for beat, name in ((20, "G#4"), (22, "F#4"), (24, "E4"), (52, "D4"), (54, "F#4"), (56, "A4"), (84, "E4"), (86, "D4"), (88, "C#4"),
                       (116, "B3"), (118, "D4"), (120, "G#3")):
        score.add(beat * stacks.BEAT, 0.22, pluck(n(name)))
    return hall(rng, score.sound, 1.7, 0.48)


def porch(rng: Rng) -> np.ndarray:
    """Coldwater: a banjo alone on a porch. The hymn is only hummed, at half the speed."""
    score = Score(coldwater.SECONDS)
    for index, chord in enumerate(coldwater.CHORDS):
        start = index * coldwater.CHORD
        score.add(start, 0.12, reed(rng, chord[0], coldwater.CHORD + 0.5, 700))
        score.add(start, 0.09, reed(rng, chord[1], coldwater.CHORD + 0.5, 700))
        for eighth in range(24):
            if eighth % 6 == 0 or rng.random() < 0.55:
                pitch = chord[(0, 2, 3, 1, 3, 2)[eighth % 6]] + 12
                score.add(start + eighth * coldwater.BEAT / 2 + rng.uniform(0, 0.025), rng.uniform(0.14, 0.26), picked(pitch, 2.2))
    for start, length, name in coldwater.HYMN[:20]:
        score.add(2 * start * coldwater.BEAT, 0.14, crowd(rng, n(name), 2 * length * coldwater.BEAT + 0.8))
    for start, name in ((60, "A4"), (76, "D5")):
        score.add(start, 0.12, fiddle(rng, n(name), 6.0, -2.0))
    return hall(rng, score.sound, 1.3, 0.38)


def dead_channel(rng: Rng) -> np.ndarray:
    """The Buffer: a slow pulse, glass, and a choir on a frequency that nobody uses."""
    score = Score(buffer.SECONDS)
    score.add(0, 0.05, cluster((n("F#4"), n("C#5"), n("G#5")), buffer.SECONDS))
    for index, chord in enumerate(buffer.CHORDS):
        start = index * buffer.CHORD
        score.add(start, 0.26, pad(rng, chord[:3], buffer.CHORD + 3, 420))
        for beat in range(0, 16, 2):
            score.add(start + beat * buffer.BEAT, 0.16, score.once(pulse, chord[0] + 12 + 7 * (beat % 8 == 6), 0.4, 420))
        score.add(start, 0.3, score.once(kick, 40, 0.12))
        for step in range(3):
            score.add(start + (3 + step * 4) * buffer.BEAT, 0.12, glass(chord[3 - step % 2] + 12, 4.0))
        if index % 3 != 1:
            score.add(start + 1.0, 0.15, crowd(rng, chord[2], 5.5))
    return hall(rng, score.sound, 1.8, 0.5)


SUITES = {
    "millrace": {"explore_2": millrace},
    "brennock": {"explore_2": night_bus},
    "stacks": {"explore_2": mission},
    "coldwater": {"explore_2": porch},
    "buffer": {"explore_2": dead_channel},
}
