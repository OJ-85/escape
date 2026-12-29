"""Two channels: places in front of the listener, rooms that sound different to each ear, and the
high layer of air, breath and scrape that music and background beds share.

A wide signal is an array of two rows. Everything here is circular, like synth.py, so loops stay
without a seam.
"""

import zlib
from collections.abc import Callable
from dataclasses import dataclass

import numpy as np
from synth import RATE, curve, decay, drive, filtered, noise, resonant, struck, times, tone, unit, wobble

Rng = np.random.Generator

# Below this the two sides are the same. Ears cannot place it, and small speakers would lose it.
CENTRE_BELOW = 170.0
# From this gain on a part is the pulse or the lead, and stays in the middle.
CENTRE_GAIN = 0.5
SPREAD = 0.75
WANDERS_FROM = 4.0


def place_of(part: np.ndarray, gain: float) -> float:
    """From -1, left, to 1, right. The same note always comes from the same place."""
    if gain >= CENTRE_GAIN:
        return 0.0
    return SPREAD * (zlib.crc32(part[:4000].tobytes()) % 2001 / 1000 - 1)


def sides(part: np.ndarray, place: float | np.ndarray) -> np.ndarray:
    """Equal power, so that a sound is as loud at the side as in the middle."""
    angle = (place + 1) * np.pi / 4
    return np.sqrt(2) * np.stack([np.cos(angle) * part, np.sin(angle) * part])


def placed(part: np.ndarray, gain: float, whole: int) -> np.ndarray:
    """Short notes stand still. Long ones drift across, and a bed as long as the loop comes back."""
    place = place_of(part, gain)
    if len(part) == whole:
        return sides(part, SPREAD * 0.7 * np.sin(2 * np.pi * 3 * np.arange(whole) / whole + 2 * place))
    if len(part) >= WANDERS_FROM * RATE and place != 0.0:
        return sides(part, np.linspace(place, -place * 0.4, len(part)))
    return sides(part, place)


class Stage:
    """A loop with two sides. What hangs over the end comes back in at the start."""

    def __init__(self, seconds: float) -> None:
        self.sound = np.zeros((2, round(seconds * RATE)))

    def add(self, at: float, gain: float, part: np.ndarray) -> None:
        whole = self.sound.shape[1]
        first = round(at * RATE) % whole
        part = gain * (part if part.ndim == 2 else placed(part, gain, whole))
        while part.shape[1] > 0:
            here = part[:, : whole - first]
            self.sound[:, first : first + here.shape[1]] += here
            part, first = part[:, here.shape[1] :], 0


def mix_wide(seconds: float, *parts: tuple[float, float, np.ndarray]) -> np.ndarray:
    """Like mix_loop, with a place for every part."""
    stage = Stage(seconds)
    for start, gain, part in parts:
        stage.add(start, gain, part)
    return stage.sound


def hall(rng: Rng, signal: np.ndarray, half: float, wet: float) -> np.ndarray:
    """Like space, but the room answers each ear with a tail of its own."""
    seconds = signal.shape[-1] / RATE
    both = np.broadcast_to(signal, (2, signal.shape[-1]))
    middle = np.fft.rfft(both.mean(axis=0))
    result = []
    for side in both:
        tail = noise(rng, seconds, 120, 7500) * decay(seconds, half, 0.01)
        tail /= np.sqrt(np.sum(tail**2))
        source = 0.6 * middle + 0.4 * np.fft.rfft(side)
        result.append(side * (1 - wet) + np.fft.irfft(source * np.fft.rfft(tail), signal.shape[-1]) * wet)
    return np.stack(result)


def centred(signal: np.ndarray, width: float = 1.0) -> np.ndarray:
    """Takes the difference between the sides out of the bass, and may widen the rest."""
    middle, side = signal.mean(axis=0), (signal[0] - signal[1]) / 2
    side = width * filtered(side, CENTRE_BELOW)
    return np.stack([middle + side, middle - side])


def rms(signal: np.ndarray) -> float:
    return float(np.sqrt(np.mean(signal**2)))


def beside(signal: np.ndarray, layer: np.ndarray, decibels: float) -> np.ndarray:
    """Adds a layer that is this much quieter than the signal."""
    return signal + layer * rms(signal) * 10 ** (decibels / 20) / max(rms(layer), 1e-9)


