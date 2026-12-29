"""Vehicles, rails, yards, roofs and trees. Sizes are true: 128 pixels are a metre."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import box, circle, ellipse, polygon, segment, turned

BUS = rgb("a07f35")
NEEDLE = rgb("39452f")
LEAF = rgb("565a33")


def _rust(c, amount: float = 0.7, more: float = 0.58, cell: float = 36):
    c.tint(smooth((c.noise(cell, 5) - more) * 6), p.RUST, amount)


def _wheels(c, xs, y: float):
    for x in xs:
        for side in (-1, 1):
            c.paint(box(c.x, c.y, x, side * y, 66, 24, 8), p.RUBBER, lift=6, bevel=5)


@sprite("world.school_bus", 1344, 384)
def school_bus(c):
    """Ten metres long, with roof hatches and a flat nose to the right."""
    _wheels(c, (-400, 400), 150)
    c.paint(box(c.x, c.y, 0, 0, 1290, 308, 30), BUS, lift=26, bevel=16, grain=0.2, shine=0.35)
    c.paint(box(c.x, c.y, 596, 0, 66, 270, 10), p.GLASS, lift=-6, bevel=6, shine=1.0)
    c.paint(box(c.x, c.y, -30, 0, 1150, 262, 22), BUS, lift=12, bevel=14, grain=0.25, shine=0.3)
    for index in range(9):
        c.carve(np.maximum(np.abs(c.x + 540 - index * 128), np.abs(c.y) - 128), 2, 0.4, 1.8)
    for x in (-330, 230):
        c.paint(box(c.x, c.y, x, 0, 84, 92, 8), p.PLASTER, lift=8, bevel=5, grain=0.2)
        c.carve(box(c.x, c.y, x, 0, 60, 68, 4), 2, 0.5, 2)
    for y in (-139, 139):
        c.paint(box(c.x, c.y, -30, y, 1200, 7, 1), p.INK, lift=1)
    for y in (-100, 100):
        c.paint(box(c.x, c.y, 632, y, 18, 40, 4), p.LINEN, lift=4, bevel=3, shine=0.8)
    c.scratches(50, p.STEEL, 0.35, 70, within=c.alpha)
    _rust(c, 0.8, 0.60, 60)
    c.grime(0.45, 140, p.DIRT)
    c.finish(shadow=0.8, reach=10)


@sprite("world.van", 704, 304, body=p.LINEN, cross=False)
@sprite("world.ambulance", 704, 304, body=p.PAINT, cross=True)
def van(c, body, cross):
    """The ambulance carries a green cross, because a red one is a protected emblem."""
    _wheels(c, (-210, 200), 118)
    c.paint(box(c.x, c.y, 0, 0, 656, 244, 34), body, lift=20, bevel=18, grain=0.12, shine=0.45)
    c.paint(polygon(c.x, c.y, [(196, -98), (246, -86), (246, 86), (196, 98)]), p.GLASS, lift=-3, bevel=4, shine=1.0)
    c.carve(np.maximum(np.abs(c.x - 262), np.abs(c.y) - 104), 2, 0.5, 2)
    c.paint(box(c.x, c.y, -70, 0, 500, 214, 20), body, lift=18, bevel=16, grain=0.12, shine=0.4)
    for x in (-230, -110, 10, 130):
        c.carve(np.maximum(np.abs(c.x - x), np.abs(c.y) - 94), 2, 0.3, 2)
    if cross:
        for w, h in ((150, 48), (48, 150)):
            c.paint(box(c.x, c.y, -110, 0, w, h), p.CLOTH_GREEN, grain=0.2)
        c.paint(box(c.x, c.y, 146, 0, 30, 170, 6), p.CLOTH_BLUE, lift=9, bevel=6, shine=0.9)
        for y in (-101, 101):
            c.paint(box(c.x, c.y, -70, y, 480, 11), p.HAZARD, grain=0.2)
    for y in (-88, 88):
        c.paint(box(c.x, c.y, 318, y, 14, 42, 4), p.LINEN, lift=3, bevel=3, shine=0.8)
    c.scratches(30, p.STEEL, 0.4, 50, within=c.alpha)
    _rust(c, 0.8, 0.62, 44)
    c.grime(0.42, 90, p.DIRT)
    c.finish(shadow=0.75, reach=9)


@sprite("world.pickup", 656, 288)
def pickup(c):
    _wheels(c, (-195, 195), 108)
    c.paint(box(c.x, c.y, 0, 0, 608, 224, 30), p.CLOTH_GREEN, lift=18, bevel=16, grain=0.2, shine=0.4)
    c.paint(box(c.x, c.y, -168, 0, 240, 180, 6), p.STEEL_DARK, lift=-14, bevel=5, grain=0.25)
    for y in range(-75, 76, 25):
        c.carve(np.maximum(np.abs(c.y - y), np.abs(c.x + 168) - 116), 2, 0.4, 2)
    c.paint(box(c.x, c.y, 48, 0, 168, 194, 22), p.GLASS, lift=9, bevel=10, shine=1.0)
    c.paint(box(c.x, c.y, 38, 0, 110, 176, 18), p.CLOTH_GREEN, lift=7, bevel=8, grain=0.2, shine=0.4)
    c.carve(np.maximum(np.abs(np.abs(c.y) - 74), np.abs(c.x - 215) - 70), 2, 0.4, 2)
    for y in (-80, 80):
        c.paint(box(c.x, c.y, 296, y, 12, 40, 4), p.LINEN, lift=3, bevel=3, shine=0.8)
    u, v = turned(c.x + 180, c.y - 20, 28)
    c.paint(circle(u, v, 0, 0, 42), p.RUBBER, lift=12, bevel=12)
    c.paint(circle(u, v, 0, 0, 20), p.STEEL, lift=-5, bevel=4, shine=0.6)
    _rust(c, 0.85, 0.55, 40)
    c.grime(0.45, 90, p.DIRT)
    c.finish(shadow=0.75, reach=9)


@sprite("world.rail_track", 512, 256)
def rail_track(c):
    """Four metres of track that join end to end."""
    for index in range(8):
        x = -224 + index * 64
        sleeper = c.rough(box(c.x, c.y, x, 0, 30, 236, 2), 1.5, 14)
        c.paint(sleeper, p.WOOD_DARK, lift=5, bevel=3, grain=0.4)
        for y in (-94, 94):
            c.paint(box(c.x, c.y, x, y, 22, 26, 1), p.RUST, lift=3, bevel=2, grain=0.2)
    for y in (-94, 94):
        c.paint(np.abs(c.y - y) - 8, p.RUST, lift=6, bevel=4, grain=0.25)
        c.paint(np.abs(c.y - y) - 3.6, p.STEEL, lift=6, bevel=3, shine=0.8)
    c.finish(outline=0.3, shadow=0.35, reach=4)


@sprite("world.train_car", 1792, 448)
def train_car(c):
    """The roof of a commuter carriage, fourteen metres long."""
    for x in (-880, 880):
        c.paint(box(c.x, c.y, x, 0, 24, 70, 6), p.STEEL_DARK, lift=10, bevel=5)
    c.paint(box(c.x, c.y, 0, 0, 1740, 396, 24), p.STEEL, lift=24, bevel=26, grain=0.15, shine=0.5)
    c.paint(box(c.x, c.y, 0, 0, 1700, 300, 20), p.PLASTER, lift=10, bevel=16, grain=0.2, shine=0.3)
    for index in range(13):
        c.carve(np.maximum(np.abs(c.x + 792 - index * 132), np.abs(c.y) - 150), 2.5, 0.35, 2)
    for x in (-560, 0, 560):
        c.paint(box(c.x, c.y, x, 0, 230, 150, 8), p.STEEL_DARK, lift=14, bevel=7, grain=0.2, shine=0.3)
        for at in range(-90, 91, 20):
            c.carve(np.maximum(np.abs(c.x - x - at) - 2, np.abs(c.y) - 56), 3, 0.6, 2)
    for y in (-184, 184):
        c.paint(box(c.x, c.y, 0, y, 1700, 12, 1), p.CAR_TEAL, grain=0.2)
    c.scratches(60, p.STEEL_DARK, 0.4, 90, within=c.alpha)
    _rust(c, 0.75, 0.58, 80)
    c.grime(0.5, 160)
    c.finish(shadow=0.8, reach=10)


@sprite("world.bus_shelter", 448, 208)
def bus_shelter(c):
    for x in (-196, 196):
        c.paint(box(c.x, c.y, x, 0, 12, 168, 2), p.STEEL, lift=20, bevel=4, shine=0.5)
    c.paint(box(c.x, c.y, 0, -80, 404, 12, 2), p.STEEL, lift=20, bevel=4, shine=0.5)
    c.paint(box(c.x, c.y, 0, -8, 392, 148, 2), p.GLASS, lift=22, bevel=4, shine=1.0, cover=0.42)
    c.paint(box(c.x, c.y, 0, -46, 250, 34, 3), p.WOOD, lift=7, bevel=3, grain=0.3, cover=0.75)
    for x in (-98, 0, 98):
        c.paint(box(c.x, c.y, x, -8, 7, 150, 1), p.STEEL, lift=8, bevel=3, shine=0.5)
    for x, y, r in ((-60, 20, 26), (130, -14, 20)):
        c.tint(c.rough(circle(c.x, c.y, x, y, r), 9, 10) < 0, p.INK, 0.7)
    c.grime(0.35, 50)
    c.finish(outline=0.35, shadow=0.45, reach=6)


@sprite("world.phone_booth", 144, 144)
def phone_booth(c):
    c.paint(box(c.x, c.y, 0, 0, 116, 116, 6), p.CAR_TEAL, lift=28, bevel=8, grain=0.2, shine=0.3)
    c.paint(box(c.x, c.y, 0, 0, 84, 84, 4), p.GLASS, lift=-4, bevel=4, shine=1.0)
    for value in (c.x, c.y):
        c.paint(np.maximum(np.abs(value) - 3, box(c.x, c.y, 0, 0, 84, 84)), p.CAR_TEAL, lift=5, bevel=3)
    _rust(c, 0.6, 0.6, 24)
    c.finish(shadow=0.8, reach=6)


@sprite("world.swing_set", 448, 256)
def swing_set(c):
    for x in (-196, 196):
        for y in (-108, 108):
            c.paint(segment(c.x, c.y, x, 0, x, y, 6, 5), p.RUST, lift=9, bevel=5, grain=0.2)
    c.paint(segment(c.x, c.y, -200, 0, 200, 0, 7), p.RUST, lift=20, bevel=7, grain=0.2, shine=0.3)
    for x, y in ((-80, 20), (80, -34)):
        for side in (-20, 20):
            c.paint(segment(c.x, c.y, x + side, 0, x + side, y, 2), p.STEEL, lift=8, bevel=2, shine=0.7)
        c.paint(box(c.x, c.y, x, y, 58, 20, 5), p.RUBBER, lift=7, bevel=4)
    c.finish(shadow=0.5, reach=6)


@sprite("world.playground_slide", 416, 128)
def slide(c):
    c.paint(box(c.x, c.y, 46, 0, 284, 74, 14), p.CAR_TEAL, lift=12, bevel=6, grain=0.15, shine=0.4)
    c.paint(box(c.x, c.y, 46, 0, 272, 48, 8), p.STEEL, lift=-6, bevel=6, shine=0.8)
    c.shade(np.clip(1.05 - (c.x + 100) / 700, 0.6, 1.05))
    c.paint(box(c.x, c.y, -124, 0, 76, 92, 6), p.HAZARD, lift=22, bevel=5, grain=0.2)
    for x in (-190, -176, -162):
        c.paint(segment(c.x, c.y, x, -34, x, 34, 4), p.STEEL, lift=8, bevel=4, shine=0.6)
    _rust(c, 0.7, 0.6)
    c.grime(0.4, 60, p.DIRT)
    c.finish(shadow=0.7, reach=7)


@sprite("world.picnic_table", 288, 256)
def picnic_table(c):
    for x in (-80, 80):
        c.paint(box(c.x, c.y, x, 0, 13, 216, 1), p.WOOD_DARK, lift=5, bevel=3, grain=0.3)
    for y in (-98, 98):
        c.paint(box(c.x, c.y, 0, y, 262, 32, 2), p.WOOD, lift=8, bevel=3, grain=0.35)
    for index in range(5):
        c.paint(box(c.x, c.y, 0, -48 + index * 24, 262, 22, 1.5), p.WOOD if index % 2 else p.WOOD_PALE, lift=15, bevel=3, grain=0.35)
    c.scratches(16, p.WOOD_DARK, 0.6, 26, within=c.alpha)
    c.grime(0.4, 60)
    c.finish(shadow=0.7, reach=7)


@sprite("world.barbecue", 128, 128)
def barbecue(c):
    for angle in (30, 150, 270):
        x, y = turned(c.x, c.y, angle)
        c.paint(segment(x, y, 20, 0, 52, 0, 4), p.STEEL_DARK, lift=5, bevel=3)
    c.paint(circle(c.x, c.y, 0, 0, 42), p.STEEL_DARK, lift=18, bevel=7, grain=0.2, shine=0.4)
    inner = circle(c.x, c.y, 0, 0, 35)
    c.paint(inner, p.INK, lift=-7, bevel=3)
    c.tint(np.clip(0.5 - inner, 0, 1) * smooth((c.noise(9, 3) - 0.5) * 6), p.CONCRETE, 0.5)
    c.paint(np.maximum(np.abs(c.y % 9 - 4.5) - 1, inner), p.STEEL, lift=5, bevel=1, shine=0.7)
    c.finish(shadow=0.7, reach=5)


@sprite("world.fence_chain", 512, 32)
def fence_chain(c):
    """Four metres of wire mesh on posts, from straight above."""
    wave = np.abs((c.x % 16) - 8) - 4
    c.paint(np.abs(c.y - wave) - 1.3, p.STEEL, lift=8, bevel=1.5, shine=0.7)
    c.paint(np.abs(c.y + wave) - 1.3, p.STEEL, lift=8, bevel=1.5, shine=0.7)
    c.paint(np.abs(c.y) - 1.8, p.STEEL, lift=12, bevel=2, shine=0.7)
    for x in (-248, 0, 248):
        c.paint(circle(c.x, c.y, x, 0, 7.5), p.STEEL, lift=16, bevel=5, shine=0.6)
    _rust(c, 0.7, 0.54, 24)
    c.finish(shadow=0.5, reach=4)


@sprite("world.fence_picket", 512, 48)
def fence_picket(c):
    tag = c.random().random_sample(32)
    c.paint(np.abs(c.y - 5) - 4, p.LINEN, lift=5, bevel=3, grain=0.25)
    for index in range(26):
        if tag[index] > 0.88:
            continue
        x = -246 + index * 19.7
        c.paint(box(c.x, c.y, x, -3 + (tag[index] - 0.5) * 4, 11, 9, 2), p.PAINT, lift=10, bevel=3, grain=0.3)
    c.grime(0.45, 30, p.DIRT)
    c.finish(shadow=0.7, reach=5)


def _crown(c, radius: float, colours, clumps: int, size: float):
    """Foliage as many overlapping clumps, darker at the bottom of the pile."""
    random = c.random()
    for index in range(clumps):
        t = index / clumps
        x, y = random.random_sample(2) * 2 - 1
        reach = np.sqrt(x * x + y * y) + 1e-6
        away = radius * (1.0 - t * 0.75) * min(reach, 1.0)
        x, y = x / reach * away, y / reach * away
        tone = np.array(colours[index % len(colours)]) * (0.45 + 0.75 * t)
        clump = c.rough(circle(c.x, c.y, x, y, size * (1.15 - t * 0.5)), size * 0.4, size * 0.5)
        c.paint(clump, tone, lift=5 + t * 7, bevel=size * 0.5, grain=0.4)


@sprite("world.tree_leafy", 512, 512)
def tree_leafy(c):
    _crown(c, 170, [LEAF, p.GRASS, LEAF, p.GRASS_DRY], 58, 56)
    c.shade(0.85 + (c.noise(7, 3) - 0.5) * 0.9)
    c.finish(shadow=0.7, reach=12)


@sprite("world.hedge", 512, 128)
def hedge(c):
    """Four metres that join end to end."""
    body = c.rough(np.abs(c.y) - 46, 9, 26)
    c.paint(body, LEAF, lift=20, bevel=22, grain=0.45)
    c.relief += np.clip(0.5 - body, 0, 1) * c.noise(12, 3) * 12
    c.shade(0.70 + c.noise(9, 3) * 0.6)
    c.tint(smooth((c.noise(40, 4) - 0.62) * 8), p.WOOD_DARK, 0.7)
    c.finish(shadow=0.7, reach=6)


@sprite("world.tree_pine", 512, 512)
def tree_pine(c):
    """Whorls of branches that get shorter toward the top."""
    random = c.random()
    for ring in range(7):
        reach, count = 222 - ring * 31, 13 - ring
        for index in range(count):
            angle = 360 / count * index + ring * 17 + (random.random_sample() - 0.5) * 12
            u, v = turned(c.x, c.y, angle)
            length = reach * (0.82 + random.random_sample() * 0.18)
            branch = c.rough(segment(u, v, 0, 0, length, 0, 30 - ring * 2.5, 3), 7, 9)
            tone = np.array(NEEDLE) * (0.5 + ring * 0.13)
            c.paint(branch, tone, lift=6 + ring, bevel=14, grain=0.35)
    c.paint(circle(c.x, c.y, 0, 0, 6), p.WOOD, lift=4, bevel=3)
    c.finish(shadow=0.7, reach=12)


@sprite("world.log", 384, 96)
def log(c):
    trunk = c.rough(box(c.x, c.y, 0, 0, 348, 58, 14), 3, 30)
    c.paint(trunk, p.WOOD_DARK, lift=22, bevel=28, grain=0.4)
    c.relief += np.clip(0.5 - trunk, 0, 1) * c.noise(8, 4, stretch=9) * 7
    c.paint(ellipse(c.x, c.y, 170, 0, 9, 26), p.WOOD_PALE, lift=2, bevel=3, grain=0.2)
    c.tint(smooth((c.noise(40, 4) - 0.58) * 7), p.GRASS, 0.7)
    c.finish(shadow=0.75, reach=7)


@sprite("world.rock", 192, 160, squash=1.0)
@sprite("world.rock_flat", 192, 160, squash=0.7)
def rock(c, squash):
    body = c.rough(ellipse(c.x, c.y, 0, 2, 78, 62 * squash), 9, 50)
    c.paint(body, p.CONCRETE, lift=26, bevel=30, grain=0.3)
    near, second, _ = c.cells(48)
    c.relief -= np.clip(1.0 - (second - near) / 7, 0, 1) * 6 * np.clip(0.5 - body, 0, 1)
    c.tint(smooth((c.noise(30, 4) - 0.55) * 6), p.GRASS, 0.6)
    c.finish(shadow=0.75, reach=7)


@sprite("world.air_conditioner", 208, 176)
def air_conditioner(c):
    c.paint(box(c.x, c.y, 0, 0, 176, 144, 5), p.PLASTER, lift=22, bevel=5, grain=0.15, shine=0.3)
    c.paint(circle(c.x, c.y, -20, 0, 58), p.INK, lift=-6, bevel=3)
    for index in range(5):
        u, v = turned(c.x + 20, c.y, index * 72 + 10)
        c.paint(ellipse(u, v, 30, 0, 24, 12), p.STEEL_DARK, lift=4, bevel=5, shine=0.4)
    ring = np.sqrt((c.x + 20) ** 2 + c.y**2)
    c.paint(np.maximum(np.abs(ring % 12 - 6) - 1, ring - 58), p.STEEL, lift=6, bevel=1, shine=0.6)
    for y in range(-48, 49, 12):
        c.carve(np.maximum(np.abs(c.y - y) - 1, np.abs(c.x - 63) - 14), 2, 0.5, 2)
    _rust(c, 0.7, 0.58, 26)
    c.grime(0.35, 50)
    c.finish(shadow=0.8, reach=7)


@sprite("world.roof_vent", 96, 96)
def roof_vent(c):
    c.paint(circle(c.x, c.y, 0, 0, 34), p.STEEL, lift=12, bevel=8, grain=0.15, shine=0.5)
    for index in range(12):
        u, v = turned(c.x, c.y, index * 30)
        c.carve(np.maximum(np.abs(v), np.abs(u - 20) - 11), 3, 0.6, 1.8)
    c.paint(circle(c.x, c.y, 0, 0, 9), p.STEEL, lift=7, bevel=5, shine=0.7)
    _rust(c, 0.7, 0.55, 18)
    c.finish(shadow=0.75, reach=6)


@sprite("world.skylight", 272, 208)
def skylight(c):
    c.paint(box(c.x, c.y, 0, 0, 248, 180, 4), p.STEEL, lift=12, bevel=6, grain=0.2, shine=0.4)
    pane = box(c.x, c.y, 0, 0, 218, 150, 1)
    c.paint(pane, p.GLASS, lift=-4, bevel=3, shine=1.0)
    for x in (-36, 36):
        c.paint(np.maximum(np.abs(c.x - x) - 5, pane), p.STEEL, lift=5, bevel=3, shine=0.4)
    c.paint(np.maximum(c.rough(ellipse(c.x, c.y, 72, 8, 24, 38), 9, 9), pane), p.INK, lift=-5)
    c.grime(0.45, 60)
    c.finish(shadow=0.7, reach=6)


@sprite("world.water_tank", 1408, 1408)
def water_tank(c):
    """The bowl of the water tower. Its legs belong to the map."""
    x, y = c.x / 1.83, c.y / 1.83
    radius = np.sqrt(x**2 + y**2)
    c.paint(np.abs(radius - 352) - 18, p.STEEL_DARK, lift=6, bevel=4, grain=0.2)
    c.paint(np.abs(radius - 366) - 3, p.STEEL, lift=20, bevel=3, shine=0.6)
    c.paint(radius - 330, p.CAR_TEAL, lift=60, bevel=330, grain=0.15, shine=0.3)
    for index in range(12):
        u, v = turned(x, y, index * 30)
        c.carve(np.where(u > 34, np.abs(v), 99.0) + np.where(radius < 330, 0, 99), 3, 0.4, 2.2)
    for ring in (120, 226):
        c.carve(radius - ring, 3, 0.35, 2.2)
    c.paint(radius - 34, p.STEEL, lift=10, bevel=8, shine=0.5)
    c.paint(np.abs(radius - 22) - 3, p.STEEL_DARK, lift=3, bevel=2)
    _rust(c, 0.8, 0.56, 80)
    c.grime(0.4, 160)
    c.finish(shadow=0.85, reach=14)


@sprite("world.sandbags", 288, 112)
def sandbags(c):
    for row, y in enumerate((18, -18, 0)):
        for index in range(5 - (row == 2)):
            x = -108 + index * 52 + (10 if row == 1 else 26 if row == 2 else 0)
            u, v = turned(c.x - x, c.y - y, (index * 37 + row * 11) % 9 - 4)
            c.paint(c.rough(box(u, v, 0, 0, 54, 34, 13), 1.6, 12), p.LINEN, lift=12 + row * 4, bevel=13, grain=0.25)
    c.shade(np.full(c.alpha.shape, 0.86))
    c.grime(0.45, 40, p.DIRT)
    c.finish(shadow=0.75, reach=6)


@sprite("world.floodlight", 160, 160)
def floodlight(c):
    for angle in (90, 210, 330):
        u, v = turned(c.x, c.y, angle)
        c.paint(segment(u, v, 0, 0, 62, 0, 4.5), p.STEEL_DARK, lift=5, bevel=3, shine=0.4)
    for y in (-28, 28):
        c.paint(box(c.x, c.y, 0, y, 44, 48, 5), p.STEEL_DARK, lift=20, bevel=6, shine=0.4)
        c.paint(box(c.x, c.y, 22, y, 9, 42, 2), p.LINEN, lift=4, bevel=2, shine=1.0)
        for x in (-12, -4, 4):
            c.carve(np.maximum(np.abs(c.x - x), np.abs(c.y - y) - 18), 2, 0.5, 1.4)
    c.finish(shadow=0.7, reach=6)
