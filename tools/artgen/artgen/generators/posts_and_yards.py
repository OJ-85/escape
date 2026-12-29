"""Things for the last two regions: the posts of the Buffer and the yards of Coldwater Valley."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import box, circle, ellipse, polygon, segment, turned

OLIVE = rgb("565b43")
COPPER = rgb("8a5a3a")


def _rust(c, amount: float, more: float = 0.58, cell: float = 36):
    c.tint(smooth((c.noise(cell, 5) - more) * 6), p.RUST, amount)


# --- The Buffer


@sprite("buffer.watchtower", 384, 384)
def watchtower(c):
    """Four legs, a cabin with sandbags, and a searchlight on its corner."""
    for x in (-1, 1):
        for y in (-1, 1):
            c.paint(segment(c.x, c.y, x * 110, y * 110, x * 172, y * 172, 8), p.STEEL_DARK, lift=8, bevel=5, shine=0.4)
            c.paint(box(c.x, c.y, x * 170, y * 170, 32, 32, 3), p.CONCRETE, lift=6, bevel=4, grain=0.2)
    c.paint(box(c.x, c.y, 0, 0, 304, 304, 4), p.STEEL_DARK, lift=16, bevel=4, grain=0.2)
    grate = np.maximum(np.abs(c.x % 14 - 7) - 3, box(c.x, c.y, 0, 0, 292, 292))
    c.paint(grate, p.INK, lift=-3)
    for side in range(4):
        u, v = turned(c.x, c.y, side * 90)
        c.paint(box(u, v, 0, -147, 304, 7, 2), p.STEEL, lift=14, bevel=3, shine=0.5)
        for index in range(7):
            a, b = turned(u + 108 - index * 36, v + 122, (index * 37 + side * 13) % 11 - 5)
            c.paint(c.rough(box(a, b, 0, 0, 38, 26, 10), 1.4, 11), p.LINEN, lift=12, bevel=11, grain=0.25)
    c.paint(box(c.x, c.y, 0, 0, 196, 196, 5), OLIVE, lift=34, bevel=8, grain=0.2, shine=0.25)
    for x in range(-72, 73, 36):
        c.carve(np.maximum(np.abs(c.x - x), box(c.x, c.y, 0, 0, 184, 184)), 2.5, 0.35, 2)
    # A number that a pilot can read.
    for shape in (segment(c.x, c.y, -38, -34, -38, 34, 6), segment(c.x, c.y, 8, -34, 40, -34, 6),
                  segment(c.x, c.y, 40, -34, 14, 34, 6)):
        c.paint(shape, p.PAINT, grain=0.3, cover=0.75)
    u, v = turned(c.x - 134, c.y - 134, 45)
    c.paint(circle(u, v, 0, 0, 27), p.STEEL_DARK, lift=20, bevel=7, shine=0.5)
    c.paint(box(u, v, 24, 0, 12, 44, 3), p.LINEN, lift=5, bevel=3, shine=1.0)
    _rust(c, 0.55, 0.62, 40)
    c.grime(0.4, 80, p.DIRT)
    c.finish(shadow=0.85, reach=12)


@sprite("buffer.barrier", 384, 128)
def barrier(c):
    """A cast concrete barrier: a wide foot, a narrow top and a lifting eye at each end."""
    c.paint(c.rough(box(c.x, c.y, 0, 0, 356, 92, 6), 1.6, 20), p.CONCRETE, lift=10, bevel=8, grain=0.25)
    c.paint(c.rough(box(c.x, c.y, 0, 0, 350, 46, 4), 1.2, 16), p.CONCRETE, lift=22, bevel=12, grain=0.22)
    top = box(c.x, c.y, 0, 0, 344, 24, 2)
    c.paint(top, p.CONCRETE, lift=5, bevel=3, grain=0.2)
    slant = np.clip(np.abs((c.x + c.y + 400) % 56 - 28) - 13, 0, 1) * np.clip(0.5 - top, 0, 1)
    c.tint(slant * smooth((c.noise(30, 4) - 0.34) * 6), p.HAZARD, 0.8)
    for x in (-132, 132):
        c.paint(np.abs(circle(c.x, c.y, x, 0, 9)) - 2.6, p.RUST, lift=6, bevel=2, grain=0.2)
    chip = c.rough(circle(c.x, c.y, 176, -34, 20), 6, 10)
    c.tint(np.clip(0.5 - chip, 0, 1), p.GRAVEL, 0.7)
    for ax, ay, bx, by in ((-60, -44, -44, 20), (70, 44, 58, -12)):
        c.carve(c.rough(segment(c.x, c.y, ax, ay, bx, by, 0.6), 3, 9), 3, 0.5, 1.6)
    c.grime(0.45, 60, p.DIRT)
    c.finish(shadow=0.8, reach=8)


@sprite("buffer.guard_booth", 256, 256)
def guard_booth(c):
    c.paint(box(c.x, c.y, 0, 0, 236, 236, 4), p.CONCRETE, lift=6, bevel=4, grain=0.25)
    c.paint(box(c.x, c.y, -6, 0, 204, 204, 5), p.STEEL, lift=30, bevel=6, grain=0.15, shine=0.3)
    c.paint(box(c.x, c.y, -6, 0, 180, 180, 3), OLIVE, lift=4, bevel=4, grain=0.25, shine=0.2)
    for y in (-60, -20, 20, 60):
        c.carve(np.maximum(np.abs(c.y - y), np.abs(c.x + 6) - 88), 2.5, 0.35, 2)
    c.paint(box(c.x, c.y, -44, -40, 58, 50, 4), p.PLASTER, lift=14, bevel=4, grain=0.15, shine=0.3)
    for y in range(-56, -20, 8):
        c.carve(np.maximum(np.abs(c.y - y), np.abs(c.x + 44) - 22), 2, 0.5, 1.6)
    c.paint(segment(c.x, c.y, 52, 58, 52, 58, 8), p.STEEL_DARK, lift=10, bevel=5, shine=0.5)
    c.paint(segment(c.x, c.y, 52, 58, 84, 18, 1.8), p.STEEL, lift=8, bevel=1.5, shine=0.8)
    c.paint(box(c.x, c.y, 110, 0, 14, 76, 3), p.HAZARD, lift=9, bevel=4, grain=0.2)
    _rust(c, 0.65, 0.60, 34)
    c.grime(0.45, 70, p.DIRT)
    c.finish(shadow=0.85, reach=10)


# --- Coldwater Valley


@sprite("coldwater.altar", 256, 128)
def altar(c):
    """A plain table. The cloth is the church's, the candles and the bones are the Choir's."""
    c.paint(box(c.x, c.y, 0, 0, 228, 92, 3), p.WOOD_DARK, lift=20, bevel=4, grain=0.35)
    cloth = c.rough(box(c.x, c.y, 0, 0, 118, 104, 3), 1.6, 14)
    c.paint(cloth, p.LINEN, lift=3, bevel=3, grain=0.18)
    c.relief += (c.noise(18, 3, stretch=0.4) - 0.5) * 5 * np.clip(-cloth, 0, 1)
    for value in (-40, 40):
        c.tint(np.clip(2.6 - np.abs(c.y - value), 0, 1) * np.clip(-cloth, 0, 1), p.HAZARD, 0.55)
    for x, y, r in ((-92, -24, 9), (-78, 16, 7), (-98, 22, 6), (92, 20, 9), (80, -22, 7), (98, -6, 6)):
        c.paint(c.rough(circle(c.x, c.y, x, y, r + 5), 2.5, 6), p.PAINT, lift=2, bevel=2, grain=0.1)
        c.paint(circle(c.x, c.y, x, y, r), p.PAINT, lift=11, bevel=4, grain=0.1, shine=0.3)
        c.paint(circle(c.x, c.y, x, y, 1.8), p.INK, lift=2)
    for angle in range(0, 360, 45):
        u, v = turned(c.x, c.y, angle + 12)
        c.paint(segment(u, v, 9, 0, 33, 0, 2.6, 1.4), p.BONE, lift=5, bevel=2, grain=0.15)
    c.paint(circle(c.x, c.y, 0, 0, 10), p.BLOOD_DARK, lift=3, bevel=3, shine=0.7)
    c.grime(0.35, 40)
    c.finish(shadow=0.75, reach=7)


@sprite("coldwater.vat", 256, 256)
def vat(c):
    """A copper-bellied milk vat with its lid half off."""
    c.paint(circle(c.x, c.y, 0, 0, 114), p.STEEL, lift=22, bevel=9, grain=0.12, shine=0.8)
    c.paint(circle(c.x, c.y, 0, 0, 98), COPPER, lift=-8, bevel=5, grain=0.2, shine=0.6)
    milk = circle(c.x, c.y, 0, 0, 90)
    c.paint(milk, rgb("4e4d3a"), lift=-6, grain=0.3, shine=0.9)
    near, second, tag = c.cells(20)
    skin_ = np.clip(1.4 - (second - near) / 3, 0, 1) * (c.noise(50, 3) > 0.5)
    c.tint(skin_ * np.clip(-milk, 0, 1), p.LINEN, 0.45)
    lid = np.maximum(circle(c.x, c.y, -14, -8, 100), -(c.x * 0.35 + c.y + 8) * -1.0)
    c.paint(lid, p.STEEL, lift=26, bevel=6, grain=0.15, shine=0.9)
    c.paint(segment(c.x, c.y, -44, -56, 8, -66, 5), p.STEEL_DARK, lift=9, bevel=4, shine=0.7)
    c.paint(box(c.x, c.y, 70, 60, 58, 30, 4), p.STEEL_DARK, lift=24, bevel=5, shine=0.5)
    for angle in (20, 140, 260):
        u, v = turned(c.x, c.y, angle)
        c.paint(box(u, v, 116, 0, 16, 22, 3), p.STEEL_DARK, lift=6, bevel=4)
    _rust(c, 0.5, 0.63, 30)
    c.grime(0.3, 60)
    c.finish(shadow=0.8, reach=9)


@sprite("coldwater.pit_prop", 384, 56)
def pit_prop(c):
    """The crossbeam of a pit frame, on two posts."""
    beam = c.rough(box(c.x, c.y, 0, 0, 368, 30, 4), 1.8, 24)
    c.paint(beam, p.WOOD_DARK, lift=20, bevel=9, grain=0.4)
    c.relief += np.clip(-beam, 0, 1) * c.noise(7, 4, stretch=12) * 6
    for x in (-160, 160):
        c.paint(circle(c.x, c.y, x, 0, 21), p.WOOD, lift=7, bevel=6, grain=0.35)
        for ring in (7, 13):
            c.carve(circle(c.x, c.y, x, 0, ring), 1.2, 0.35, 1.2)
        c.paint(box(c.x, c.y, x * 0.82, 0, 8, 40, 1), p.RUST, lift=4, bevel=2, grain=0.2)
    c.carve(c.rough(segment(c.x, c.y, -40, -12, 60, 9, 0.6), 2.4, 12), 3, 0.6, 1.8)
    c.grime(0.4, 40)
    c.finish(shadow=0.8, reach=6)


@sprite("coldwater.ore_chute", 384, 256)
def ore_chute(c):
    for x in (-130, 20, 150):
        c.paint(box(c.x, c.y, x, 0, 20, 226, 2), p.WOOD_DARK, lift=8, bevel=4, grain=0.35)
    body = polygon(c.x, c.y, [(-178, -104), (-178, 104), (60, 58), (172, 46), (172, -46), (60, -58)])
    c.paint(body, p.STEEL_DARK, lift=20, bevel=5, grain=0.25, shine=0.3)
    inner = body + 15
    c.paint(inner, p.STEEL, lift=-14, bevel=8, grain=0.3, shine=0.5)
    for y in (-30, -10, 14, 32):
        c.tint(np.clip(1.4 - np.abs(c.y - y * (1.3 - c.x / 500)), 0, 1) * np.clip(-inner, 0, 1), p.STEEL_DARK, 0.6)
    near, second, tag = c.cells(17)
    heap = np.clip(((-60 - c.x) / 50 + (c.noise(40, 3) - 0.5) * 2.4), 0, 1) * np.clip(-inner / 4, 0, 1)
    loose = (tag > 0.86) * np.clip(-inner / 4, 0, 1)
    stone = np.clip((second - near) / 4, 0, 1) * np.maximum(heap > 0.4, loose)
    c.tint(stone, p.TAR, 1.0)
    c.shade(1.0 + stone * (tag - 0.5) * 0.7)
    c.relief += stone * (6 + tag * 9)
    _rust(c, 0.75, 0.52, 34)
    c.grime(0.4, 60)
    c.finish(shadow=0.8, reach=9)


@sprite("coldwater.clothes_line", 512, 72)
def clothes_line(c):
    """From above, washing is a row of folded edges."""
    for x in (-240, 240):
        c.paint(box(c.x, c.y, x, 0, 12, 60, 2), p.WOOD_DARK, lift=10, bevel=3, grain=0.3)
        c.paint(circle(c.x, c.y, x, 0, 8), p.WOOD, lift=9, bevel=4, grain=0.3)
    for y in (-16, 16):
        c.paint(segment(c.x, c.y, -240, y, 240, y, 1.3), p.LINEN, lift=9, bevel=1)
    for x, y, wide, colour in ((-168, -16, 92, p.LINEN), (-54, -16, 60, p.CLOTH_BLUE), (30, -16, 44, p.CLOTH_BROWN),
                               (-110, 16, 78, p.PAINT), (76, 16, 108, p.LINEN), (178, -16, 58, p.DENIM)):
        fold = np.abs((c.x + 300) % 17 - 8.5) - 4
        strip = np.maximum(np.abs(c.x - x) - wide / 2, np.abs(c.y - y - fold * 0.5) - 6)
        c.paint(c.rough(strip, 1.2, 8), colour, lift=12, bevel=5, grain=0.2)
        for peg in (-0.38, 0.38):
            c.paint(box(c.x, c.y, x + peg * wide, y, 5, 13, 1), p.WOOD_PALE, lift=4, bevel=1)
    c.grime(0.4, 40, p.DIRT)
    c.finish(shadow=0.6, reach=7)


@sprite("coldwater.tyre_swing", 128, 128)
def tyre_swing(c):
    ring = np.sqrt((c.x / 1.0) ** 2 + (c.y / 0.72) ** 2)
    c.paint(np.abs(ring - 38) * 0.86 - 11, p.RUBBER, lift=14, bevel=10, grain=0.25, shine=0.25)
    for index in range(20):
        u, v = turned(c.x, c.y / 0.72, index * 18)
        c.carve(np.maximum(np.abs(v), np.abs(u - 47) - 5), 2, 0.4, 1.5)
    c.paint(c.rough(segment(c.x, c.y, 0, -28, 6, 6, 3), 0.8, 5), p.WOOD_PALE, lift=16, bevel=3, grain=0.3)
    c.paint(circle(c.x, c.y, 0, -26, 6), p.WOOD_PALE, lift=7, bevel=4, grain=0.3)
    c.finish(shadow=0.7, reach=7)
