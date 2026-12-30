"""What makes one den unlike another: passages grown shut, holes in the floor, what lies at the
bottom of them, and the laundry of the Hotel Calder."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..registry import sprite
from ..shapes import box, circle, ellipse, segment, turned
from .dens import SINEW, WET, _around, _Vessels

SHEET = (0.74, 0.72, 0.66)


@sprite("dens.plug", 176, 176)
def plug(c):
    """One clump of what closes a passage. Clumps overlap, so each has frayed ends."""
    random = c.random()
    c.colour[:] = np.array(p.BLOOD_DARK) * 0.6
    c.alpha = smooth(-c.rough(circle(c.x, c.y, 0, 0, 74), 14, 26) / 14) * 0.9
    under = _Vessels(c, random)
    for x, y in _around(13, random):
        under.grow(x * 8, y * 8, x, y, 78, 10 + 5 * random.random_sample(), 2, 0.9)
    under.paint(SINEW, 1.2, shine=0.7)
    for x, y, size in ((-20, -14, 25), (24, 8, 22), (-6, 28, 19), (12, -34, 15)):
        skin = c.rough(ellipse(c.x, c.y, x, y, size, size * 0.8), 3, 10)
        c.paint(skin, p.BONE_SHADE, lift=13, bevel=15, grain=0.2, shine=0.9)
        c.tint(np.clip(1.0 - np.abs(skin + 5) / 4, 0.0, 1.0), WET, 0.6)
    over = _Vessels(c, random)
    for x, y in _around(8, random):
        over.grow(x * -46, y * -46, x, y, 104, 5.5, 1, 0.8)
    over.paint(p.BONE_SHADE, 1.1, shine=0.6)
    c.finish(outline=0.7, shadow=0.8, reach=8)


@sprite("dens.shaft", 192, 192)
def shaft(c):
    """A hole broken through the floor. The far side of the dark has an edge of light."""
    rim = c.rough(ellipse(c.x, c.y, 0, 0, 84, 78), 11, 26)
    c.paint(rim, p.CONCRETE, lift=5, bevel=6, grain=0.45)
    hole = c.rough(ellipse(c.x, c.y, 2, 2, 64, 58), 9, 18)
    c.paint(hole, np.array(p.INK) * 0.22, lift=-26, bevel=9)
    for turn, length in ((12, 26), (75, 18), (140, 30), (205, 20), (262, 28), (318, 17)):
        # The iron that was in the concrete, bent downwards.
        x, y = turned(1.0, 0.0, turn)
        c.paint(segment(c.x, c.y, x * 66, y * 60, x * (66 - length), y * (60 - length) + 4, 2.6, 1.6), p.RUST, lift=4, bevel=2, grain=0.3)
    c.tint(smooth((c.noise(20, 4) - 0.55) * 7) * (hole > 0), p.BLOOD_DARK, 0.5)
    c.grime(0.4, 22)
    c.finish(outline=0.6, shadow=0.5)


@sprite("dens.landing", 192, 192)
def landing(c):
    """Below a hole: what fell down with the floor."""
    random = c.random()
    dust = c.rough(circle(c.x, c.y, 0, 0, 78), 18, 30)
    c.colour[:] = np.array(p.CONCRETE) * 0.62
    c.alpha = smooth(-dust / 34) * 0.6
    for _ in range(15):
        x, y = (random.random_sample(2) - 0.5) * 116
        size = 7 + 11 * random.random_sample()
        u, v = turned(c.x - x, c.y - y, 360 * random.random_sample())
        stone = c.rough(box(u, v, 0, 0, size * 1.7, size * 1.2, 2), 2, 8)
        c.paint(stone, np.array(p.CONCRETE) * (0.75 + 0.3 * random.random_sample()), lift=6, bevel=4, grain=0.4)
    c.grime(0.35, 20)
    c.finish(outline=0.6, shadow=0.7)


@sprite("dens.linen", 320, 256)
def linen(c):
    """What came down the laundry chute for a week, and nobody took away."""
    random = c.random()
    for index in range(11):
        x, y = (random.random_sample(2) - 0.5) * (150, 104)
        rx, ry = 44 + 34 * random.random_sample(2)
        u, v = turned(c.x - x, c.y - y, 180 * random.random_sample())
        cloth = c.rough(ellipse(u, v, 0, 0, rx, ry * 0.8), 11, 34)
        shade = 0.72 + 0.28 * index / 10
        c.paint(cloth, np.array(SHEET) * shade, lift=9, bevel=16, grain=0.1, shine=0.1)
        fold = np.clip(1.0 - np.abs(c.noise(34, 40 + index) - 0.5) * 16, 0.0, 1.0)
        c.relief -= fold * np.clip(-cloth / 6, 0.0, 1.0) * 3
    c.tint(smooth((c.noise(44, 5) - 0.6) * 8), p.BLOOD_DARK, 0.55)
    c.grime(0.4, 40)
    c.finish(outline=0.6, shadow=0.8, reach=10)


@sprite("dens.sheet", 128, 96)
def sheet(c):
    """A bed sheet on a line, seen from above: mostly its folds."""
    c.paint(segment(c.x, c.y, -64, 0, 64, 0, 1.4), p.STEEL_DARK, lift=20, bevel=2)
    wave = (c.noise(26, 3) - 0.5) * 34
    cloth = np.maximum(np.abs(c.y - wave) - 11, np.abs(c.x) - 65)
    c.paint(c.rough(cloth, 1.5, 12), SHEET, lift=17, bevel=9, grain=0.1, shine=0.1)
    c.tint(smooth((c.noise(30, 5) - 0.62) * 9), p.BLOOD_DARK, 0.6)
    c.tint(smooth((c.noise(18, 6) - 0.5) * 5), p.DIRT, 0.25)
    c.finish(outline=0.55, shadow=0.9, reach=12)


@sprite("dens.yellow_hat", 48, 48)
def yellow_hat(c):
    """A pump man's hard hat."""
    c.paint(ellipse(c.x, c.y, 2, 0, 19, 15), p.HAZARD, lift=9, bevel=9, grain=0.2, shine=0.5)
    c.paint(ellipse(c.x, c.y, 15, 0, 6, 11), p.HAZARD, lift=2, bevel=3, grain=0.2, shine=0.4)
    for y in (-5, 0, 5):
        c.paint(segment(c.x, c.y, -11, y, 11, y, 1.1), np.array(p.HAZARD) * 0.8, lift=2, bevel=1)
    c.grime(0.5, 10)
    c.finish(outline=0.7, shadow=0.7)


