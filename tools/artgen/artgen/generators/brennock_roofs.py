"""What stands on and between the roofs of Brennock."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import box, circle, ellipse, polygon, segment, turned

AWNING = rgb("5f7168")
BULB = rgb("b9a673")


def _rust(c, amount: float, more: float = 0.58, cell: float = 36):
    c.tint(smooth((c.noise(cell, 5) - more) * 6), p.RUST, amount)


@sprite("brennock.water_tank", 384, 384)
def water_tank(c):
    """A cedar barrel on a steel frame, under a cone of boards."""
    for angle in (45, 135, 225, 315):
        u, v = turned(c.x, c.y, angle)
        c.paint(segment(u, v, 0, 0, 168, 0, 9), p.STEEL_DARK, lift=8, bevel=5, grain=0.2, shine=0.3)
        c.paint(box(u, v, 166, 0, 34, 34, 3), p.CONCRETE, lift=6, bevel=4, grain=0.2)
    c.paint(circle(c.x, c.y, 0, 0, 152), p.WOOD_DARK, lift=22, bevel=6, grain=0.3)
    cone = circle(c.x, c.y, 0, 0, 144)
    c.paint(cone, p.WOOD, lift=54, bevel=144, grain=0.35)
    tag = c.random().random_sample(20)
    for index in range(20):
        u, v = turned(c.x, c.y, index * 18)
        wedge = np.where(u > 0, np.abs(v) - u * 0.158, 99.0)
        c.shade(1.0 - np.clip(0.5 - np.maximum(wedge, cone), 0, 1) * (tag[index] * 0.34))
        c.carve(np.where(u > 12, v - u * 0.158, 99.0) + np.where(cone < 0, 0, 99), 3, 0.5, 1.8)
    c.paint(np.abs(circle(c.x, c.y, 0, 0, 96)) - 2.4, p.STEEL_DARK, lift=3, bevel=2, shine=0.4)
    c.paint(circle(c.x, c.y, 0, 0, 15), p.STEEL, lift=8, bevel=6, grain=0.2, shine=0.5)
    # A hatch that somebody left open.
    u, v = turned(c.x, c.y, -28)
    c.paint(box(u, v, 84, 0, 50, 46, 3), p.INK, lift=-4)
    c.paint(box(u, v, 118, 4, 26, 50, 3), p.WOOD_PALE, lift=8, bevel=3, grain=0.3)
    c.tint(smooth((c.noise(60, 4) - 0.60) * 6), p.GRASS, 0.35)
    c.grime(0.45, 80)
    c.finish(shadow=0.85, reach=12)


@sprite("brennock.billboard", 768, 128)
def billboard(c):
    """The top edge of a hoarding, with its struts behind it and lamps in front."""
    for x in range(-330, 331, 132):
        for bend in (-26, 26):
            c.paint(segment(c.x, c.y, x, 2, x + bend, -52, 4), p.RUST, lift=8, bevel=3, grain=0.3)
        c.paint(box(c.x, c.y, x, -52, 70, 12, 2), p.STEEL_DARK, lift=6, bevel=3, shine=0.3)
    c.paint(box(c.x, c.y, 0, 38, 728, 24, 2), p.STEEL_DARK, lift=9, bevel=2, grain=0.2)
    slot = np.maximum(np.abs((c.x % 12) - 6) - 3, box(c.x, c.y, 0, 38, 716, 14))
    c.paint(slot, p.INK, lift=-3)
    c.paint(box(c.x, c.y, 0, 8, 744, 17, 2), p.STEEL, lift=26, bevel=4, grain=0.2, shine=0.4)
    c.paint(box(c.x, c.y, 0, 15, 736, 4, 0), p.PAINT, lift=1)
    for x in (-270, -90, 90, 270):
        c.paint(segment(c.x, c.y, x, 14, x, 46, 2.5), p.STEEL_DARK, lift=5, bevel=2)
        c.paint(box(c.x, c.y, x, 50, 40, 14, 4), p.STEEL, lift=8, bevel=4, shine=0.6)
    _rust(c, 0.75, 0.52, 30)
    c.grime(0.35, 60)
    c.finish(shadow=0.7, reach=8)


@sprite("brennock.skylight_broken", 256, 256)
def skylight_broken(c):
    c.paint(box(c.x, c.y, 0, 0, 232, 232, 4), p.STEEL, lift=13, bevel=6, grain=0.2, shine=0.4)
    c.paint(box(c.x, c.y, 0, 0, 200, 200, 1), p.INK, lift=-9)
    random = c.random()
    # Teeth of glass that still sit in the frame.
    for side in range(4):
        u, v = turned(c.x, c.y, side * 90)
        for index in range(7):
            at = -86 + index * 28
            deep = 14 + random.random_sample() * 44
            lean = (random.random_sample() - 0.5) * 24
            tooth = polygon(u, v, [(100, at - 15), (100, at + 15), (100 - deep, at + lean)])
            c.paint(tooth, p.GLASS, lift=3, bevel=2, shine=1.0)
            c.tint(np.clip(1.2 - np.abs(tooth), 0, 1), p.REFLECTOR, 0.55)
    for x in (-34, 34):
        bar = c.rough(segment(c.x, c.y, x, -102, x + (0 if x < 0 else 9), 102 if x < 0 else 16, 5), 1, 9)
        c.paint(bar, p.STEEL, lift=5, bevel=3, grain=0.2, shine=0.4)
    frame = np.clip(box(c.x, c.y, 0, 0, 200, 200, 1), 0, 1)
    c.tint(smooth((c.noise(30, 5) - 0.56) * 6) * frame, p.RUST, 0.7)
    c.grime(0.35, 50)
    c.finish(shadow=0.7, reach=6)


@sprite("brennock.weak_roof", 384, 384)
def weak_roof(c):
    """Lies on a roof that will not hold: sagging felt, rotten boards, darkness below."""
    away = np.sqrt(c.x**2 + c.y**2) + (c.noise(70, 5) - 0.5) * 110
    c.colour[:] = np.array(p.TAR) * 0.62
    c.alpha[:] = smooth((168 - away) / 60) * 0.85
    c.relief -= smooth((150 - away) / 110) * 26
    torn = away - 84
    c.paint(torn, p.WOOD_DARK, lift=3, bevel=3, grain=0.4)
    inside = np.clip(-torn, 0, 1)
    plank = np.abs((c.y + 200) % 34 - 17) - 15
    c.tint(np.clip(plank + 1.5, 0, 1) * inside, p.INK, 0.9)
    c.relief -= np.clip(plank + 1.5, 0, 1) * inside * 4
    for x, y, rx, ry in ((-14, -6, 44, 26), (36, 30, 24, 14), (-46, 32, 17, 11)):
        hole = c.rough(ellipse(c.x, c.y, x, y, rx, ry), 9, 13)
        c.paint(hole, rgb("080807"), lift=-9)
    random = c.random()
    for _ in range(11):
        angle, start = random.random_sample() * 360, 70 + random.random_sample() * 24
        u, v = turned(c.x, c.y, angle)
        bend = (random.random_sample() - 0.5) * 34
        line = c.rough(segment(u, v, start, 0, start + 62, bend, 2.4, 0.4), 2.4, 9)
        c.tint(np.clip(0.8 - line, 0, 1), p.INK, 0.9)
    c.finish(outline=0.0)


@sprite("brennock.uv_flood", 128, 128, on=False)
@sprite("brennock.uv_flood_on", 128, 128, on=True)
def uv_flood(c, on):
    """A builder's floodlight whose tubes somebody swapped for ultraviolet ones."""
    for angle in (95, 215, 335):
        u, v = turned(c.x + 10, c.y, angle)
        c.paint(segment(u, v, 0, 0, 44, 0, 4), p.STEEL_DARK, lift=5, bevel=3, shine=0.4)
        c.paint(circle(u, v, 44, 0, 5.5), p.RUBBER, lift=4, bevel=3)
    c.paint(c.rough(segment(c.x, c.y, -14, 0, -54, 22, 2.6), 1.4, 12), p.RUBBER, lift=4, bevel=2)
    c.paint(box(c.x, c.y, 0, 0, 42, 86, 5), p.HAZARD, lift=20, bevel=6, grain=0.2, shine=0.3)
    c.paint(box(c.x, c.y, 4, 0, 22, 74, 2), p.STEEL_DARK, lift=-3, bevel=2)
    for x in (-1, 8):
        tube = segment(c.x, c.y, x, -31, x, 31, 3.4)
        c.paint(tube, p.UV if on else p.BRUISE, lift=4, bevel=3, shine=1.0)
        if on:
            c.tint(np.clip(1.0 - (tube + 2.4), 0, 1), (0.94, 0.9, 1.0), 0.95)
    c.paint(box(c.x, c.y, 22, 0, 6, 80, 1), p.UV if on else p.GLASS, lift=3, bevel=2, shine=1.0)
    c.grime(0.3, 24)
    c.finish(outline=0.5, shadow=0.7, reach=5)


