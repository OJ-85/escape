"""What blueprints place: doors, windows, containers and the ways between levels. One cell each."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import box, circle, ellipse, polygon, segment, turned

CARD = rgb("8c6f4e")
CANVAS_BAG = rgb("66603f")


@sprite("world.door", 144, 128, pivot=(8, 64), colour=p.WOOD)
@sprite("world.door_metal", 144, 128, pivot=(8, 64), colour=p.STEEL)
def door(c, colour):
    """Closed, and the hinge is the pivot. Thicker than a real one, so that it reads at a glance."""
    metal = colour is p.STEEL
    c.paint(box(c.x, c.y, 0, 0, 128, 26, 2), colour, lift=12, bevel=4, grain=0.3, shine=0.5 if metal else 0.0)
    if metal:
        c.paint(box(c.x, c.y, 2, 0, 104, 10, 2), p.STEEL_DARK, lift=2, bevel=2, shine=0.4)
        c.tint(smooth((c.noise(22, 4) - 0.55) * 6), p.RUST, 0.6)
    else:
        for x in (-22, 22):
            c.carve(np.abs(c.x - x), 1.5, 0.45, 1.4)
    for y in (-17, 17):
        c.paint(segment(c.x, c.y, 50, np.sign(y) * 12, 50, y, 2.6), p.STEEL_DARK, lift=4, bevel=2)
        c.paint(circle(c.x, c.y, 50, y, 5), p.STEEL, lift=6, bevel=4, shine=0.8)
    c.paint(circle(c.x, c.y, -62, 0, 7), p.STEEL_DARK, lift=14, bevel=5, shine=0.5)
    c.grime(0.35, 30)
    c.finish(shadow=0.7, reach=6)


@sprite("world.door_broken", 144, 128, pivot=(8, 64))
def door_broken(c):
    """Splinters round an open way."""
    c.paint(circle(c.x, c.y, -62, 0, 7), p.STEEL_DARK, lift=10, bevel=5, shine=0.5)
    stump = [(-62, -12), (-34, -13), (-40, -4), (-26, 1), (-42, 5), (-36, 13), (-62, 12)]
    c.paint(polygon(c.x, c.y, stump), p.WOOD, lift=10, bevel=3, grain=0.3)
    for x, y, angle, length, tone in (
        (2, -26, 24, 52, p.WOOD),
        (30, 20, -38, 58, p.WOOD_DARK),
        (-8, 32, 8, 40, p.WOOD),
        (44, -18, 70, 30, p.WOOD_PALE),
    ):
        u, v = turned(c.x - x, c.y - y, angle)
        end = length / 2
        points = [(-end, -8), (end - 9, -7), (end, -1), (end - 6, 4), (end - 2, 8), (-end + 7, 7)]
        c.paint(polygon(u, v, points), tone, lift=5, bevel=2, grain=0.35)
    random = c.random()
    for _ in range(16):
        x, y = (random.random_sample(2) - 0.5) * (110, 96)
        dx, dy = (random.random_sample(2) - 0.5) * 14
        c.paint(segment(c.x, c.y, x, y, x + dx, y + dy, 1.8, 0.4), p.WOOD_PALE, lift=2, bevel=1)
    c.finish(shadow=0.55, reach=4)


@sprite("world.window", 128, 128, smashed=False)
@sprite("world.window_smashed", 128, 128, smashed=True)
def window(c, smashed):
    """Fills a cell of wall and looks the same from every side, because walls run both ways."""
    c.paint(box(c.x, c.y, 0, 0, 128, 128, 0), p.PLASTER, lift=5, bevel=3, grain=0.2)
    c.shade(np.full(c.alpha.shape, 0.6))
    c.paint(box(c.x, c.y, 0, 0, 108, 108, 2), p.WOOD_PALE, lift=5, bevel=3, grain=0.3)
    pane = box(c.x, c.y, 0, 0, 86, 86, 1)
    if not smashed:
        c.paint(pane, p.GLASS, lift=-5, bevel=2, shine=1.0)
        sheen = np.maximum(np.abs((c.x + c.y) % 64 - 32) - 7, pane + 2)
        c.tint(np.clip(0.5 - sheen, 0, 1), p.REFLECTOR, 0.30)
        for bar in (np.abs(c.x) - 4, np.abs(c.y) - 4):
            c.paint(np.maximum(bar, pane), p.WOOD_PALE, lift=5, bevel=3, grain=0.3)
    else:
        c.paint(pane, p.INK, lift=-8)
        random = c.random()
        for index in range(44):
            at, reach = -43 + (index % 11) * 8.6, 5 + random.random_sample() * 17
            x, y = turned(c.x, c.y, 90 * (index // 11))
            tooth = [(at - 5, -43), (at + 5, -43), (at + (random.random_sample() - 0.5) * 9, -43 + reach)]
            c.paint(polygon(x, y, tooth), p.GLASS, lift=4, bevel=2, shine=1.0)
        for _ in range(12):
            x, y = (random.random_sample(2) - 0.5) * 112
            c.paint(segment(c.x, c.y, x, y, x + 4, y + 3, 2.4, 0.4), p.REFLECTOR, lift=1, shine=1.0)
    c.grime(0.35, 30)
    c.finish(outline=0.3)


@sprite("world.container", 128, 128)
def cardboard(c):
    """A box somebody packed and left."""
    c.paint(box(c.x, c.y, 0, 0, 80, 78, 2), CARD, lift=16, bevel=4, grain=0.2)
    c.paint(box(c.x, c.y, 0, 0, 66, 62, 0), p.INK, lift=-10)
    for x, y, w, h, tone in ((-15, 4, 28, 40, p.CLOTH_BLUE), (15, -8, 26, 30, p.LINEN), (16, 20, 24, 14, p.RUST)):
        c.paint(box(c.x, c.y, x, y, w, h, 4), tone, lift=9, bevel=5, grain=0.25)
    for side, angle in ((-1, 3), (1, -5)):
        u, v = turned(c.x - side * 48, c.y, angle)
        c.paint(box(u, v, 0, 0, 20, 76, 1), CARD, lift=5, bevel=2, grain=0.2)
        c.carve(np.abs(c.x - side * 38), 1.5, 0.4, 1.5)
    c.grime(0.4, 30)
    c.finish(shadow=0.75, reach=5)


@sprite("world.container_shelf", 128, 128)
def container_shelf(c):
    c.paint(box(c.x, c.y, 0, 0, 114, 62, 2), p.STEEL, lift=14, bevel=3, grain=0.25, shine=0.3)
    c.paint(box(c.x, c.y, 0, 0, 102, 50, 1), p.STEEL_DARK, lift=-6, bevel=2, grain=0.3)
    for x, y, w, tone in ((-38, -8, 19, p.RUST), (-36, 14, 17, p.LINEN), (-12, 2, 0, p.CLOTH_GREEN), (32, -10, 0, p.HAZARD)):
        if w:
            c.paint(circle(c.x, c.y, x, y, w / 2), tone, lift=9, bevel=3, shine=0.5)
            c.carve(circle(c.x, c.y, x, y, w / 2 - 3), 1, 0.4, 1)
        else:
            c.paint(box(c.x, c.y, x, y, 24, 30 if x < 0 else 18, 2), tone, lift=10, bevel=3, grain=0.2)
    c.paint(box(c.x, c.y, 26, 13, 34, 13, 1), CARD, lift=9, bevel=2, grain=0.2)
    c.grime(0.45, 34)
    c.finish(shadow=0.75, reach=5)


@sprite("world.container_fridge", 128, 128, colour=p.LINEN)
@sprite("world.container_locker", 128, 128, colour=p.CLOTH_BLUE)
def container_cabinet(c, colour):
    c.paint(box(c.x, c.y, -2, 0, 88, 92, 6), colour, lift=22, bevel=7, grain=0.1, shine=0.5)
    c.carve(np.abs(c.y - 30), 2.5, 0.55, 1.6)
    c.paint(box(c.x, c.y, -24, 50, 34, 8, 3), p.STEEL, lift=8, bevel=3, shine=0.7)
    if colour is p.LINEN:
        c.paint(box(c.x, c.y, 12, -14, 20, 26, 1), p.PAINT_YELLOW, lift=1, bevel=1)
    else:
        for y in (-22, -12, -2):
            c.carve(box(c.x, c.y, 0, y, 44, 1, 0), 2, 0.6, 2)
    c.tint(smooth((c.noise(26, 5) - 0.6) * 6), p.RUST, 0.6)
    c.grime(0.35, 40)
    c.finish(shadow=0.75, reach=5)


@sprite("world.table", 128, 128)
def table(c):
    for index in range(4):
        tone = p.WOOD if index % 2 else p.WOOD_PALE
        c.paint(box(c.x, c.y, 0, -33 + index * 22, 112, 21, 1), tone, lift=11, bevel=2, grain=0.35)
    c.paint(np.abs(circle(c.x, c.y, 24, -14, 9)) - 1.2, p.WOOD_DARK)
    c.scratches(9, p.WOOD_DARK, 0.6, 24, within=c.alpha)
    c.grime(0.4, 34)
    c.finish(shadow=0.75, reach=5)


@sprite("world.link_ladder", 128, 128)
def ladder(c):
    for x in (-26, 26):
        c.paint(segment(c.x, c.y, x, -60, x, 60, 5.5), p.STEEL, lift=12, bevel=5, grain=0.2, shine=0.5)
    for y in range(-48, 49, 19):
        c.paint(segment(c.x, c.y, -24, y, 24, y, 4), p.STEEL, lift=9, bevel=4, grain=0.2, shine=0.6)
    c.tint(smooth((c.noise(20, 4) - 0.58) * 6), p.RUST, 0.7)
    c.finish(shadow=0.8, reach=4)


@sprite("world.link_stairs", 128, 128)
def stairs(c):
    """Eight steps that get darker toward the bottom."""
    c.paint(box(c.x, c.y, 0, 0, 124, 126, 1), p.INK)
    for index in range(8):
        y = -55 + index * 15.7
        c.paint(box(c.x, c.y, 0, y, 108, 13.5, 1), p.CONCRETE, lift=14 - index, bevel=2, grain=0.2)
    c.shade(np.clip(0.98 - (c.y + 64) / 128 * 0.72, 0.2, 1.0))
    for x in (-58, 58):
        c.paint(segment(c.x, c.y, x, -58, x, 58, 3.6), p.STEEL_DARK, lift=16, bevel=3.6, shine=0.5)
    c.grime(0.35, 30)
    c.finish(shadow=0.6, reach=3)


@sprite("world.link_hatch", 128, 128)
def hatch(c):
    c.paint(box(c.x, c.y, 0, 0, 108, 108, 4), p.STEEL_DARK, lift=5, bevel=4, grain=0.2, shine=0.3)
    c.paint(box(c.x, c.y, 0, 0, 92, 92, 3), p.STEEL, lift=6, bevel=4, grain=0.25, shine=0.45)
    lug = np.abs((c.x + c.y) % 20 - 10) + np.abs((c.x - c.y) % 20 - 10) - 5
    c.relief += np.clip(-np.maximum(lug, box(c.x, c.y, 0, 0, 80, 80)), 0, 2)
    for y in (-30, 30):
        c.paint(box(c.x, c.y, -48, y, 12, 20, 2), p.STEEL_DARK, lift=5, bevel=3, shine=0.4)
    c.paint(np.maximum(np.abs(ellipse(c.x, c.y, 28, 0, 9, 17)) - 3, 26 - c.x), p.HAZARD, lift=5, bevel=3)
    c.tint(smooth((c.noise(26, 5) - 0.52) * 6), p.RUST, 0.6)
    c.finish(shadow=0.6, reach=4)


@sprite("progression.backpack", 128, 128)
def backpack(c):
    """The pack a dead player left. It stands out by its shape, not by a colour of its own."""
    for side in (-1, 1):
        strap = np.abs(ellipse(c.x, c.y, side * 24, 26, 15, 30)) - 4
        c.paint(strap, p.LEATHER, lift=5, bevel=4, grain=0.2)
    c.paint(box(c.x, c.y, 0, 0, 72, 84, 20), CANVAS_BAG, lift=22, bevel=22, grain=0.25)
    c.paint(box(c.x, c.y, 0, -44, 80, 20, 9), p.CLOTH_BROWN, lift=16, bevel=9, grain=0.25)
    for x in (-24, 24):
        c.paint(box(c.x, c.y, x, -44, 6, 22, 1), p.LEATHER, lift=4, bevel=2)
        c.paint(box(c.x, c.y, x, -8, 7, 52, 1), p.LEATHER, lift=4, bevel=2)
        c.paint(box(c.x, c.y, x, 2, 11, 9, 2), p.STEEL, lift=4, bevel=2, shine=0.8)
    c.paint(box(c.x, c.y, 0, 20, 46, 30, 8), CANVAS_BAG, lift=9, bevel=8, grain=0.25)
    c.carve(np.maximum(np.abs(c.y - 12) - 0.5, np.abs(c.x) - 22), 2, 0.6, 1.6)
    c.grime(0.4, 26)
    c.finish(shadow=0.8, reach=5)
