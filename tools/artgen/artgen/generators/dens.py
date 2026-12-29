"""What holds a den together: its heart and the veins it sends over the floor, the way in, the
lamps and their breakers. Bone white is infection, and here it is wet."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..registry import sprite
from ..shapes import box, circle, ellipse, joined, segment, turned

WET = tuple(0.55 * bone + 0.45 * blood for bone, blood in zip(p.BONE_SHADE, p.BLOOD))
SINEW = tuple(0.7 * bone + 0.3 * ink for bone, ink in zip(p.BONE_SHADE, p.INK))


class _Vessels:
    """Veins that wander, thin out and split, painted as one so that no joint shows."""

    def __init__(self, c, random):
        self.c, self.random = c, random
        self.nearest = np.full((c.height, c.width), 1e9)
        self.radius = np.ones((c.height, c.width))

    def _piece(self, ax, ay, bx, by, start, end):
        c = self.c
        dx, dy = bx - ax, by - ay
        along = np.clip(((c.x - ax) * dx + (c.y - ay) * dy) / max(dx * dx + dy * dy, 1e-9), 0.0, 1.0)
        thick = start + (end - start) * along
        edge = np.sqrt((c.x - ax - along * dx) ** 2 + (c.y - ay - along * dy) ** 2) - thick
        closer = edge < self.nearest
        self.nearest = np.where(closer, edge, self.nearest)
        self.radius = np.where(closer, thick, self.radius)

    def grow(self, x, y, dx, dy, length, thick, depth=0, wander=0.45):
        steps = max(4, round(length / 16))
        bend = 0.0
        for index in range(steps):
            bend = 0.6 * bend + (self.random.random_sample() - 0.5) * wander
            dx, dy = dx - dy * bend, dy + dx * bend
            size = float(np.sqrt(dx * dx + dy * dy))
            dx, dy = dx / size, dy / size
            nx, ny = x + dx * length / steps, y + dy * length / steps
            start, end = (thick * (1.0 - 0.82 * (index + late) / steps) for late in (0, 1))
            self._piece(x, y, nx, ny, start, end)
            if depth and index > 0 and self.random.random_sample() < 0.32:
                side = 1.0 if self.random.random_sample() < 0.5 else -1.0
                left = length * (1.0 - index / steps)
                self.grow(nx, ny, dx - dy * side * 0.8, dy + dx * side * 0.8, left * 0.75, end * 0.72, depth - 1, wander)
            x, y = nx, ny

    def paint(self, colour, height, **options):
        c = self.c
        edge = c.rough(self.nearest, 0.7, 7)
        mask = c.paint(edge, colour, grain=0.22, **options)
        inside = np.clip(-edge / self.radius, 0.0, 1.0)
        c.relief += height * self.radius * np.sqrt(np.maximum(1.0 - (1.0 - inside) ** 2, 0.0)) * mask


def _around(count, random):
    """Directions all the way round, unevenly. Without sin, so that every machine agrees."""
    for index in range(count):
        x, y = turned(1.0, 0.0, 360.0 * (index + 0.6 * random.random_sample()) / count)
        yield float(x), float(y)


@sprite("dens.heart_veins", 768, 768)
def heart_veins(c):
    """Lies under the heart and does not beat. It grips the floor."""
    stain = c.rough(circle(c.x, c.y, 0, 0, 215), 90, 120)
    dark = smooth(-stain / 120)
    c.colour[:] = np.array(p.BLOOD_DARK) * 0.55
    c.alpha = dark * 0.62
    c.shine = dark * 0.5
    random = c.random()
    veins = _Vessels(c, random)
    for x, y in _around(12, random):
        veins.grow(x * 60, y * 60, x, y, 240 + 130 * random.random_sample(), 9 + 7 * random.random_sample(), 2)
    veins.paint(SINEW, 1.0, shine=0.55)
    c.tint(smooth((c.noise(24, 4) - 0.55) * 6) * smooth(1.2 - np.sqrt(c.x**2 + c.y**2) / 330), p.BLOOD_DARK, 0.6)
    c.finish(outline=0.5, shadow=0.55, reach=6)


def _mass(c, sunk):
    """Lobes under one skin. `sunk` is how far they have fallen in."""
    lobes = ((-6, -8, 74, 64), (-58, 34, 44, 38), (52, -44, 46, 40), (58, 36, 40, 44), (-46, -52, 38, 34), (4, 66, 42, 34))
    flesh = joined([ellipse(c.x, c.y, x, y, rx * (1 - sunk * 0.2), ry * (1 - sunk * 0.2)) for x, y, rx, ry in lobes], 26)
    flesh = c.rough(flesh, 5, 22)
    c.paint(flesh, p.BONE_SHADE, lift=44 * (1 - sunk), bevel=58, grain=0.16, shine=0.9)
    inside = np.clip(-flesh / 3, 0.0, 1.0)
    for x, y, rx, ry in lobes:
        # Every lobe swells on its own, and the skin is thin and dark where two of them meet.
        c.relief += 13 * (1 - sunk) * smooth(-ellipse(c.x, c.y, x, y, rx * 0.8, ry * 0.8) / 26)
    crease = np.clip(1.0 - np.abs(c.noise(46, 3) - 0.5) * 13, 0.0, 1.0)
    c.tint(crease * inside, WET, 0.75)
    c.relief -= crease * inside * 5
    c.tint(smooth((c.noise(30, 5) - 0.5) * 5) * inside, p.BONE, 0.65)
    c.tint(smooth((c.noise(24, 4) - 0.56) * 7) * inside, p.BRUISE, 0.75)
    return flesh, inside


def _ribs(c, inside, open_by=0.0):
    """It has grown round somebody. The ribs still try to close."""
    for side in (-1, 1):
        for index, at in enumerate((-46, -23, 0, 23, 46)):
            reach = 74 - abs(at) * 0.42 + open_by * 10
            ax, ay = at * 1.05, side * (15 + open_by * 14)
            bx, by = at * 1.22 + 7, side * reach
            mx, my = (ax + bx) / 2 + 22, (ay + by) / 2 + side * 6
            rib = np.full(c.alpha.shape, 1e9)
            last = (ax, ay)
            for part in range(1, 9):
                # A quadratic curve from the breastbone over the bend to the open end.
                t = part / 8
                here = tuple((1 - t) * (1 - t) * u + 2 * t * (1 - t) * v + t * t * w for u, v, w in ((ax, mx, bx), (ay, my, by)))
                rib = np.minimum(rib, segment(c.x, c.y, *last, *here, 5.6 - 3.2 * (t - 0.125), 5.6 - 3.2 * t))
                last = here
            c.paint(c.rough(rib, 1.0, 9), p.BONE, lift=9, bevel=6, grain=0.22, shine=0.5, cover=inside)


@sprite("dens.heart", 320, 320)
def heart(c):
    random = c.random()
    roots = _Vessels(c, random)
    for x, y in _around(12, random):
        roots.grow(x * 58, y * 58, x, y, 96, 13 + 8 * random.random_sample(), 1, 0.7)
    roots.paint(SINEW, 1.1, shine=0.7)
    flesh, inside = _mass(c, 0.0)
    slit = c.rough(ellipse(c.x, c.y, 2, 0, 62, 15), 3, 14)
    c.tint(smooth((30 - slit) / 34) * inside, WET, 0.85)
    c.paint(slit, p.BLOOD_DARK, lift=-20, bevel=12, grain=0.3, shine=1.0)
    core = np.maximum(slit + 4, c.rough(ellipse(c.x, c.y, 0, 0, 46, 9), 3, 9))
    c.paint(core, p.BLOOD, lift=7, bevel=7, grain=0.4, shine=1.0)
    _ribs(c, inside)
    random = c.random()
    vessels = _Vessels(c, random)
    for x, y in _around(8, random):
        vessels.grow(x * 40, y * 30, x, y, 84, 4.4, 2, 0.8)
    vessels.nearest = np.maximum(vessels.nearest, 2.0 - 3.0 * inside)
    vessels.paint(WET, 1.2, shine=0.9)
    drops = c.noise(9, 2)
    c.shine = np.clip(c.shine + smooth((drops - 0.66) * 12) * inside, 0.0, 1.0)
    c.finish(outline=0.75, shadow=0.85, reach=12)


@sprite("dens.heart_cut", 320, 320)
def heart_cut(c):
    """Cut open and emptied. What it held in is on the floor."""
    pool = c.rough(ellipse(c.x, c.y, 10, 16, 124, 104), 26, 46)
    c.paint(pool, p.BLOOD_DARK, lift=1, bevel=6, grain=0.25, shine=1.0, cover=0.92)
    c.tint(smooth((c.noise(34, 4) - 0.5) * 5) * c.alpha, p.BLOOD, 0.45)
    flesh, inside = _mass(c, 0.72)
    c.tint(inside, p.BRUISE, 0.42)
    wound = c.rough(ellipse(c.x, c.y, 4, 2, 84, 34), 8, 20)
    c.paint(wound, p.BLOOD_DARK, lift=-18, bevel=16, grain=0.4, shine=0.9)
    c.tint(np.clip(1 - np.abs(wound) / 5, 0, 1), p.BLOOD, 0.8)
    for line in range(5):
        y = -20 + line * 10
        c.paint(c.rough(segment(c.x, c.y, -58 + line * 9, y, 40 + line * 7, y + 6, 1.6, 0.8), 1.4, 9), WET, lift=3, bevel=2, shine=0.8)
    _ribs(c, inside, 1.6)
    c.finish(outline=0.75, shadow=0.8, reach=12)


@sprite("dens.entrance", 256, 192)
def entrance(c):
    """Two steel leaves over a cellar stair. One is open, and something has used it."""
    c.paint(box(c.x, c.y, 0, 0, 226, 160, 5), p.CONCRETE, lift=8, bevel=5, grain=0.3)
    hole = box(c.x, c.y, 0, 0, 196, 130, 2)
    c.paint(hole, np.array(p.INK) * 0.35, lift=-14)
    for step in range(6):
        depth = 1.0 - step / 5.5
        c.paint(box(c.x, c.y, -86 + step * 20, 32, 18, 58, 1), np.array(p.CONCRETE) * (0.08 + 0.5 * depth * depth), lift=3 * depth, bevel=2, grain=0.3)
    for y, x, turn, width in ((-34, 0, 0, 196), (92, 6, 2, 190)):
        u, v = turned(c.x - x, c.y - y, turn)
        leaf = box(u, v, 0, 0, width, 60 if y < 0 else 22, 2)
        c.paint(leaf, p.STEEL_DARK, lift=7, bevel=3, grain=0.35, shine=0.45)
        for bolt in range(-80, 81, 32):
            c.paint(circle(u, v, bolt, 0 if y > 0 else -22, 2.6), p.STEEL, lift=3, bevel=2, shine=0.6)
    c.tint(smooth((c.noise(26, 5) - 0.5) * 6) * (c.y < -3), p.RUST, 0.7)
    random = c.random()
    roots = _Vessels(c, random)
    for y in (12, 26, 44, 56):
        roots.grow(40, y, -1.0, 0.3 if y > 30 else -0.3, 150, 6.5, 2)
    roots.paint(SINEW, 1.0, shine=0.6)
    for finger in range(4):
        # Out of the dark and over the edge.
        c.tint(np.clip(1.6 - c.rough(segment(c.x, c.y, 40 + finger * 7, 40, 46 + finger * 9, 88, 2.4, 1.2), 1.5, 8), 0, 1), p.BLOOD_DARK, 0.85)
    c.grime(0.45, 34)
    c.finish(outline=0.6, shadow=0.7)


def _cabinet(c, live):
    c.paint(box(c.x, c.y, 0, 0, 62, 78, 4), p.STEEL_DARK, lift=16, bevel=5, grain=0.25, shine=0.4)
    c.paint(box(c.x, c.y, 0, 0, 48, 64, 2), p.STEEL, lift=-4, bevel=3, grain=0.3, shine=0.3)
    for y in (-24, 24):
        c.paint(box(c.x, c.y, -8, y, 26, 7, 1), p.INK, lift=-3)
    lever = 9 if live else -9
    c.paint(box(c.x, c.y, -6, 0, 12, 34, 2), p.INK, lift=-5)
    c.paint(segment(c.x, c.y, -6, 0, -6, lever, 4.5), p.STEEL, lift=8, bevel=4, shine=0.7)
    c.paint(segment(c.x, c.y, -14, lever, 2, lever, 4.2), p.HAZARD, lift=6, bevel=4, grain=0.2, shine=0.5)
    c.paint(circle(c.x, c.y, 15, -14, 4.5), (0.62, 0.86, 0.60) if live else p.GLASS, lift=3, bevel=3, shine=1.0)
    c.tint(smooth((c.noise(16, 4) - 0.52) * 6), p.RUST, 0.55)
    c.paint(segment(c.x, c.y, 31, 10, 47, 10, 4), p.RUBBER, lift=7, bevel=4)
    c.scratches(8, p.BONE_SHADE, 0.5, 14, within=c.alpha)
    c.grime(0.4, 18)
    c.finish(outline=0.65, shadow=0.7)


@sprite("dens.breaker_off", 128, 128)
def breaker_off(c):
    _cabinet(c, False)


@sprite("dens.breaker_on", 128, 128)
def breaker_on(c):
    _cabinet(c, True)


@sprite("dens.lamp", 128, 64)
def lamp(c):
    """A tube light in a cage. The rust shows how long it has hung there."""
    c.paint(box(c.x, c.y, 0, 0, 108, 42, 7), p.STEEL_DARK, lift=9, bevel=5, grain=0.3, shine=0.4)
    c.paint(box(c.x, c.y, 0, 0, 92, 28, 4), (0.78, 0.80, 0.72), lift=4, bevel=5, grain=0.08, shine=0.8)
    for y in (-7, 7):
        c.paint(segment(c.x, c.y, -40, y, 40, y, 3.2), (0.93, 0.95, 0.88), lift=3, bevel=3, shine=0.9)
    for x in range(-36, 37, 18):
        c.paint(segment(c.x, c.y, x, -17, x, 17, 1.7), p.STEEL_DARK, lift=5, bevel=2, shine=0.4)
    c.paint(segment(c.x, c.y, -48, 0, 48, 0, 1.6), p.STEEL_DARK, lift=5, bevel=2, shine=0.4)
    c.tint(smooth((c.noise(18, 4) - 0.55) * 7), p.RUST, 0.6)
    c.grime(0.35, 20)
    c.finish(outline=0.65, shadow=0.6)