@sprite("dens.boiler", 288, 176)
def boiler(c):
    """The boiler of an old house, on its side: the drum, its hoops, the fire door and the pipes."""
    for x in (-66, 0, 66):
        c.paint(box(c.x, c.y, x, 0, 16, 118, 2), p.CONCRETE, lift=4, bevel=3, grain=0.4)
    for y in (-38, 38):
        c.paint(segment(c.x, c.y, 60, y, 136, y, 6), p.RUST, lift=9, bevel=6, grain=0.3, shine=0.2)
    c.paint(box(c.x, c.y, -8, 0, 212, 96, 40), p.STEEL_DARK, lift=26, bevel=44, grain=0.3, shine=0.35)
    for x in (-78, -30, 18, 66):
        c.paint(box(c.x, c.y, x, 0, 9, 100, 3), p.RUST, lift=4, bevel=3, grain=0.4)
    c.paint(box(c.x, c.y, -112, 0, 22, 62, 5), np.array(p.STEEL_DARK) * 0.7, lift=8, bevel=5, grain=0.4)
    c.paint(box(c.x, c.y, -121, 0, 8, 34, 2), np.array(p.INK) * 0.5, lift=2, bevel=2)
    c.paint(circle(c.x, c.y, 42, 0, 15), p.STEEL_DARK, lift=9, bevel=6, grain=0.2, shine=0.5)
    c.tint(smooth((c.noise(26, 4) - 0.5) * 7), p.RUST, 0.6)
    c.grime(0.5, 26)
    c.finish(outline=0.7, shadow=0.9, reach=10)
