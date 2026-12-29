"""Loudness as people hear it, after ITU-R BS.1770: weighted by frequency, in LUFS."""

import subprocess
import wave
from pathlib import Path

import numpy as np
from synth import RATE

MOMENT = round(0.4 * RATE)
HOP = round(0.1 * RATE)
SILENCE = -70.0


def weighting(count: int) -> np.ndarray:
    """The two filters of the standard, for 48000 Hz, as gains in the Fourier domain."""
    z = np.exp(-2j * np.pi * np.fft.rfftfreq(count, 1 / RATE) / 48000)
    shelf = (1.53512485958697 - 2.69169618940638 * z + 1.19839281085285 * z**2) / (
        1 - 1.69065929318241 * z + 0.73248077421585 * z**2)
    low_cut = (1 - 2 * z + z**2) / (1 - 1.99004745483398 * z + 0.99007225036621 * z**2)
    return np.abs(shelf * low_cut) ** 2


def moments(signal: np.ndarray) -> np.ndarray:
    """The loudness of every 0.4 seconds, ten times a second.

    One channel counts as if both speakers played it, so two channels are averaged.
    """
    if signal.ndim == 2:
        both = [10 ** (moments(side) / 10) for side in signal]
        return 10 * np.log10(np.mean(both, axis=0))
    if len(signal) < MOMENT:
        signal = np.pad(signal, (0, MOMENT - len(signal)))
    heard = np.fft.irfft(np.fft.rfft(signal) * np.sqrt(weighting(len(signal))), len(signal))
    energy = np.concatenate([[0.0], np.cumsum(heard**2)])
    starts = np.arange(0, len(signal) - MOMENT + 1, HOP)
    return -0.691 + 10 * np.log10(np.maximum((energy[starts + MOMENT] - energy[starts]) / MOMENT, 1e-10))


def loudest_moment(signal: np.ndarray) -> float:
    return max(float(moments(signal).max()), SILENCE)


def average(values: np.ndarray) -> float:
    return -0.691 + 10 * np.log10(np.mean(10 ** ((values + 0.691) / 10)))


def integrated(signal: np.ndarray) -> float:
    """The average, without the pauses."""
    values = moments(signal)
    values = values[values > SILENCE]
    if len(values) == 0:
        return SILENCE
    return float(average(values[values > average(values) - 10]))


def channels(path: Path) -> int:
    """Of an Ogg Vorbis file. Its first packet names them."""
    head = path.read_bytes()[:200]
    return head[head.index(b"\x01vorbis") + 11]


def read(path: Path) -> np.ndarray:
    """A row of samples, or two rows for a file with two channels."""
    if path.suffix == ".wav":
        with wave.open(str(path), "rb") as file:
            return np.frombuffer(file.readframes(file.getnframes()), "<i2") / 32768
    command = ["ffmpeg", "-loglevel", "error", "-i", str(path), "-f", "f32le", "-ar", str(RATE), "-"]
    samples = np.frombuffer(subprocess.run(command, capture_output=True, check=True).stdout, "<f4").astype(float)
    return samples.reshape(-1, 2).T if channels(path) == 2 else samples
