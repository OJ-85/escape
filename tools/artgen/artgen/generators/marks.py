"""Things that lie flat on the ground: paint, blood, leaks, litter."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..registry import sprite
from ..shapes import box, circle, ellipse, segment, turned


@sprite("world.road_line", 256, 24, colour=p.PAINT_YELLOW)
@sprite("world.road_edge", 512, 20, colour=p.PAINT)
def road_line(c, colour):
    """Worn road paint, broken where tyres have passed."""
    body = c.rough(box(c.x, c.y, 0, 0, c.width - 4, c.height - 8, 1), 1.5, 9)
    worn = smooth((c.noise(26, 5) - 0.36) * 5.0)
    c.paint(body, colour, lift=0.6, grain=0.25)
    c.alpha *= 0.25 + 0.6 * worn
    c.finish(outline=0.0)


@sprite("world.crosswalk", 64, 384)
def crosswalk(c):
    c.paint(c.rough(box(c.x, c.y, 0, 0, 56, 376, 2), 2.0, 12), p.PAINT, lift=0.6, grain=0.25)
    c.alpha *= 0.15 + 0.65 * smooth((c.noise(36, 5) - 0.38) * 5.0)
    c.finish(outline=0.0)


@sprite("world.manhole", 104, 104)
def manhole(c):
    c.paint(circle(c.x, c.y, 0, 0, 49), p.STEEL_DARK, lift=2, bevel=4, grain=0.2, shine=0.3)
    c.carve(circle(c.x, c.y, 0, 0, 43), 2.5, 0.6, 2.0)
    knobs = np.minimum(np.abs((c.x + 52) % 13 - 6.5), 9) + np.abs((c.y + 52) % 13 - 6.5)
    c.paint(np.maximum(knobs - 4.0, circle(c.x, c.y, 0, 0, 38)), p.STEEL, lift=2, bevel=3, shine=0.4)
    c.tint(smooth((c.noise(30, 4) - 0.5) * 4), p.RUST, 0.45)
    c.finish(shadow=0.4, reach=3)


@sprite("world.drain", 96, 48)
def drain(c):
    c.paint(box(c.x, c.y, 0, 0, 90, 42, 3), p.STEEL_DARK, lift=2, bevel=3, grain=0.25, shine=0.3)
    slots = np.maximum(np.abs((c.x + 48) % 12 - 6) - 2.8, np.abs(c.y) - 15)
    c.paint(slots, p.INK, lift=-3)
    c.tint(smooth((c.noise(24, 4) - 0.5) * 4), p.RUST, 0.5)
    c.finish(shadow=0.4, reach=3)


def _spill(c, radius: float, drops: int, spread: float, direction: float):
    """An uneven pool with drops flung to the right."""
    shape = c.rough(ellipse(c.x, c.y, direction, 0, radius, radius * 0.82), radius * 0.36, radius * 0.6)
    random = c.random()
    for _ in range(drops):
        reach, side = random.random_sample(), random.random_sample() - 0.5
        size = (1.0 - reach) * radius * 0.22 * random.random_sample() + 1.6
        x = direction + radius * 0.6 + reach * spread
        y = side * (radius * 1.1 + reach * spread * 0.7)
        tail = size * (1.0 + 3.0 * random.random_sample())
        shape = np.minimum(shape, segment(c.x, c.y, x, y, x + tail, y * 1.06, size, size * 0.4))
    return shape


@sprite("fx.blood_splat_1", 160, 128, radius=20, drops=34, spread=88, direction=-46)
@sprite("fx.blood_splat_2", 160, 128, radius=15, drops=46, spread=96, direction=-50)
@sprite("fx.blood_splat_3", 160, 128, radius=25, drops=24, spread=70, direction=-40)
@sprite("fx.blood_pool", 256, 256, radius=92, drops=0, spread=0, direction=0)
def blood(c, radius, drops, spread, direction):
    shape = _spill(c, radius, drops, spread, direction)
    c.paint(shape, p.BLOOD, lift=1.2, bevel=5, shine=0.85, soft=1.6)
    thick = np.clip(-shape / (radius * 0.5), 0.0, 1.0)
    c.tint(thick, p.BLOOD_DARK, 0.75)
    c.alpha *= 0.90
    c.finish(outline=0.35)


@sprite("fx.blood_drag", 384, 96)
def blood_drag(c):
    """The trail of something heavy that was pulled away."""
    streak = c.noise(12, 4, stretch=9)
    body = c.rough(box(c.x, c.y, 0, 0, 350, 46, 20), 9, 30)
    c.paint(body, p.BLOOD, shine=0.4, soft=5)
    c.tint(streak, p.BLOOD_DARK, 0.6)
    fade = np.clip((c.x + 192) / 300, 0.0, 1.0)
    c.alpha *= smooth((streak - 0.22 - 0.35 * fade) * 4.0) * 0.85
    c.finish(outline=0.0)


@sprite("fx.scorch", 256, 256)
def scorch(c):
    distance = np.sqrt(c.x**2 + c.y**2) + (c.noise(40, 4) - 0.5) * 70
    c.alpha = smooth((112 - distance) / 80) * 0.85
    c.colour[:] = np.array(p.INK) * 0.7
    c.finish(outline=0.0)


@sprite("world.puddle", 256, 192)
def puddle(c):
    shape = c.rough(ellipse(c.x, c.y, 0, 0, 84, 54), 34, 44)
    c.paint(shape, p.INK, shine=1.0, soft=5.0)
    c.tint(np.ones(c.alpha.shape), p.GLASS, 0.9)
    c.relief += c.noise(30, 2) * 0.8
    c.alpha *= 0.66
    c.finish(outline=0.0)


@sprite("world.oil_stain", 160, 160)
def oil_stain(c):
    distance = np.sqrt(c.x**2 + c.y**2) + (c.noise(36, 4) - 0.5) * 52
    c.alpha = smooth((62 - distance) / 28) * 0.62
    c.colour[:] = np.array(p.INK)
    c.shine[:] = 0.5
    c.finish(outline=0.0)


@sprite("world.skid", 512, 96)
def skid(c):
    """Two tyre marks that drift apart from a straight line."""
    bend = (c.x + 256) ** 2 / 512**2 * 14
    lanes = np.minimum(np.abs(c.y + 26 + bend), np.abs(c.y - 24 + bend)) - 9
    c.colour[:] = np.array(p.INK)
    ends = smooth((250 - np.abs(c.x)) / 130)
    c.alpha = np.clip(-lanes / 4, 0, 1) * ends * smooth((c.noise(16, 4, stretch=6) - 0.2) * 3) * 0.6
    c.finish(outline=0.0)


@sprite("world.leaves", 192, 192, count=70, size=6.5)
@sprite("world.leaves_small", 128, 128, count=22, size=6.0)
def leaves(c, count, size):
    random = c.random()
    tones = [p.GRASS_DRY, p.RUST, p.WOOD, p.WOOD_DARK, p.WOOD_PALE]
    reach = c.width / 2 - 14
    for index in range(count):
        a, b = random.random_sample(2) * 2 - 1
        x, y = a * reach * (0.4 + 0.6 * abs(a)), b * reach * (0.4 + 0.6 * abs(b))
        dx, dy = random.random_sample(2) * 2 - 1
        leaf = segment(c.x, c.y, x, y, x + dx * size, y + dy * size, size * 0.42, 0.6)
        c.paint(leaf, tones[index % len(tones)], lift=1.6, bevel=3, grain=0.25)
    c.finish(outline=0.3, shadow=0.35, reach=2)


@sprite("world.papers", 160, 128)
def papers(c):
    random = c.random()
    for angle in (12, -31, 64, -78):
        x, y = (random.random_sample(2) - 0.5) * (84, 60)
        u, v = turned(c.x - x, c.y - y, angle)
        c.paint(c.rough(box(u, v, 0, 0, 38, 27, 1), 1.0, 10), p.LINEN, lift=1.2, bevel=2, grain=0.12)
        lines = np.maximum(np.abs(v % 4 - 2) - 0.7, box(u, v, 0, 0, 30, 19))
        c.paint(lines, p.STEEL_DARK, cover=0.55)
    c.grime(0.5, 30, p.DIRT)
    c.finish(outline=0.3, shadow=0.4, reach=2)


@sprite("world.rubble", 256, 192)
def rubble(c):
    random = c.random()
    tones = [p.CONCRETE, p.BRICK, p.PLASTER, p.CONCRETE, p.STEEL_DARK]
    for index in range(64):
        a, b = random.random_sample(2) * 2 - 1
        x, y = a * abs(a) * 104, b * abs(b) * 74
        size = 3 + random.random_sample() * 12 * (1.2 - abs(a) * 0.8)
        spin = (random.random_sample() - 0.5) * 2
        u, v = (c.x - x) + (c.y - y) * spin, (c.y - y) - (c.x - x) * spin
        stone = c.rough(box(u, v, 0, 0, size * 2.1, size * 1.4, 2), 1.6, 7)
        c.paint(stone, tones[index % len(tones)], lift=size * 0.5, bevel=4, grain=0.3)
    c.grime(0.35, 30)
    c.finish(shadow=0.55, reach=4)
