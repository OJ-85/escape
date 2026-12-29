"""Building blocks for generated sounds. Signals are float arrays at RATE samples per second.

All filtering goes through the Fourier transform, which treats a signal as a circle. That is
why loops made with these functions have no seam.
"""

import numpy as np

RATE = 44100


def times(seconds: float) -> np.ndarray:
    return np.arange(round(seconds * RATE)) / RATE


def filtered(signal: np.ndarray, low: float = 0.0, high: float = 0.0, steep: int = 2) -> np.ndarray:
    """Keeps what lies between two frequencies. 0 means no limit on that side."""
    hertz = np.fft.rfftfreq(signal.shape[-1], 1 / RATE)
    gain = np.ones_like(hertz)
    if low > 0:
        ratio = (hertz / low) ** (2 * steep)
        gain *= np.sqrt(ratio / (1 + ratio))
    if high > 0:
        gain *= 1 / np.sqrt(1 + (hertz / high) ** (2 * steep))
    return np.fft.irfft(np.fft.rfft(signal) * gain, signal.shape[-1])


def resonant(signal: np.ndarray, peaks: list[tuple[float, float, float]]) -> np.ndarray:
    """Adds up resonances, each given as frequency, width and gain."""
    hertz = np.fft.rfftfreq(len(signal), 1 / RATE)
    gain = sum(g / (1 + ((hertz - f) / (w / 2)) ** 2) for f, w, g in peaks)
    return np.fft.irfft(np.fft.rfft(signal) * gain, len(signal))


def noise(rng: np.random.Generator, seconds: float, low: float = 0, high: float = 0) -> np.ndarray:
    return unit(filtered(rng.standard_normal(round(seconds * RATE)), low, high))


def unit(signal: np.ndarray) -> np.ndarray:
    """Scales the peak to 1."""
    peak = np.max(np.abs(signal))
    return signal / peak if peak > 0 else signal


def decay(seconds: float, half: float, attack: float = 0.002) -> np.ndarray:
    """A sharp start that then halves every `half` seconds."""
    t = times(seconds)
    return np.minimum(t / attack, 1.0) * 0.5 ** (t / half)


def curve(seconds: float, *points: tuple[float, float]) -> np.ndarray:
    """Straight lines between (time, value) points."""
    return np.interp(times(seconds), [p[0] for p in points], [p[1] for p in points])


def tone(hertz: np.ndarray, shape: str = "sine") -> np.ndarray:
    """An oscillator that follows a frequency given for every sample."""
    turns = np.cumsum(hertz) / RATE
    if shape == "sine":
        return np.sin(2 * np.pi * turns)
    if shape == "saw":
        return 2 * (turns % 1) - 1
    return np.where(turns % 1 < 0.5, 1.0, -1.0)


def sweep(seconds: float, start: float, end: float, shape: str = "sine") -> np.ndarray:
    return tone(np.geomspace(start, end, round(seconds * RATE)), shape)


def wobble(rng: np.random.Generator, seconds: float, hertz: float) -> np.ndarray:
    """Slow random movement between about -1 and 1."""
    return noise(rng, seconds, 0, hertz)


def struck(
    seconds: float, base: float, ratios: list[float], half: float, shimmer: float = 0.6
) -> np.ndarray:
    """A hit object: partials that die faster the higher they are."""
    result = np.zeros(round(seconds * RATE))
    for index, ratio in enumerate(ratios):
        envelope = decay(seconds, half / (1 + shimmer * index), 0.001)
        result += np.sin(2 * np.pi * base * ratio * times(seconds)) * envelope / (1 + index * 0.5)
    return unit(result)


def mix(seconds: float, *parts: tuple[float, float, np.ndarray]) -> np.ndarray:
    """Places parts, each given as start time, gain and signal. The overhang is cut off."""
    result = np.zeros(round(seconds * RATE))
    for start, gain, part in parts:
        first = round(start * RATE)
        length = min(len(part), len(result) - first)
        if length > 0:
            result[first : first + length] += gain * part[:length]
    return result


def mix_loop(seconds: float, *parts: tuple[float, float, np.ndarray]) -> np.ndarray:
    """Like mix, but the overhang comes back in at the start."""
    result = np.zeros(round(seconds * RATE))
    for start, gain, part in parts:
        first = round(start * RATE) % len(result)
        part = gain * part
        while len(part) > 0:
            here = part[: len(result) - first]
            result[first : first + len(here)] += here
            part, first = part[len(here) :], 0
    return result


def space(rng: np.random.Generator, signal: np.ndarray, half: float, wet: float) -> np.ndarray:
    """Circular reverb: the tail of a loop runs into its own start."""
    tail = noise(rng, len(signal) / RATE, 120, 5000) * decay(len(signal) / RATE, half, 0.01)
    tail /= np.sqrt(np.sum(tail**2))
    wash = np.fft.irfft(np.fft.rfft(signal) * np.fft.rfft(tail), len(signal))
    return signal * (1 - wet) + wash * wet


def drive(signal: np.ndarray, amount: float) -> np.ndarray:
    return np.tanh(unit(signal) * amount) / np.tanh(amount)


def crackle(rng: np.random.Generator, seconds: float, per_second: float, half: float) -> np.ndarray:
    """Random small clicks, for debris, fire and static."""
    result = np.zeros(round(seconds * RATE))
    for start in rng.uniform(0, seconds, rng.poisson(seconds * per_second)):
        length = rng.uniform(0.004, 0.02)
        grain = rng.standard_normal(round(length * RATE)) * decay(length, half)
        result = result + mix_loop(seconds, (start, rng.uniform(0.2, 1.0), grain))
    return unit(result)