@sprite("brennock.marquee", 768, 256)
def marquee(c):
    """The canopy of the Orpheum from above. The bulbs along its edge are long dead."""
    front = polygon(c.x, c.y, [(-370, -114), (370, -114), (370, 58), (300, 112), (-300, 112), (-370, 58)])
    c.paint(front, p.BRICK, lift=26, bevel=8, grain=0.25, shine=0.2)
    c.paint(front + 20, p.TAR, lift=-7, bevel=4, grain=0.3)
    for x in range(-330, 331, 110):
        c.carve(np.maximum(np.abs(c.x - x), front + 24), 2, 0.4, 2)
    random = c.random()
    path = [(-370, -100), (-370, 58), (-300, 112), (300, 112), (370, 58), (370, -100)]
    for (ax, ay), (bx, by) in zip(path, path[1:]):
        length = float(np.sqrt((bx - ax) ** 2 + (by - ay) ** 2))
        steps = int(length / 23)
        for index in range(steps):
            t = (index + 0.5) / steps
            x, y = (ax + (bx - ax) * t) * 0.975, (ay + (by - ay) * t) * 0.92
            if random.random_sample() > 0.24:
                c.paint(circle(c.x, c.y, x, y, 5), BULB, lift=5, bevel=5, grain=0.1, shine=1.0)
            else:
                c.paint(circle(c.x, c.y, x, y, 4), p.INK, lift=-3)
    # The spine of the upright sign that stood on it.
    c.paint(box(c.x, c.y, 0, -22, 74, 164, 4), p.STEEL_DARK, lift=30, bevel=6, grain=0.2, shine=0.3)
    c.paint(box(c.x, c.y, 0, -22, 48, 150, 2), p.BRICK, lift=3, bevel=2, grain=0.3)
    wet = smooth((c.noise(110, 3) - 0.58) * 8) * np.clip(-(front + 24), 0, 1)
    c.shade(1.0 - wet * 0.35)
    c.shine = c.shine + (0.8 - c.shine) * wet
    _rust(c, 0.6, 0.62, 44)
    c.grime(0.45, 90)
    c.finish(shadow=0.85, reach=11)


