"""Street and yard props, seen from straight above. One metre is 128 pixels."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..registry import sprite
from ..shapes import box, circle, ellipse, polygon, segment, turned


def _mirror(points):
    return points + [(x, -y) for x, y in reversed(points)]


def _panel(c, points, colour, **options):
    """A shape that is the same on both sides of the car."""
    distance = polygon(c.x, c.y, _mirror(points))
    c.paint(distance, colour, **options)
    return distance


@sprite("world.car_sedan", 608, 272, body=p.CAR_TEAL, burnt=False)
@sprite("world.car_sedan_cream", 608, 272, body=p.CAR_CREAM, burnt=False)
@sprite("world.car_burnt", 608, 272, body=p.RUST, burnt=True)
def car(c, body, burnt):
    """An old four-door car that points right. 4.5 by 1.8 metres."""
    shine = 0.0 if burnt else 0.65
    glass = p.INK if burnt else p.GLASS
    for x in (-176, 178):
        for y in (-106, 106):
            c.paint(box(c.x, c.y, x, y, 78, 24, 6), p.RUBBER, lift=4, bevel=6)
    hull = [(-284, -62), (-276, -92), (-240, -108), (-60, -113), (120, -112), (236, -104)]
    hull += [(274, -84), (286, -50)]
    outer = _panel(c, hull, body, lift=16, bevel=30, grain=0.16, shine=shine)
    # Bonnet and boot are pressed panels with their own gaps.
    bonnet = [(98, -86), (250, -78), (268, -46)]
    boot = [(-272, -56), (-262, -80), (-196, -88)]
    for points in (bonnet, boot):
        c.carve(polygon(c.x, c.y, _mirror(points)), 3.0, 0.55, 1.8)
    for y in (-34, 34):
        c.carve(segment(c.x, c.y, 112, y, 262, y * 0.82, 0.5), 1.2, 0.18, 4.0)
    # The cabin: glass all round, then the roof on top of it.
    cabin = [(-190, -74), (-150, -88), (52, -88), (104, -76)]
    _panel(c, cabin, glass, lift=9, bevel=26, shine=0.0 if burnt else 1.0)
    roof = [(-134, -66), (-112, -73), (18, -73), (36, -62)]
    _panel(c, roof, body, lift=7, bevel=14, grain=0.16, shine=shine)
    for x in (-52,):
        for y in (-81, 81):
            c.paint(box(c.x, c.y, x, y, 9, 16), body, shine=shine)
    for x in (-134, -44, 66):
        door = np.where(np.abs(c.y) > 88, np.abs(c.x - x), 99.0)
        c.carve(np.where(outer < -2, door, 99.0), 2.5, 0.6, 1.8)
    for y in (-1, 1):
        c.paint(box(c.x, c.y, 84, y * 117, 20, 13, 5), body, lift=5, bevel=5)
        c.paint(ellipse(c.x, c.y, 268, y * 74, 9, 19), p.LINEN if not burnt else p.INK, shine=1.0)
        c.paint(box(c.x, c.y, -277, y * 72, 9, 30, 2), p.BLOOD if not burnt else p.INK, shine=0.8)
        # Wipers
        blade = segment(c.x, c.y, 94, y * 8, 74, y * 62, 1.4)
        c.paint(blade, p.INK)
    if burnt:
        char = smooth((c.noise(90, 5) - 0.32) * 3.2)
        c.tint(char, p.INK, 0.85)
        c.tint(smooth((c.noise(34, 5) - 0.55) * 5), p.CONCRETE, 0.35)
        c.shade(1.0 + (c.noise(6, 3) - 0.5) * 0.5)
    else:
        c.scratches(26, p.STEEL, 0.35, 44)
        rust = smooth((c.noise(38, 5) - 0.63) * 7) * np.clip((outer + 46) / 40, 0.15, 1.0)
        c.tint(rust, p.RUST, 0.85)
        c.shine *= 1.0 - rust
        # One star of cracks in the windscreen.
        for angle in range(0, 360, 40):
            u, v = turned(c.x - 82, c.y + 30, angle + 11)
            crack = np.where((u > 0) & (u < 26), np.abs(v), 99.0)
            c.tint(np.clip(1.2 - crack, 0, 1), p.LINEN, 0.6)
        c.grime(0.42, 90, p.DIRT)
    c.finish(shadow=0.75, reach=9)


@sprite("world.dumpster", 272, 176)
def dumpster(c):
    c.paint(box(c.x, c.y, 0, 0, 236, 138, 5), p.CLOTH_GREEN, lift=20, bevel=8, grain=0.3, shine=0.3)
    c.paint(box(c.x, c.y, 0, 6, 214, 112, 3), p.INK, lift=-10)
    for x in (-54, 54):
        lid = box(c.x, c.y, x, 2, 104, 116, 5)
        c.paint(lid, p.STEEL_DARK, lift=6, bevel=10, grain=0.25, shine=0.35)
        for y in (-34, 0, 34):
            c.carve(box(c.x, c.y, x, y, 84, 16, 4), 1.5, 0.25, 2.0)
    for x in (-122, 122):
        c.paint(box(c.x, c.y, x, 0, 14, 60, 3), p.STEEL_DARK, lift=3, bevel=3)
    c.tint(smooth((c.noise(40, 5) - 0.55) * 5), p.RUST, 0.7)
    c.grime(0.45, 50)
    c.finish(shadow=0.75, reach=8)


@sprite("world.trash_bag", 96, 96)
def trash_bag(c):
    c.paint(c.rough(ellipse(c.x, c.y, 0, 2, 32, 29), 5, 22), p.RUBBER, lift=22, bevel=30, shine=0.7)
    folds = np.abs(c.noise(24, 4) - 0.5) * 12
    c.relief -= np.clip(3.0 - folds, 0.0, 3.0) * 1.8
    c.paint(c.rough(circle(c.x, c.y, 3, -4, 6), 2.5, 6), p.STEEL_DARK, lift=6, bevel=5, shine=0.6)
    c.finish(shadow=0.7, reach=6)


@sprite("world.barrel", 96, 96, colour=p.RUST)
@sprite("world.barrel_blue", 96, 96, colour=p.CLOTH_BLUE)
def barrel(c, colour):
    c.paint(circle(c.x, c.y, 0, 0, 37), colour, lift=20, bevel=5, grain=0.3, shine=0.3)
    c.paint(circle(c.x, c.y, 0, 0, 32), colour, lift=-4, bevel=2, grain=0.35, shine=0.25)
    c.carve(circle(c.x, c.y, 0, 0, 33), 2, 0.6, 2)
    for x, y, r in ((-17, 6, 6), (16, -10, 3.5)):
        c.paint(circle(c.x, c.y, x, y, r), p.STEEL_DARK, lift=3, bevel=3, shine=0.4)
    c.tint(smooth((c.noise(24, 5) - 0.5) * 5), p.RUST, 0.6)
    c.grime(0.4, 24)
    c.finish(shadow=0.75, reach=7)


@sprite("world.tyre", 96, 96)
def tyre(c):
    ring = np.abs(np.sqrt(c.x**2 + c.y**2) - 28) - 11
    c.paint(ring, p.RUBBER, lift=10, bevel=11, grain=0.2, shine=0.15)
    c.carve(circle(c.x, c.y, 0, 0, 26), 1.2, 0.3, 1.5)
    c.grime(0.5, 20, p.DIRT)
    c.finish(shadow=0.7, reach=6)


@sprite("world.traffic_cone", 64, 64)
def traffic_cone(c):
    c.paint(box(c.x, c.y, 0, 0, 44, 44, 6), p.HAZARD, lift=3, bevel=4, grain=0.25)
    for radius, colour in ((16, p.HAZARD), (11.5, p.LINEN), (8, p.HAZARD), (3.5, p.INK)):
        c.paint(circle(c.x, c.y, 0, 0, radius), colour, lift=7, bevel=5, grain=0.15)
    c.grime(0.4, 18, p.DIRT)
    c.finish(shadow=0.7, reach=5)


@sprite("world.barrier", 288, 80)
def barrier(c):
    """A cordon barrier of the containment authority."""
    for x in (-104, 104):
        c.paint(box(c.x, c.y, x, 0, 13, 62, 2), p.STEEL_DARK, lift=5, bevel=4, shine=0.4)
    plank = box(c.x, c.y, 0, 0, 262, 20, 2)
    c.paint(plank, p.LINEN, lift=9, bevel=4, grain=0.15)
    stripes = np.maximum(np.abs((c.x + c.y + 1000) % 44 - 22) - 11, plank)
    c.paint(stripes, p.HAZARD, grain=0.2)
    c.scratches(14, p.STEEL_DARK, 0.6, 20, within=c.alpha)
    c.grime(0.45, 40)
    c.finish(shadow=0.7, reach=6)


@sprite("world.fence_wood", 512, 48)
def fence_wood(c):
    """Four metres of garden fence. The pales show their tops."""
    c.paint(box(c.x, c.y, 0, 5, 508, 7), p.WOOD_DARK, lift=5, bevel=3, grain=0.3)
    tag = c.random().random_sample(40)
    for index in range(32):
        x = -248 + index * 16
        if tag[index] > 0.93:
            continue
        shift = (tag[(index * 7) % 40] - 0.5) * 3.5
        tone = np.array(p.WOOD) * (0.72 + tag[index] * 0.45)
        c.paint(box(c.x, c.y, x, shift - 2, 13.5, 9, 1), tone, lift=9, bevel=3, grain=0.3)
    for x in (-250, 0, 250):
        c.paint(box(c.x, c.y, x, 9, 14, 14, 2), p.WOOD_DARK, lift=9, bevel=3, grain=0.3)
    c.finish(shadow=0.7, reach=6)


@sprite("world.lamp_post", 256, 96, pivot=(40, 48))
def lamp_post(c):
    """A street lamp: the foot is the pivot and the arm reaches right over the road."""
    x = c.x + 128
    c.paint(circle(x, c.y, 40, 0, 17), p.CONCRETE, lift=4, bevel=4, grain=0.2)
    c.paint(circle(x, c.y, 40, 0, 9), p.STEEL_DARK, lift=16, bevel=8, shine=0.4)
    c.paint(segment(x, c.y, 40, 0, 196, 0, 5, 3.6), p.STEEL_DARK, lift=10, bevel=5, shine=0.4)
    c.paint(box(x, c.y, 212, 0, 56, 24, 9), p.STEEL, lift=10, bevel=9, grain=0.2, shine=0.4)
    c.tint(smooth((c.noise(24, 4) - 0.6) * 6), p.RUST, 0.6)
    c.finish(shadow=0.5, reach=5)


@sprite("world.hydrant", 64, 64)
def hydrant(c):
    c.paint(box(c.x, c.y, 0, 0, 46, 15, 4), p.RUST, lift=8, bevel=6, grain=0.2)
    c.paint(circle(c.x, c.y, 0, 0, 15), p.RUST, lift=14, bevel=12, grain=0.25, shine=0.2)
    c.paint(circle(c.x, c.y, 0, 0, 5), p.STEEL, lift=5, bevel=3, shine=0.4)
    c.finish(shadow=0.7, reach=5)


@sprite("world.mailbox", 64, 80)
def mailbox(c):
    c.paint(box(c.x, c.y, 0, 0, 32, 58, 5), p.STEEL, lift=14, bevel=15, grain=0.2, shine=0.5)
    c.paint(box(c.x, c.y, 19, 10, 5, 18, 1), p.HAZARD, lift=5, bevel=2)
    c.tint(smooth((c.noise(20, 4) - 0.55) * 5), p.RUST, 0.6)
    c.finish(shadow=0.7, reach=6)


def _branches(c, random, x, y, dx, dy, thick, depth):
    """A bough that forks until it is thin. Directions stay plain numbers."""
    length = 15 + thick * 5.0
    ex, ey = x + dx * length, y + dy * length
    # Only the box around the bough is painted, or a tree would take seconds.
    c.paint(segment(c.x, c.y, x, y, ex, ey, thick, thick * 0.72), p.WOOD_DARK, lift=thick, bevel=thick)
    if depth == 0:
        return
    for side in (-1, 1):
        lean = side * (0.25 + 0.5 * random.random_sample())
        ndx, ndy = dx - dy * lean, dy + dx * lean
        size = 1.0 / float(np.sqrt(ndx * ndx + ndy * ndy))
        _branches(c, random, ex, ey, ndx * size, ndy * size, thick * 0.68, depth - 1)


@sprite("world.tree_dead", 512, 512, depth=4)
def tree_dead(c, depth):
    """Bare crown. It is drawn above characters, on the roof side of the street level."""
    random = c.random()
    for dx, dy in ((1, 0.1), (0.35, 0.94), (-0.7, 0.7), (-0.95, -0.3), (-0.1, -1), (0.75, -0.66)):
        _branches(c, random, 0, 0, dx, dy, 9.5, depth)
    c.paint(circle(c.x, c.y, 0, 0, 17), p.WOOD_DARK, lift=14, bevel=14, grain=0.4)
    c.shade(1.0 + (c.noise(8, 3) - 0.5) * 0.7)
    c.finish(outline=0.3)


@sprite("world.bush", 192, 192)
def bush(c):
    random = c.random()
    tones = [p.GRASS, p.GRASS_DRY, p.WOOD_DARK, p.GRASS]
    for index in range(130):
        a, b = random.random_sample(2) * 2 - 1
        if a * a + b * b > 1.0:
            continue
        x, y = a * 66, b * 62
        high = 1.0 - (a * a + b * b)
        leaf = segment(c.x, c.y, x, y, x + a * 18, y + b * 18, 7.5, 1.5)
        tone = np.array(tones[index % 4]) * (0.50 + 0.6 * high)
        c.paint(leaf, tone, lift=1.5 + high * 1.5, bevel=5, grain=0.3)
    c.finish(shadow=0.6, reach=9)
