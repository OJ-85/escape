"""Furniture and hideout fittings, seen from straight above."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..registry import sprite
from ..shapes import box, circle, ellipse, segment, turned


def _planks(c, width, height, count, colour, lift):
    """A board surface made of planks along x."""
    tag = c.random().random_sample(count)
    step = height / count
    grain = c.noise(9, 4, stretch=12)
    for index in range(count):
        y = -height / 2 + step * (index + 0.5)
        tone = np.array(colour) * (0.82 + tag[index] * 0.34)
        c.paint(box(c.x, c.y, 0, y, width, step - 1.2, 1.5), tone, lift=lift, bevel=3, grain=0.2)
    c.shade(0.86 + grain * 0.28)


@sprite("world.sofa", 272, 128)
def sofa(c):
    c.paint(box(c.x, c.y, 0, 0, 248, 104, 12), p.CLOTH_BROWN, lift=8, bevel=8, grain=0.25)
    c.paint(box(c.x, c.y, 0, -38, 248, 28, 11), p.CLOTH_BROWN, lift=9, bevel=12, grain=0.25)
    for x in (-111, 111):
        c.paint(box(c.x, c.y, x, 4, 26, 96, 10), p.CLOTH_BROWN, lift=6, bevel=11, grain=0.25)
    for x in (-49, 49):
        cushion = c.rough(box(c.x, c.y, x, 14, 94, 72, 10), 1.5, 20)
        c.paint(cushion, np.array(p.CLOTH_BROWN) * 1.1, lift=5, bevel=16, grain=0.25)
        c.carve(cushion, 2, 0.4, 2)
    c.paint(c.rough(ellipse(c.x, c.y, 58, 20, 17, 11), 5, 9), p.LINEN, lift=3, bevel=4, grain=0.3)
    c.grime(0.45, 46)
    c.finish(shadow=0.7, reach=7)


@sprite("world.bed", 272, 152)
def bed(c):
    c.paint(box(c.x, c.y, 0, 0, 256, 132, 4), p.WOOD_DARK, lift=5, bevel=4, grain=0.3)
    c.paint(box(c.x, c.y, 3, 0, 240, 120, 9), p.LINEN, lift=8, bevel=10, grain=0.12)
    c.paint(c.rough(box(c.x, c.y, -92, 0, 46, 84, 14), 2, 20), p.LINEN, lift=7, bevel=15, grain=0.1)
    cover = c.rough(box(c.x, c.y, 45, 3, 160, 126, 9), 5, 34)
    c.paint(cover, p.CLOTH_BLUE, lift=5, bevel=8, grain=0.25)
    c.relief += (c.noise(26, 3, stretch=2) - 0.5) * 12 * np.clip(-cover / 10, 0, 1)
    c.tint(smooth((c.noise(40, 4) - 0.62) * 6), p.BLOOD_DARK, 0.45)
    c.grime(0.35, 50)
    c.finish(shadow=0.7, reach=7)


@sprite("world.table_kitchen", 208, 128)
def table(c):
    _planks(c, 188, 106, 5, p.WOOD, 12)
    c.paint(circle(c.x, c.y, -48, -16, 15), p.LINEN, lift=2, bevel=4, shine=0.4)
    c.carve(circle(c.x, c.y, -48, -16, 10), 1, 0.25, 1.5)
    c.paint(circle(c.x, c.y, 34, 22, 7), p.STEEL, lift=7, bevel=3, shine=0.6)
    c.paint(circle(c.x, c.y, 34, 22, 4.5), p.INK, lift=-4)
    u, v = turned(c.x - 40, c.y + 20, -24)
    c.paint(box(u, v, 0, 0, 40, 28, 1), p.LINEN, lift=1, bevel=1, grain=0.15)
    c.grime(0.4, 40)
    c.finish(shadow=0.75, reach=7)


@sprite("world.chair", 80, 80)
def chair(c):
    _planks(c, 50, 50, 3, p.WOOD, 7)
    c.paint(box(c.x, c.y, -27, 0, 9, 56, 3), p.WOOD_DARK, lift=9, bevel=4, grain=0.3)
    c.finish(shadow=0.7, reach=6)


@sprite("world.shelf", 272, 80)
def shelf(c):
    """Shop or cellar shelving, mostly looted."""
    c.paint(box(c.x, c.y, 0, 0, 256, 60, 2), p.STEEL, lift=10, bevel=3, grain=0.25, shine=0.25)
    c.paint(box(c.x, c.y, 0, 0, 246, 50, 1), p.STEEL_DARK, lift=-5, bevel=2, grain=0.3)
    random = c.random()
    tones = [p.RUST, p.LINEN, p.CLOTH_BLUE, p.CLOTH_GREEN, p.HAZARD, p.CONCRETE]
    for index in range(15):
        x, y = (random.random_sample(2) - 0.5) * (224, 28)
        w, h = 10 + random.random_sample(2) * 13
        if index % 3 == 0:
            c.paint(circle(c.x, c.y, x, y, w * 0.5), tones[index % 6], lift=7, bevel=3, shine=0.4)
        else:
            c.paint(box(c.x, c.y, x, y, w, h, 1.5), tones[index % 6], lift=8, bevel=3, grain=0.2)
    c.grime(0.5, 36)
    c.finish(shadow=0.75, reach=7)


@sprite("world.fridge", 112, 112)
def fridge(c):
    c.paint(box(c.x, c.y, -3, 0, 82, 88, 6), p.LINEN, lift=22, bevel=7, grain=0.1, shine=0.5)
    c.carve(np.abs(c.x - 28), 2.5, 0.5, 1.6)
    c.paint(box(c.x, c.y, 42, -20, 8, 34, 3), p.STEEL, lift=4, bevel=3, shine=0.6)
    c.tint(smooth((c.noise(26, 5) - 0.6) * 6), p.RUST, 0.6)
    c.grime(0.35, 40)
    c.finish(shadow=0.75, reach=7)


@sprite("world.counter", 272, 96)
def counter(c):
    """A kitchen run with a sink and a stove."""
    c.paint(box(c.x, c.y, 0, 0, 256, 78, 3), p.PLASTER, lift=14, bevel=4, grain=0.15, shine=0.3)
    c.paint(box(c.x, c.y, -58, -2, 78, 48, 9), p.STEEL, lift=2, bevel=3, shine=0.7)
    c.paint(box(c.x, c.y, -58, -2, 66, 37, 7), p.STEEL_DARK, lift=-10, bevel=6, shine=0.6)
    c.paint(segment(c.x, c.y, -58, -30, -58, -12, 3.5, 2.5), p.STEEL, lift=6, bevel=3, shine=0.8)
    c.paint(box(c.x, c.y, 76, 0, 78, 74, 2), p.STEEL_DARK, lift=2, bevel=3, shine=0.4)
    for x, y in ((58, -17), (95, -17), (58, 17), (95, 17)):
        ring = np.abs(np.sqrt((c.x - x) ** 2 + (c.y - y) ** 2) - 10) - 2.4
        c.paint(ring, p.INK, lift=2.5, bevel=2)
    c.tint(smooth((c.noise(30, 4) - 0.6) * 6), p.RUST, 0.5)
    c.grime(0.5, 40)
    c.finish(shadow=0.75, reach=7)


@sprite("world.generator", 144, 112)
def generator(c):
    c.paint(box(c.x, c.y, 0, 0, 122, 82, 7), p.STEEL_DARK, lift=6, bevel=4, shine=0.4)
    c.paint(box(c.x, c.y, -18, 0, 66, 66, 8), p.HAZARD, lift=14, bevel=14, grain=0.25, shine=0.4)
    c.paint(circle(c.x, c.y, -24, -8, 8), p.INK, lift=4, bevel=3, shine=0.5)
    for y in range(-24, 25, 8):
        c.paint(box(c.x, c.y, 36, y, 34, 4.5, 2), p.STEEL, lift=9, bevel=2, shine=0.4)
    c.paint(segment(c.x, c.y, 50, 34, 62, 46, 5), p.RUST, lift=6, bevel=4)
    for y in (-39, 39):
        c.paint(segment(c.x, c.y, -58, y, 58, y, 3), p.STEEL, lift=14, bevel=3, shine=0.6)
    c.grime(0.5, 30)
    c.finish(shadow=0.75, reach=7)


@sprite("world.workbench", 272, 128)
def workbench(c):
    _planks(c, 254, 104, 5, p.WOOD_PALE, 13)
    c.paint(box(c.x, c.y, -96, 30, 40, 30, 3), p.CLOTH_BLUE, lift=10, bevel=5, shine=0.5)
    c.paint(box(c.x, c.y, -96, 16, 52, 9, 2), p.STEEL, lift=6, bevel=3, shine=0.6)
    u, v = turned(c.x + 20, c.y + 14, 21)
    c.paint(segment(u, v, -22, 0, 26, 0, 3.5), p.WOOD_DARK, lift=3, bevel=3)
    c.paint(box(u, v, 28, 0, 13, 26, 3), p.STEEL, lift=5, bevel=4, shine=0.6)
    c.paint(box(c.x, c.y, 74, -18, 58, 40, 3), p.RUST, lift=10, bevel=4, grain=0.25)
    c.carve(np.where(np.abs(c.x - 74) < 26, np.abs(c.y + 18), 9.0), 2, 0.5, 1.5)
    random = c.random()
    for _ in range(16):
        x, y = random.random_sample(2) * (100, 40) + (10, 4)
        c.paint(circle(c.x, c.y, x, y, 2.2), p.STEEL, lift=2, bevel=2, shine=0.7)
    c.grime(0.4, 40)
    c.finish(shadow=0.75, reach=7)


@sprite("world.uv_lamp", 80, 112)
def uv_lamp(c):
    """A pair of tubes on a stand. Violet light in the game always means safety."""
    for y in (-34, 34):
        c.paint(segment(c.x, c.y, 0, 0, -26, y, 3.5, 2.5), p.STEEL_DARK, lift=4, bevel=3, shine=0.4)
    c.paint(box(c.x, c.y, 2, 0, 28, 88, 4), p.STEEL_DARK, lift=10, bevel=4, shine=0.4)
    for x in (-5, 9):
        c.paint(segment(c.x, c.y, x, -36, x, 36, 4.2), p.UV, lift=4, bevel=4, shine=0.8)
        c.paint(segment(c.x, c.y, x, -33, x, 33, 1.4), (0.93, 0.90, 1.0))
    c.finish(shadow=0.6, reach=6)


@sprite("world.door_wood", 136, 32, pivot=(4, 16))
def door_wood(c):
    """One metre wide. The pivot is the hinge."""
    c.paint(box(c.x, c.y, 0, 0, 128, 13, 2), p.WOOD, lift=10, bevel=4, grain=0.3)
    for y in (-9, 9):
        c.paint(circle(c.x, c.y, 50, y, 3.6), p.STEEL, lift=4, bevel=3, shine=0.7)
    c.finish(shadow=0.6, reach=5)


@sprite("world.window_frame", 128, 48)
def window(c):
    """A smashed window in a wall of one cell. It fits a wall 48 pixels thick."""
    c.paint(box(c.x, c.y, 0, 0, 128, 40, 0), p.WOOD_PALE, lift=5, bevel=3, grain=0.3)
    c.paint(box(c.x, c.y, 0, 0, 128, 18, 0), p.INK, lift=-6)
    random = c.random()
    for index in range(13):
        x = -60 + index * 10
        reach = 3 + random.random_sample() * 9
        side = 1 if index % 2 else -1
        c.paint(segment(c.x, c.y, x, side * 9, x + 3, side * (9 - reach), 3.5, 0.3), p.GLASS, shine=1.0)
    c.finish(outline=0.2)


@sprite("world.barricade", 144, 64)
def barricade(c):
    """Boards nailed across an opening."""
    for y, angle, tone in ((-9, 5, p.WOOD), (10, -7, p.WOOD_PALE), (0, 16, p.WOOD_DARK)):
        u, v = turned(c.x, c.y - y, angle)
        c.paint(c.rough(box(u, v, 0, 0, 134, 17, 1), 0.8, 12), tone, lift=6, bevel=3, grain=0.35)
        for x in (-56, 56):
            c.paint(circle(u, v, x, 3, 2.0), p.STEEL, lift=1.5, bevel=1, shine=0.6)
    c.grime(0.35, 26)
    c.finish(shadow=0.7, reach=6)
