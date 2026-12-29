"""Homes, and the dens that the infected make of them. Sizes are true: 128 pixels are a metre."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..registry import sprite
from ..shapes import box, circle, ellipse, segment, turned


@sprite("world.toilet", 96, 128)
def toilet(c):
    c.paint(box(c.x, c.y, 0, -40, 66, 28, 5), p.PAINT, lift=18, bevel=5, grain=0.1, shine=0.6)
    c.paint(ellipse(c.x, c.y, 0, 10, 28, 38), p.PAINT, lift=12, bevel=6, grain=0.1, shine=0.6)
    c.paint(ellipse(c.x, c.y, 0, 13, 17, 25), p.STEEL_DARK, lift=-8, bevel=5, shine=0.9)
    c.paint(box(c.x, c.y, 18, -40, 12, 6, 2), p.STEEL, lift=3, bevel=2, shine=0.9)
    c.grime(0.5, 26, p.DIRT)
    c.finish(shadow=0.7, reach=5)


@sprite("world.bathtub", 256, 128)
def bathtub(c):
    c.paint(box(c.x, c.y, 0, 0, 232, 100, 14), p.PAINT, lift=16, bevel=6, grain=0.1, shine=0.6)
    basin = box(c.x, c.y, -4, 0, 196, 72, 26)
    c.paint(basin, p.LINEN, lift=-14, bevel=14, grain=0.1, shine=0.6)
    c.tint(np.clip(-basin / 14, 0, 1) * smooth((c.noise(60, 3) - 0.35) * 4), p.DIRT, 0.6)
    c.paint(segment(c.x, c.y, 108, 0, 82, 0, 5, 4), p.STEEL, lift=8, bevel=4, shine=0.9)
    c.paint(circle(c.x, c.y, 62, 0, 5), p.INK, lift=-2)
    c.grime(0.4, 50, p.DIRT)
    c.finish(shadow=0.7, reach=6)


@sprite("world.sink", 112, 96)
def sink(c):
    c.paint(box(c.x, c.y, 0, 0, 88, 66, 10), p.PAINT, lift=15, bevel=5, grain=0.1, shine=0.6)
    c.paint(ellipse(c.x, c.y, 0, 5, 32, 21), p.LINEN, lift=-9, bevel=9, shine=0.6)
    c.paint(segment(c.x, c.y, 0, -26, 0, -7, 4, 3), p.STEEL, lift=8, bevel=3, shine=0.9)
    c.paint(circle(c.x, c.y, 0, 6, 3.5), p.INK)
    c.grime(0.45, 26, p.DIRT)
    c.finish(shadow=0.65, reach=5)


@sprite("world.wardrobe", 256, 112, colour=p.WOOD)
@sprite("world.bookcase", 256, 80, colour=p.WOOD_DARK)
def wardrobe(c, colour):
    depth = c.height - 24
    c.paint(box(c.x, c.y, 0, 0, 236, depth, 2), colour, lift=24, bevel=4, grain=0.35)
    if colour is p.WOOD:
        c.carve(np.maximum(np.abs(c.x), np.abs(c.y) - depth / 2 + 4), 2, 0.5, 1.6)
        for x in (-9, 9):
            c.paint(circle(c.x, c.y, x, depth / 2 + 2, 4), p.STEEL, lift=5, bevel=3, shine=0.6)
    else:
        c.paint(box(c.x, c.y, 0, 5, 222, depth - 16, 0), p.INK, lift=-8)
        tones, tag = [p.RUST, p.CLOTH_BLUE, p.CLOTH_GREEN, p.LINEN, p.LEATHER], c.random().random_sample(26)
        for index in range(25):
            if tag[index] < 0.8:
                height = depth - 26 + tag[index] * 8
                c.paint(box(c.x, c.y, -103 + index * 8.6, 6, 7.4, height, 1), tones[int(tag[index] * 50) % 5], lift=12, bevel=2, grain=0.3)
    c.grime(0.4, 40)
    c.finish(shadow=0.75, reach=5)


@sprite("world.armchair", 144, 144)
def armchair(c):
    cloth = p.CLOTH_BROWN
    c.paint(box(c.x, c.y, 0, 4, 116, 108, 16), cloth, lift=12, bevel=12, grain=0.25)
    c.paint(box(c.x, c.y, 0, -44, 114, 28, 12), cloth, lift=14, bevel=12, grain=0.25)
    for x in (-48, 48):
        c.paint(box(c.x, c.y, x, 8, 24, 96, 11), cloth, lift=10, bevel=11, grain=0.25)
    c.paint(c.rough(box(c.x, c.y, 0, 14, 68, 78, 10), 1.5, 14), cloth, lift=7, bevel=10, grain=0.3)
    c.tint(smooth((c.noise(26, 4) - 0.66) * 9), p.LINEN, 0.5)
    c.grime(0.4, 36)
    c.finish(shadow=0.75, reach=6)


@sprite("world.television", 176, 96)
def television(c):
    """An old set on its stand. The screen faces down the picture."""
    c.paint(box(c.x, c.y, 0, 0, 152, 62, 3), p.WOOD_DARK, lift=10, bevel=3, grain=0.35)
    c.paint(box(c.x, c.y, 0, -4, 90, 44, 6), p.STEEL_DARK, lift=20, bevel=10, grain=0.15, shine=0.3)
    c.paint(box(c.x, c.y, 0, 20, 92, 9, 2), p.STEEL_DARK, lift=22, bevel=3, shine=0.3)
    c.paint(box(c.x, c.y, 0, 25, 80, 4, 1), p.GLASS, lift=2, shine=1.0)
    for x in (-14, 14):
        c.paint(segment(c.x, c.y, 0, -8, x * 2.4, -38, 1.6), p.STEEL, lift=4, bevel=1, shine=0.8)
    c.grime(0.4, 30)
    c.finish(shadow=0.7, reach=5)


@sprite("world.nightstand", 80, 80)
def nightstand(c):
    c.paint(box(c.x, c.y, 0, 0, 58, 54, 2), p.WOOD, lift=13, bevel=3, grain=0.35)
    c.paint(circle(c.x, c.y, -4, -5, 16), p.LINEN, lift=16, bevel=12, grain=0.15)
    c.paint(circle(c.x, c.y, -4, -5, 5), p.INK, lift=-5)
    c.paint(circle(c.x, c.y, 18, 16, 4), p.STEEL, lift=5, bevel=2, shine=0.8)
    c.finish(shadow=0.7, reach=4)


@sprite("world.rug", 384, 256, colour=p.RUST, band=p.LINEN)
@sprite("world.rug_blue", 384, 256, colour=p.CLOTH_BLUE, band=p.PAINT_YELLOW)
def rug(c, colour, band):
    whole = c.rough(box(c.x, c.y, 0, 0, 352, 226, 2), 1.5, 26)
    c.paint(whole, colour, lift=3, bevel=3, grain=0.25)
    for inset, wide in ((18, 5), (34, 2)):
        ring = np.abs(box(c.x, c.y, 0, 0, 352 - inset * 2, 226 - inset * 2, 1)) - wide
        c.paint(ring, band, grain=0.25, cover=0.8)
    diamond = np.abs((c.x + 352) % 64 - 32) + np.abs((c.y + 224) % 64 - 32)
    c.paint(np.maximum(np.abs(diamond - 20) - 3, box(c.x, c.y, 0, 0, 260, 134)), band, grain=0.3, cover=0.7)
    c.shade(0.86 + c.noise(3, 2) * 0.28)
    c.tint(smooth((c.noise(70, 4) - 0.6) * 8) * (whole < 0), p.INK, 0.45)
    c.grime(0.4, 80, p.DIRT)
    c.finish(outline=0.3)


@sprite("world.suitcase", 128, 112)
def suitcase(c):
    """Packed, dropped and never picked up again."""
    u, v = turned(c.x, c.y, 11)
    c.paint(box(u, v, 0, 4, 92, 62, 7), p.LEATHER, lift=14, bevel=6, grain=0.25, shine=0.2)
    c.paint(np.abs(box(u, v, 0, -30, 26, 12, 4)) - 2.5, p.INK, lift=8, bevel=2)
    for x in (-28, 28):
        c.paint(box(u, v, x, 4, 7, 63, 1), p.WOOD, lift=3, bevel=2)
        c.paint(box(u, v, x, -22, 10, 8, 1), p.STEEL, lift=3, bevel=2, shine=0.8)
    c.grime(0.4, 30)
    c.finish(shadow=0.7, reach=5)


@sprite("world.breaker_box", 96, 64)
def breaker_box(c):
    c.paint(box(c.x, c.y, 0, -8, 72, 30, 2), p.STEEL, lift=16, bevel=3, grain=0.2, shine=0.4)
    c.paint(box(c.x, c.y, 0, 9, 60, 6, 1), p.STEEL_DARK, lift=2, bevel=1)
    for x in (-18, 0, 18):
        c.paint(box(c.x, c.y, x, 14, 7, 12, 2), p.HAZARD, lift=8, bevel=2, shine=0.4)
    c.tint(smooth((c.noise(16, 4) - 0.55) * 6), p.RUST, 0.7)
    c.finish(shadow=0.6, reach=4)


def _threads(c, count: int, start: float, reach: float, thick: float):
    """Bone white threads that wander outward and fork."""
    random = c.random()
    for index in range(count):
        angle = 360 / count * index + random.random_sample() * 20
        u, v = turned(1.0, 0.0, -angle)
        dx, dy = float(u), float(v)
        x, y, steps = dx * start, dy * start, 9
        length = reach * (0.55 + random.random_sample() * 0.45) / steps
        for step in range(steps):
            dx, dy = dx + (random.random_sample() - 0.5) * 0.9, dy + (random.random_sample() - 0.5) * 0.9
            size = (dx * dx + dy * dy) ** 0.5 + 1e-6
            dx, dy = dx / size, dy / size
            a, b = thick * (1 - step / steps) + 0.7, thick * (1 - (step + 1) / steps) + 0.7
            c.paint(segment(c.x, c.y, x, y, x + dx * length, y + dy * length, a, b), p.BONE_SHADE, lift=a * 1.3, bevel=a, grain=0.2, shine=0.3)
            if step in (3, 5):
                fx, fy = (-dy, dx) if index % 2 else (dy, -dx)
                end = length * 1.5
                c.paint(segment(c.x, c.y, x, y, x + (dx + fx) * end * 0.7, y + (dy + fy) * end * 0.7, a * 0.7, 0.7), p.BONE_SHADE, lift=a, bevel=a * 0.7, shine=0.3)
            x, y = x + dx * length, y + dy * length


@sprite("world.den_threads", 512, 512, count=17)
@sprite("world.den_threads_thin", 512, 512, count=9)
def den_threads(c, count):
    """The mat that spreads over the floor of a den."""
    stain = smooth(1.25 - np.sqrt(c.x**2 + c.y**2) / 170 + (c.noise(70, 4) - 0.5) * 1.6)
    c.paint(0.5 - stain, p.BRUISE, cover=0.75, soft=0.7)
    _threads(c, count, 10, 240, 9 if count > 10 else 6)
    c.shade(0.78 + c.noise(8, 3) * 0.4)
    c.shine[:] = np.maximum(c.shine, c.alpha * 0.3)
    c.finish(outline=0.35, shadow=0.4, reach=4)


@sprite("world.den_bloom", 256, 256, picked=False)
@sprite("world.den_bloom_picked", 256, 256, picked=True)
def den_bloom(c, picked):
    """Folded plates like a fungus. The picked one is only the stump."""
    _threads(c, 9, 20, 104, 6)
    if picked:
        c.paint(c.rough(circle(c.x, c.y, 0, 0, 34), 6, 14), p.BONE_SHADE, lift=8, bevel=10, grain=0.3)
        c.paint(c.rough(circle(c.x, c.y, 0, 0, 20), 5, 10), p.BLOOD_DARK, lift=-5, bevel=6, shine=0.7)
    else:
        for ring, (radius, count, size) in enumerate(((54, 8, 27), (32, 6, 24), (12, 3, 19))):
            for index in range(count):
                u, v = turned(c.x, c.y, 360 / count * index + ring * 23)
                plate = c.rough(ellipse(u, v, radius, 0, size * 0.8, size), 3, 14)
                c.paint(plate, np.array(p.BONE) * (0.68 + ring * 0.14), lift=9 + ring * 4, bevel=size * 0.7, grain=0.15, shine=0.3)
                c.carve(plate + 5, 1.5, 0.35, 1.6)
        c.paint(circle(c.x, c.y, 0, 0, 8), p.BLOOD, lift=7, bevel=6, shine=0.9)
    c.finish(shadow=0.7, reach=6)


@sprite("world.den_cocoon", 160, 288)
def den_cocoon(c):
    """Somebody, wound in. A hand is still out."""
    c.paint(segment(c.x, c.y, 34, 22, 58, 44, 8, 6), p.SKIN, lift=7, bevel=6, grain=0.2)
    for tip in (-6, 0, 6):
        c.paint(segment(c.x, c.y, 58, 44, 67 - abs(tip) * 0.4, 48 + tip, 2.6, 2), p.SKIN, lift=6, bevel=2)
    body = np.minimum(c.rough(ellipse(c.x, c.y, 0, 14, 47, 104), 4, 26), ellipse(c.x, c.y, 0, -86, 30, 34))
    c.paint(body, p.BONE_SHADE, lift=28, bevel=36, grain=0.2, shine=0.3)
    for angle in (22, -28, 48, -8):
        u, v = turned(c.x, c.y, angle)
        band = np.abs((v + c.noise(60, 2) * 26) % 34 - 17) - 2.4
        c.paint(np.maximum(band, body + 2), p.BONE, lift=4, bevel=2.4, grain=0.2, shine=0.4)
    c.tint(smooth((c.noise(40, 4) - 0.60) * 7) * (body < 0), p.BLOOD_DARK, 0.6)
    c.finish(shadow=0.8, reach=7)


@sprite("world.den_wall_growth", 512, 160)
def den_wall_growth(c):
    """Grows out of a wall along the top edge. Four metres that join end to end."""
    depth = 26 + c.noise(64, 3) * 62
    mass = c.y + 80 - depth
    c.paint(mass, p.BONE_SHADE, lift=20, bevel=26, grain=0.25, shine=0.3)
    c.paint(mass + 24 + c.noise(20, 3) * 18, p.BONE, lift=10, bevel=12, grain=0.15, shine=0.3)
    random = c.random()
    for _ in range(15):
        x, size = (random.random_sample() - 0.5) * 440, 7 + random.random_sample() * 11
        c.paint(circle(c.x, c.y, x, -62 + random.random_sample() * 22, size), p.BRUISE, lift=9, bevel=size, shine=0.6)
        c.paint(segment(c.x, c.y, x, -40, x + random.random_sample() * 30 - 15, 24 + size, 3.4, 0.8), p.BONE_SHADE, lift=4, bevel=3)
    c.finish(shadow=0.7, reach=7)
