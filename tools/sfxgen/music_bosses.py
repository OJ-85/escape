"""One suite for each boss, named after the enemy. The game finds it by that name.

Each is 64 seconds and has three layers: `tension` while the boss has lost sight of the player,
`chase` for the fight, and `siege` on top of it when the boss is below half its health. They share
one engine, so a boss is a tempo, a scale, a drum pattern and one sound that is only theirs.
"""

from collections.abc import Callable
from dataclasses import dataclass, field

import numpy as np
from band import (
    Rng, Score, anvil, brass, cluster, crowd, fiddle, foghorn, hat, held, kick, muted, n, notes, pulse, reed, siren, snare,
    steam, swells, tom,
)
from sounds_infected import bubbles
from synth import drive, filtered, noise, resonant, sweep, tone, unit, wobble
from wide import hall

SECONDS = 64.0


@dataclass
class Boss:
    bars: int
    steps: int  # in a bar
    roots: tuple[int, ...]  # one for each part of equal length
    figure: tuple[int | None, ...]  # the bass, by step, above the root
    kicks: tuple[int, ...]
    accents: tuple[int, ...]
    drum: Callable[[Rng], np.ndarray]
    bass: Callable[[float], np.ndarray]
    own: Callable[[Rng, Score, float, int, float], None]  # writes its own sound into one part
    chord: tuple[int, ...] = (12, 15, 18)
    beat_low: float = 44
    busy: Callable[[Rng], np.ndarray] | None = field(default=None)

    @property
    def step(self) -> float:
        return SECONDS / self.bars / self.steps

    @property
    def part(self) -> float:
        return SECONDS / len(self.roots)

    def tension(self, rng: Rng) -> np.ndarray:
        score = Score(SECONDS)
        low = self.roots[0] + 12
        score.add(0, 0.12, cluster((low, low + 1, low + 6, low + 13), SECONDS))
        score.add(0, 0.2, swells(rng, SECONDS, 60, 420, 4))
        for bar in range(self.bars):
            score.add(bar * SECONDS / self.bars, 0.55, score.once(kick, self.beat_low - 6, 0.12))
            score.add(bar * SECONDS / self.bars + 2 * self.step, 0.3, score.once(kick, self.beat_low - 6, 0.09))
        for index, root in enumerate(self.roots):
            self.own(rng, score, index * self.part, root, 0.09)
        return hall(rng, score.sound, 1.1, 0.4)

    def chase(self, rng: Rng) -> np.ndarray:
        score = Score(SECONDS)
        hit, busy = self.drum(rng), (self.busy or hat)(rng)
        bars_each = self.bars // len(self.roots)
        for step in range(self.bars * self.steps):
            at, place, bar = step * self.step, step % self.steps, step // self.steps
            root = self.roots[bar // bars_each]
            above = self.figure[step % len(self.figure)]
            if above is not None:
                score.add(at, 0.42, score.once(self.bass, root + above))
            if place in self.kicks:
                score.add(at, 0.95, score.once(kick, self.beat_low, 0.09))
            if place in self.accents:
                score.add(at, 0.5, hit)
            score.add(at, 0.1 if step % 2 else 0.05, busy)
            if bar % 4 == 3 and place >= self.steps // 2:
                score.add(at, 0.45, score.once(tom, rng, 120 - 5 * place, 0.08))
            if bar % 4 in (0, 2) and place in (0, 3):
                for above in self.chord:
                    score.add(at, 0.13, score.once(brass, root + above + 12, 0.34, 1300))
        for index, root in enumerate(self.roots):
            self.own(rng, score, index * self.part, root, 0.16)
        return hall(rng, drive(score.sound, 1.6), 0.35, 0.16)

    def fury(self, rng: Rng) -> np.ndarray:
        score = Score(SECONDS)
        war = tom(rng, self.beat_low + 6, 0.18)
        for bar in range(self.bars):
            for place in (0, self.steps // 4, self.steps // 2, self.steps * 3 // 4):
                score.add((bar * self.steps + place) * self.step, 0.75 if place else 1.0, war)
        for index, root in enumerate(self.roots):
            start = index * self.part
            score.add(start, 0.32, brass(root + 12, self.part * 0.55, 700, 3.0))
            score.add(start + self.part * 0.6, 0.32, brass(root + 13, self.part * 0.35, 900, 3.0))
            for above, gain in zip(self.chord, (0.24, 0.2, 0.2)):
                score.add(start, gain, crowd(rng, root + 12 + above, self.part, "a"))
            self.own(rng, score, start + self.part / 2, root, 0.2)
        return hall(rng, drive(score.sound, 1.3), 0.7, 0.25)

    def suite(self) -> dict:
        return {"tension": self.tension, "chase": self.chase, "siege": self.fury}


# --- What belongs to one boss only


def lullaby(rng: Rng, score: Score, start: float, root: int, gain: float) -> None:
    """The Den Mother: five notes of a cradle song, and something wet under them."""
    for index, above in enumerate((24, 27, 26, 24, 23)):
        score.add(start + index * 0.75, gain * 1.6, crowd(rng, root + above, 1.0, "a"))
    score.add(start + 4, gain * 1.5, bubbles(rng, 3.0, 24, 90, 420))


def shriek(rng: Rng, score: Score, start: float, root: int, gain: float) -> None:
    """The one on the roofs: strings that fall off an edge."""
    for index in range(4):
        fall = fiddle(rng, root + 43 - index, 0.9, slide=-9.0, bright=5200)
        score.add(start + index * 0.4, gain, fall)
    score.add(start + 3.2, gain * 0.8, muted(rng, root + 30, 2.4))


def plate(rng: Rng, score: Score, start: float, root: int, gain: float) -> None:
    """The Foreman: the shift whistle, then steel on steel."""
    score.add(start, gain * 1.4, foghorn(rng, root + 24, 3.0))
    for index, late in enumerate((3.33, 4.0, 4.67, 5.0, 5.33)):
        score.add(start + late, gain * 1.6, score.once(anvil, 262.0 if index % 2 else 208.0, 0.25))
    score.add(start + 6.0, gain, steam(rng, 1.5))


def hymn(rng: Rng, score: Score, start: float, root: int, gain: float) -> None:
    """The Deep Choir: the hymn of the valley in parallel fifths."""
    at = start
    for length, above in ((1.33, 24), (0.67, 27), (1.33, 29), (0.67, 27), (2.67, 24)):
        for voice, share in ((0, 1.3), (7, 0.9), (-12, 1.2)):
            score.add(at, gain * share, crowd(rng, root + above + voice, length + 0.4))
        score.add(at, gain * 0.8, reed(rng, root + above, length + 0.2, 1500))
        at += length


def rotor(rng: Rng, score: Score, start: float, root: int, gain: float) -> None:
    """Gavel: blades that come close, and the tone that means it has seen you."""
    seconds = 4.0
    blades = np.abs(np.sin(np.pi * np.cumsum(np.linspace(14, 34, round(seconds * 44100))) / 44100)) ** 5
    score.add(start, gain * 1.6, unit(noise(rng, seconds, 50, 700) * blades) * held(seconds, 2.8, 0.6))
    for index in range(6):
        score.add(start + 4.2 + index * 0.2, gain * 0.35, score.once(blip, n("B5")))
    score.add(start + 5.4, gain * 0.7, siren(root + 24, root + 36, 2.2))


# --- Basses and drums


def blip(pitch: float) -> np.ndarray:
    return np.sin(2 * np.pi * 440 * 2 ** (pitch / 12) * np.arange(3500) / 44100) * held(3500 / 44100, 0.004, 0.01)


def throat_bass(pitch: float) -> np.ndarray:
    wave = brass(pitch, 0.26, 800, 3.0)
    return unit(resonant(wave, [(180, 90, 1.0), (520, 140, 0.8), (1100, 260, 0.3)])) * held(0.26, 0.01, 0.1)


def saw_bass(pitch: float) -> np.ndarray:
    return brass(pitch, 0.18, 1000, 3.0)


def iron_bass(pitch: float) -> np.ndarray:
    return drive(brass(pitch, 0.24, 1300, 4.0), 3.0)


def organ_bass(pitch: float) -> np.ndarray:
    seconds = 0.3
    path = np.full(round(seconds * 44100), 440 * 2 ** (pitch / 12))
    return filtered(tone(path) + 0.6 * tone(2 * path) + 0.4 * tone(3 * path, "saw"), 30, 1200) * held(seconds, 0.01, 0.12)


def step_bass(pitch: float) -> np.ndarray:
    return pulse(pitch, 0.18, 1600)


def slap(rng: Rng) -> np.ndarray:
    """Wet, like the floor of a den."""
    return unit(0.8 * snare(rng, 120, 0.03) + 0.5 * np.pad(sweep(0.2, 500, 140) * held(0.2, 0.005, 0.15), (0, 8820)))


def rattle(rng: Rng) -> np.ndarray:
    return hat(rng, 0.02) * (1 + 0.6 * wobble(rng, 0.25, 60))


den_mother = Boss(
    bars=32, steps=16, roots=notes("D2 D2 Eb2 C2 D2 Bb1 A1 A1"), figure=(0, None, 0, 1, None, 0, None, 12, 0, None, 6, None, 0, 1, 0, None),
    kicks=(0, 3, 8, 11), accents=(4, 12), drum=slap, bass=throat_bass, own=lullaby, chord=(12, 15, 18), beat_low=42,
)
roost_alpha = Boss(
    bars=40, steps=16, roots=notes("E2 E2 G2 F2 E2 C2 D2 B1"), figure=(0, 0, 12, 0, 0, 3, None, 0, 0, 12, 0, 10, None, 0, 7, 6),
    kicks=(0, 2, 10), accents=(4, 7, 12), drum=snare, bass=saw_bass, own=shriek, chord=(12, 15, 22), beat_low=50,
)
foreman = Boss(
    bars=24, steps=16, roots=notes("C#2 C#2 D2 B1 C#2 A1 G#1 G#1"), figure=(0, 0, None, 0, 0, None, 1, None, 0, 0, None, 0, 6, 5, 1, None),
    kicks=(0, 1, 6, 8, 9), accents=(4, 12), drum=lambda rng: unit(anvil(320, 0.08)[:17640] + 0.7 * snare(rng, 150, 0.05)),
    bass=iron_bass, own=plate, chord=(12, 13, 19), beat_low=38,
)
deep_choir = Boss(
    bars=48, steps=12, roots=notes("D2 F2 G2 A2 D2 C2 Bb1 A1"), figure=(0, None, 0, 7, None, 0, 12, None, 7, 0, 3, 5),
    kicks=(0, 6), accents=(3, 9), drum=lambda rng: tom(rng, 95, 0.1), bass=organ_bass, own=hymn, chord=(12, 19, 24), beat_low=40, busy=rattle,
)
gavel = Boss(
    bars=40, steps=16, roots=notes("F#2 F#2 G2 E2 F#2 D2 C#2 C#2"), figure=(0, 12, 0, 0, 12, 0, 1, 0, 0, 12, 0, 0, 13, 12, 7, 1),
    kicks=(0, 4, 8, 12), accents=(4, 10, 12, 15), drum=lambda rng: snare(rng, 210, 0.04), bass=step_bass, own=rotor, chord=(12, 18, 25), beat_low=48,
)

SUITES = {
    "den_mother": den_mother.suite(),
    "roost_alpha": roost_alpha.suite(),
    "foreman": foreman.suite(),
    "deep_choir": deep_choir.suite(),
    "gavel": gavel.suite(),
}
