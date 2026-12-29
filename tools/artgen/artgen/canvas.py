"""A picture with colour, coverage, height and shine, painted shape by shape."""

import numpy as np

from . import noise
from .palette import INK


class Canvas:
    """Coordinates are pixels from the centre, x to the right and y down."""

    def __init__(self, width: int, height: int, seed: int, wrap: bool = False):
        self.width, self.height, self.seed, self.wrap = width, height, seed, wrap
        self.x = np.broadcast_to(np.arange(width) + 0.5 - width / 2, (height, width))
        self.y = np.broadcast_to((np.arange(height) + 0.5 - height / 2)[:, None], (height, width))
        self.colour = np.zeros((height, width, 3)) + np.array(INK)
        self.alpha = np.zeros((height, width))
        self.relief = np.zeros((height, width))
        self.shine = np.zeros((height, width))
        self.unlit = False
        self._count = 0

    # --- Sources of texture

    def noise(self, cell: float, octaves: int = 4, stretch: float = 1.0):
        self._count += 1
        seed = self.seed * 7919 + self._count * 104729
        return noise.fbm(self.height, self.width, cell, seed, octaves, stretch)

    def cells(self, cell: float):
        self._count += 1
        seed = self.seed * 7919 + self._count * 104729
        return noise.cells(self.height, self.width, cell, seed)

    def random(self) -> np.random.RandomState:
        self._count += 1
        return noise.rng(self.seed * 7919 + self._count * 104729)

    def rough(self, distance, amount: float, cell: float = 8.0):
        """Makes the edge of a shape uneven."""
        return distance + (self.noise(cell, 3) - 0.5) * 2.0 * amount

    # --- Painting

    def paint(self, distance, colour, lift=0.0, bevel=0.0, grain=0.0, shine=0.0, soft=1.0, cover=1.0):
        """Paints a solid shape. It rises `lift` pixels over a rounded edge `bevel` wide."""
        mask = np.clip(0.5 - distance / soft, 0.0, 1.0) * cover
        shade = np.array(colour)
        if grain > 0.0:
            wear = (self.noise(18.0, 5) - 0.5) * 2.0 * grain
            shade = np.clip(shade * (1.0 + wear[..., None]), 0.0, 1.0)
        self.colour = self.colour + (shade - self.colour) * mask[..., None]
        self.alpha = self.alpha + (1.0 - self.alpha) * mask
        rise = lift
        if bevel > 0.0:
            t = np.clip(-distance / bevel, 0.0, 1.0)
            rise = lift * np.sqrt(np.maximum(1.0 - (1.0 - t) ** 2, 0.0))
        base = float(self.relief[mask > 0.5].max()) if lift and (mask > 0.5).any() else self.relief
        self.relief = self.relief + (base + rise - self.relief) * mask
        self.shine = self.shine + (shine - self.shine) * mask
        return mask

    def tint(self, mask, colour, amount: float = 1.0):
        """Stains what is there, without adding coverage."""
        strength = np.clip(mask, 0.0, 1.0)[..., None] * amount
        self.colour = self.colour + (np.array(colour) - self.colour) * strength

    def shade(self, factor):
        """Multiplies the colour. Below 1 is darker."""
        self.colour = np.clip(self.colour * np.asarray(factor)[..., None], 0.0, 1.0)

    def carve(self, distance, depth: float, dark: float = 0.5, width: float = 1.5):
        """A groove along the edge of a shape: a panel gap, a seam or a crack."""
        line = np.clip(1.0 - np.abs(distance) / width, 0.0, 1.0)
        self.relief = self.relief - depth * line
        self.shade(1.0 - dark * line)

    def scratches(self, count: int, colour, amount: float, length: float = 30.0, within=None):
        random = self.random()
        for _ in range(count):
            ax = (random.random_sample() - 0.5) * self.width
            ay = (random.random_sample() - 0.5) * self.height
            bx = ax + (random.random_sample() - 0.5) * 2.0 * length
            by = ay + (random.random_sample() - 0.5) * 2.0 * length
            dx, dy = bx - ax, by - ay
            along = np.clip(
                ((self.x - ax) * dx + (self.y - ay) * dy) / max(dx * dx + dy * dy, 1e-9), 0.0, 1.0
            )
            distance = np.sqrt((self.x - ax - along * dx) ** 2 + (self.y - ay - along * dy) ** 2)
            mask = np.clip(1.0 - distance, 0.0, 1.0)
            self.tint(mask if within is None else mask * within, colour, amount)

    def grime(self, amount: float, cell: float = 40.0, colour=INK):
        """Dirt that gathers in patches and in the low places."""
        patches = noise.smooth((self.noise(cell, 5) - 0.45) * 2.5)
        low = np.clip((noise.blur(self.relief, 4, self.wrap) - self.relief) * 0.4, 0.0, 1.0)
        self.tint(np.clip(patches * 0.7 + low, 0.0, 1.0), colour, amount)

    # --- Finishing

    def finish(self, outline: float = 0.55, shadow: float = 0.0, reach: int = 10):
        """Darkens crevices and the rim, and lays a soft contact shadow under the shape."""
        crevice = np.clip((noise.blur(self.relief, 5, self.wrap) - self.relief) * 0.12, 0.0, 0.6)
        edge = np.clip((self.relief - noise.blur(self.relief, 2, self.wrap)) * 0.10, 0.0, 0.25)
        self.shade((1.0 - crevice) * (1.0 + edge))
        if self.wrap:
            return self
        if outline > 0.0:
            inner = noise.blur(self.alpha, 2)
            self.shade(1.0 - outline * np.clip((1.0 - inner) * 2.0, 0.0, 1.0))
        if shadow > 0.0:
            halo = np.clip(noise.blur(self.alpha, reach) * 1.5, 0.0, 1.0) * shadow
            total = self.alpha + halo * (1.0 - self.alpha)
            share = np.where(total > 0.0, self.alpha / np.maximum(total, 1e-6), 1.0)
            ink = np.array(INK) * 0.4
            self.colour = ink + (self.colour - ink) * share[..., None]
            self.alpha = total
        return self

    def bake(self):
        """Paints in light from the top left, for pictures that no lamp in the game will light."""
        r = noise.blur(self.relief * np.clip(self.alpha * 2.0, 0.0, 1.0), 1)
        padded = np.pad(r, 1, mode="edge")
        dx = (padded[1:-1, 2:] - padded[1:-1, :-2]) * 0.32
        dy = (padded[2:, 1:-1] - padded[:-2, 1:-1]) * 0.32
        length = np.sqrt(dx * dx + dy * dy + 1.0)
        # The light comes from (-0.45, -0.60, 0.66).
        facing = np.clip((0.45 * dx + 0.60 * dy + 0.66) / length, 0.0, 1.0)
        self.shade(0.45 + 1.05 * facing)
        gleam = facing * facing
        gleam = gleam * gleam
        gleam = gleam * gleam
        self.colour = np.clip(self.colour + (0.75 * gleam * self.shine)[..., None], 0.0, 1.0)

    def normals(self, strength: float = 0.34):
        """Slopes of the relief at half size, as an OpenGL normal map (green points up)."""
        r = self.relief * np.clip(self.alpha * 2.0, 0.0, 1.0)
        r = (r[0::2, 0::2] + r[1::2, 0::2] + r[0::2, 1::2] + r[1::2, 1::2]) / 4.0
        if self.wrap:
            dx = np.roll(r, -1, 1) - np.roll(r, 1, 1)
            dy = np.roll(r, -1, 0) - np.roll(r, 1, 0)
        else:
            padded = np.pad(r, 1, mode="edge")
            dx = padded[1:-1, 2:] - padded[1:-1, :-2]
            dy = padded[2:, 1:-1] - padded[:-2, 1:-1]
        nx, ny = -dx * strength * 0.5, dy * strength * 0.5
        length = np.sqrt(nx * nx + ny * ny + 1.0)
        return np.stack([nx / length, ny / length, 1.0 / length], axis=-1) * 0.5 + 0.5