# --- The high layer


def breath(rng: Rng, seconds: float) -> np.ndarray:
    """Air through a mouth that is held half open."""
    mouth = [(2300 * rng.uniform(0.85, 1.15), 700, 1.0), (3900 * rng.uniform(0.9, 1.1), 1100, 0.8), (6400, 1600, 0.4)]
    air = resonant(rng.standard_normal(round(seconds * RATE)), mouth)
    return unit(air) * curve(seconds, (0, 0), (seconds * 0.4, 1), (seconds * 0.55, 0.8), (seconds, 0)) ** 1.5


def scrape(rng: Rng, seconds: float) -> np.ndarray:
    """Something hard is drawn over something hard. It catches and slips."""
    slips = np.clip(wobble(rng, seconds, 22) + 0.3, 0, 1)
    base = rng.uniform(1700, 2600) * curve(seconds, (0, 1), (seconds, rng.uniform(0.8, 1.25)))
    squeal = tone(base * (1 + 0.02 * wobble(rng, seconds, 40))) + 0.6 * tone(2.41 * base)
    grit = noise(rng, seconds, 2200, 7800)
    return unit((0.35 * squeal + grit) * slips) * curve(seconds, (0, 0), (seconds * 0.6, 1), (seconds, 0))


def tick(rng: Rng) -> np.ndarray:
    return struck(0.12, rng.uniform(2400, 5200), [1, 1.53, 2.2], 0.01)


def air(rng: Rng, seconds: float, breaths: float, scrapes: float, ticks: float) -> np.ndarray:
    """A thin wind that comes and goes on each side, with single events given as counts a minute."""
    stage = Stage(seconds)
    t = times(seconds)
    for side, turns in ((0, 5), (1, 7)):
        hiss = noise(rng, seconds, 2200, 7500) * (0.55 + 0.45 * np.sin(2 * np.pi * turns * t / seconds + side))
        stage.sound[side] += 0.10 * hiss
    for rate, gain, make in ((breaths, 0.32, lambda: breath(rng, rng.uniform(1.2, 2.6))),
                             (scrapes, 0.16, lambda: scrape(rng, rng.uniform(0.7, 2.2))),
                             (ticks, 0.12, lambda: tick(rng))):
        for at in rng.uniform(0, seconds, round(rate * seconds / 60)):
            stage.add(at, gain * rng.uniform(0.5, 1), make())
    return stage.sound


def overtones(signal: np.ndarray) -> np.ndarray:
    """What the bass sounds like on a laptop: its overtones, without the bass."""
    low = filtered(signal.mean(axis=0), 35, 190)
    return filtered(drive(low, 7.0), 230, 2600)


# --- Finishing


@dataclass
class Finish:
    high: float  # the high layer, in dB against the music
    warm: float  # the overtones of the bass, in dB against the music
    events: tuple[float, float, float]  # breaths, scrapes and ticks in a minute
    bass: float = 1.0  # how much is kept below 150 Hz
    width: float = 1.0


FINISH = {
    "explore": Finish(-23.0, -30.0, (5, 1.5, 4)),
    "tension": Finish(-20.0, -15.0, (10, 5, 10)),
    "chase": Finish(-17.0, -6.0, (26, 14, 0), 0.72, 1.7),
    "siege": Finish(-18.0, -6.0, (18, 12, 6), 0.6, 1.4),
}


def finished(rng: Rng, signal: np.ndarray, layer: str) -> np.ndarray:
    """What every piece of music gets at the end."""
    how = FINISH[layer]
    signal = centred(np.broadcast_to(signal, (2, signal.shape[-1])), how.width)
    signal = beside(signal, sides(overtones(signal), 0.0), how.warm)
    signal = signal - (1 - how.bass) * filtered(signal, 0, 150)
    return beside(signal, air(rng, signal.shape[1] / RATE, *how.events), how.high)


def bed(rng: Rng, recipe: Callable[[Rng], np.ndarray]) -> np.ndarray:
    """Two takes of a background, one more to the left and one more to the right."""
    left, right = recipe(rng), recipe(rng)
    return centred(np.stack([0.85 * left + 0.3 * right, 0.3 * left + 0.85 * right]))