@sprite("brennock.market_stall", 384, 256)
def market_stall(c):
    """Trestles under a striped tarpaulin that has lost a corner."""
    c.paint(box(c.x, c.y, 0, 78, 340, 58, 3), p.WOOD, lift=10, bevel=3, grain=0.35)
    for x in (-110, 10, 120):
        c.carve(np.maximum(np.abs(c.x - x), box(c.x, c.y, 0, 78, 340, 58)), 2, 0.5, 1.6)
    for x, y, colour in ((-140, 84, p.LINEN), (-104, 78, p.CLOTH_BLUE), (-60, 86, p.HAZARD),
                         (44, 82, p.STEEL), (78, 88, p.CLOTH_GREEN), (138, 82, p.WOOD_PALE)):
        u, v = turned(c.x - x, c.y - y, (x * 7) % 40 - 20)
        c.paint(box(u, v, 0, 0, 28, 22, 3), colour, lift=9, bevel=4, grain=0.25, shine=0.2)
    sheet = polygon(c.x, c.y, [(-176, -112), (176, -112), (176, 16), (132, 58), (-176, 58)])
    sheet = c.rough(sheet, 3, 26)
    c.paint(sheet, p.LINEN, lift=24, bevel=8, grain=0.2)
    cover = np.clip(0.5 - sheet, 0, 1)
    stripe = np.clip(np.abs((c.x + 176) % 88 - 44) - 22, 0, 1)
    c.tint(stripe * cover, AWNING, 0.85)
    c.relief += cover * smooth(1.0 - np.abs(c.y + 28) / 90) * 14
    c.relief += cover * (c.noise(90, 2, stretch=0.5) - 0.5) * 16
    for x in (-172, 172):
        c.paint(circle(c.x, c.y, x, -108, 7), p.WOOD_DARK, lift=8, bevel=4)
    c.tint(smooth((c.noise(50, 4) - 0.62) * 7) * cover, p.DIRT, 0.6)
    c.grime(0.35, 70)
    c.finish(shadow=0.75, reach=8)


@sprite("brennock.gurney", 256, 104)
def gurney(c):
    for x in (-96, 96):
        for y in (-34, 34):
            c.paint(circle(c.x, c.y, x, y, 8), p.RUBBER, lift=4, bevel=4)
    for y in (-36, 36):
        c.paint(box(c.x, c.y, 0, y, 226, 7, 3), p.STEEL, lift=15, bevel=3, shine=0.8)
    for x in (-112, 112):
        c.paint(box(c.x, c.y, x, 0, 7, 78, 3), p.STEEL, lift=15, bevel=3, shine=0.8)
    c.paint(box(c.x, c.y, 0, 0, 210, 60, 9), p.CLOTH_GREEN, lift=17, bevel=8, grain=0.12, shine=0.2)
    c.paint(c.rough(box(c.x, c.y, 26, 2, 140, 62, 10), 3, 18), p.LINEN, lift=4, bevel=5, grain=0.18)
    c.relief += (c.noise(16, 3) - 0.5) * 4
    c.paint(box(c.x, c.y, -78, 0, 40, 46, 10), p.PAINT, lift=7, bevel=9, grain=0.12)
    for x in (-34, 52):
        c.paint(box(c.x, c.y, x, 0, 9, 66, 1), p.LEATHER, lift=4, bevel=2)
        c.paint(box(c.x, c.y, x, 14, 12, 9, 1), p.STEEL, lift=2, bevel=1, shine=0.9)
    stain = c.rough(ellipse(c.x, c.y, 16, -2, 32, 17), 10, 14)
    c.tint(np.clip(0.5 - stain, 0, 1), p.BLOOD_DARK, 0.85)
    c.grime(0.3, 40)
    c.finish(shadow=0.7, reach=6)
