"""Walls, floors and roofs of Brennock, a city that was rich once and is seen from its roofs."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import tile
from ..shapes import box
from .ground import _base, _cracks, _hollow

FELT = rgb("46474a")
FELT_WORN = rgb("5a5a58")
TERRAZZO = rgb("78746a")
COPING = rgb("6c675d")


@tile("brennock.wall")
def wall(c):
    """Stone coping on brick: two rows of long stones, dark, as every wall top is."""
    _base(c, COPING, 0.36)
    x, y, tag = _hollow(c, 128, 64, 64)
    stone = c.rough(box(x, y, 0, 0, 124, 60, 4), 1.6, 10)
    c.shade(0.46 + tag * 0.14)
    gap = np.clip(stone + 2.2, 0, 3) / 3
    c.relief += np.clip(-stone / 7, 0, 1) * 4 - gap * 4
    c.tint(gap, p.INK, 0.75)
    c.tint(smooth((c.noise(46, 5) - 0.64) * 7), p.GRASS, 0.28)
    _cracks(c, 5, 12, 1.4, 2.0)
    c.grime(0.35, 70)
    c.finish()


@tile("brennock.floor", metres=6)
def floor(c):
    """Terrazzo of offices and shops between brass strips, dull with two months of dust."""
    _base(c, TERRAZZO, 0.16, 200)
    c.shade(np.full(c.alpha.shape, 0.80))
    for cell, colour, more in ((5, p.LINEN, 0.72), (6, p.STEEL_DARK, 0.74), (8, p.BRICK, 0.88)):
        near, _, tag = c.cells(cell)
        c.tint((tag > more) * np.clip(1.7 - near / 1.4, 0, 1), colour, 0.38)
    x, y, tag = _hollow(c, 192, 192)
    c.shade(0.95 + tag * 0.10)
    strip = np.clip(box(x, y, 0, 0, 191, 191, 0) + 2.0, 0, 1)
    c.tint(strip, p.PAINT_YELLOW, 0.32)
    c.shade(1.0 - strip * 0.35)
    c.relief -= strip * 1.5
    dust = smooth((c.noise(230, 5) - 0.42) * 4)
    c.tint(dust, p.DIRT, 0.14)
    _cracks(c, 5, 26, 1.3, 1.5)
    c.shine[:] = 0.05 + (1.0 - dust) * 0.22
    c.grime(0.22, 110)
    c.finish()


@tile("brennock.roof", metres=8)
def roof(c):
    """Felt in long sheets, lapped and patched, with grit that the rain has sorted."""
    _base(c, FELT, 0.20, 256)
    c.shade(1.0 + (c.noise(3, 1) - 0.5) * 0.26)
    x, y, tag = _hollow(c, 128, 1024)
    c.shade(0.93 + tag * 0.14)
    # Each sheet laps over the next one, so a seam is lit on one side and dark on the other.
    side = c.noise(60, 2) * 5 + x
    lap = np.clip(1.0 - np.abs(side + 58) / 3.0, 0, 1)
    c.relief += np.clip((side + 60) / 4, 0, 1) * 3.0
    c.tint(lap, p.INK, 0.6)
    tar = np.clip(1.0 - np.abs(side + 51) / (3.0 + c.noise(40, 3) * 5), 0, 1)
    c.tint(tar, p.TAR, 0.7)
    random = c.random()
    for _ in range(3):
        cx, cy = random.random_sample(2) * 1024 - 512
        width, height = 50 + random.random_sample(2) * 90
        u = (c.x - cx + 512) % 1024 - 512
        v = (c.y - cy + 512) % 1024 - 512
        patch = c.rough(box(u, v, 0, 0, width, height, 3), 1.5, 12)
        c.paint(patch, FELT_WORN if width > 95 else p.TAR, lift=3, bevel=3, grain=0.25, cover=0.45)
        c.tint(np.clip(1.0 - np.abs(patch - 2) / 4, 0, 1), p.INK, 0.45)
    # Water stands in shallow dips and leaves a pale rim of dust when it dries.
    dip = c.noise(330, 5)
    rim = np.clip(1.0 - np.abs(dip - 0.60) / 0.012, 0, 1)
    c.tint(rim, p.GRAVEL, 0.18)
    damp = smooth((dip - 0.60) * 22)
    c.shade(1.0 - damp * 0.08)
    near, _, stone = c.cells(9)
    grit = (stone > 0.86) * np.clip(1.8 - near / 1.6, 0, 1) * smooth((c.noise(120, 4) - 0.42) * 6)
    c.tint(grit, p.GRAVEL, 0.7)
    c.relief += grit * 1.6
    c.tint(smooth((c.noise(70, 5) - 0.74) * 10), p.GRASS, 0.25)
    c.shine[:] = 0.06 + damp * 0.28
    c.grime(0.18, 150)
    c.finish()
