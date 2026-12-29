"""Noise that repeats without a seam and gives the same bits on every machine.

Only +, -, *, / and sqrt are used on arrays, because those are exact everywhere, while sin or
pow can differ in the last bit between processors. RandomState is frozen by numpy for good.
"""

import numpy as np


def rng(seed: int) -> np.random.RandomState:
    return np.random.RandomState(seed & 0x7FFFFFFF)


def smooth(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def _axis(length: int, cells: int):
    at = (np.arange(length) + 0.5) * cells / length
    low = np.floor(at).astype(int)
    return low % cells, (low + 1) % cells, at - low


def value(height: int, width: int, cell: float, seed: int, stretch: float = 1.0):
    """Smooth noise from 0 to 1 with features of about `cell` pixels, `stretch` times as wide."""
    rows = max(1, round(height / cell))
    columns = max(1, round(width / (cell * stretch)))
    lattice = rng(seed).random_sample((rows, columns))
    y0, y1, fy = _axis(height, rows)
    x0, x1, fx = _axis(width, columns)
    fy, fx = smooth(fy)[:, None], smooth(fx)[None, :]
    top = lattice[np.ix_(y0, x0)] * (1 - fx) + lattice[np.ix_(y0, x1)] * fx
    bottom = lattice[np.ix_(y1, x0)] * (1 - fx) + lattice[np.ix_(y1, x1)] * fx
    return top * (1 - fy) + bottom * fy


def fbm(height, width, cell, seed, octaves: int = 4, stretch: float = 1.0, gain: float = 0.5):
    """Layered noise, centred on 0.5 and spread over most of 0 to 1."""
    total, weight, amount = 0.0, 0.0, 1.0
    for octave in range(octaves):
        size = cell / 2**octave
        if size < 1.0:
            break
        total = total + amount * value(height, width, size, seed + octave * 101, stretch)
        weight += amount
        amount *= gain
    return np.clip((total / weight - 0.5) * 1.6 + 0.5, 0.0, 1.0)


def cells(height, width, cell, seed):
    """Distance to the nearest and second nearest random point, and a random number per point."""
    rows, columns = max(3, round(height / cell)), max(3, round(width / cell))
    random = rng(seed).random_sample((3, rows, columns))
    step_y, step_x = height / rows, width / columns
    y = np.arange(height)[:, None] + 0.5
    x = np.arange(width)[None, :] + 0.5
    row = np.floor(y / step_y).astype(int)
    column = np.floor(x / step_x).astype(int)
    near = np.full((height, width), 1e9)
    second = near.copy()
    tag = np.zeros((height, width))
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            r, c = (row + dy) % rows, (column + dx) % columns
            py = (row + dy + 0.1 + 0.8 * random[0][r, c]) * step_y
            px = (column + dx + 0.1 + 0.8 * random[1][r, c]) * step_x
            distance = np.sqrt((x - px) ** 2 + (y - py) ** 2)
            closer = distance < near
            second = np.where(closer, near, np.minimum(second, distance))
            tag = np.where(closer, random[2][r, c], tag)
            near = np.where(closer, distance, near)
    return near, second, tag


def blur(image, radius: int, wrap: bool = False):
    """Three box blurs, which is close to a Gaussian."""
    if radius < 1:
        return image
    width = 2 * radius + 1
    for axis in (0, 1, 0, 1, 0, 1):
        pads = [(0, 0), (0, 0)]
        pads[axis] = (radius + 1, radius)
        padded = np.pad(image, pads, mode="wrap" if wrap else "edge")
        total = np.cumsum(padded, axis=axis)
        high = np.take(total, range(width, total.shape[axis]), axis=axis)
        low = np.take(total, range(0, total.shape[axis] - width), axis=axis)
        image = (high - low) / width
    return image
