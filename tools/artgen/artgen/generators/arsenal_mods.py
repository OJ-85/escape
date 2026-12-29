"""Inventory pictures of the weapon mods of the full set."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import icon
from ..shapes import box, circle, ellipse, polygon, segment

ACID = rgb("8a9440")


@icon("arsenal.weighted_head", turn=-30)
def weighted_head(c):
    c.paint(segment(c.x, c.y, -54, 0, 20, 0, 6.5), p.WOOD, lift=7, bevel=6, grain=0.3)
    c.paint(box(c.x, c.y, 26, 0, 40, 46, 9), p.STEEL_DARK, lift=16, bevel=9, grain=0.25, shine=0.5)
    for y in (-13, 13):
        c.paint(box(c.x, c.y, 26, y, 42, 5, 1), p.STEEL, lift=3, bevel=2, shine=0.8)
        for x in (13, 39):
            c.paint(circle(c.x, c.y, x, y, 3.6), p.RUST, lift=4, bevel=2, shine=0.5)
    c.grime(0.35, 20)
    c.finish(outline=0.5)


@icon("arsenal.grip_tape", turn=-30)
def grip_tape(c):
    c.paint(segment(c.x, c.y, -54, -8, 54, -8, 9), p.WOOD, lift=8, bevel=7, grain=0.3)
    c.paint(segment(c.x, c.y, -44, -8, 22, -8, 11), p.INK, lift=4, bevel=7, grain=0.3)
    for x in range(-48, 26, 11):
        c.carve(segment(c.x, c.y, x, 4, x + 8, -20, 0.4), 2.4, 0.2, 1.8)
        c.tint(np.clip(1.4 - np.abs(segment(c.x, c.y, x + 2, 4, x + 10, -20, 0)), 0, 1) * c.alpha, p.STEEL, 0.4)
    c.paint(np.maximum(circle(c.x, c.y, 26, 28, 19), -circle(c.x, c.y, 26, 28, 8)), p.INK, lift=9, bevel=5, grain=0.2)
    _rings(c, 26, 28, (11, 14, 17))
    c.finish(outline=0.45)


def _rings(c, x, y, radii):
    for radius in radii:
        c.tint(np.clip(1.0 - np.abs(circle(c.x, c.y, x, y, radius)), 0, 1), p.STEEL, 0.5)


@icon("arsenal.reinforced_core", turn=-30)
def reinforced_core(c):
    c.paint(segment(c.x, c.y, -52, 0, 52, 0, 8), p.WOOD, lift=8, bevel=7, grain=0.3)
    for y in (-10, 10):
        c.paint(box(c.x, c.y, 0, y, 88, 8, 2), p.STEEL, lift=8, bevel=3, grain=0.2, shine=0.7)
    for x in (-34, 0, 34):
        c.paint(box(c.x, c.y, x, 0, 10, 38, 3), p.STEEL_DARK, lift=5, bevel=3, shine=0.6)
        for y in (-15, 15):
            c.paint(circle(c.x, c.y, x, y, 3.4), p.REFLECTOR, lift=4, bevel=2, shine=0.9)
    c.scratches(12, p.LINEN, 0.35, 12, within=c.alpha)
    c.finish(outline=0.5)


@icon("arsenal.barbed_wire", turn=-30)
def barbed_wire(c):
    c.paint(segment(c.x, c.y, -54, 0, 54, 0, 8), p.WOOD_PALE, lift=8, bevel=7, grain=0.3)
    for index, x in enumerate(range(-40, 44, 13)):
        c.paint(segment(c.x, c.y, x - 6, 13, x + 6, -13, 1.6), p.STEEL, lift=5, bevel=1.4, shine=0.7)
        y = 12 if index % 2 else -12
        at = x - 5 if index % 2 else x + 5
        for lean in (-7, 7):
            c.paint(segment(c.x, c.y, at - lean, y - 6, at + lean, y + 6, 1.4, 0.8), p.STEEL, lift=5, bevel=1, shine=0.9)
    c.tint(smooth((c.noise(14, 4) - 0.55) * 7), p.RUST, 0.7)
    c.finish(outline=0.5)


@icon("arsenal.caustic_edge", turn=-35)
def caustic_edge(c):
    c.paint(box(c.x, c.y, 0, 14, 104, 16, 2), p.STEEL, lift=6, bevel=4, grain=0.3, shine=0.7)
    c.tint(smooth((c.y - 12) / 5 + (c.noise(9, 3) - 0.5) * 3), ACID, 0.8)
    for x in (-22, 22):
        c.paint(box(c.x, c.y, x, -10, 34, 22, 8), p.GLASS, lift=12, bevel=9, shine=1.0)
        c.paint(box(c.x, c.y, x + 2, -10, 26, 15, 6), ACID, lift=2, bevel=6, shine=0.9)
        c.paint(segment(c.x, c.y, x, 0, x + 4, 12, 2), p.INK, lift=4, bevel=2)
    c.paint(segment(c.x, c.y, -46, -10, 46, -10, 1.6), p.STEEL_DARK, lift=2, bevel=1, shine=0.6)
    for x, y in ((-34, 34), (4, 38), (30, 32)):
        c.paint(ellipse(c.x, c.y, x, y, 4, 6), ACID, lift=4, bevel=4, shine=1.0)
    c.finish(outline=0.5)


@icon("arsenal.suppressor", turn=-35)
def suppressor(c):
    c.paint(box(c.x, c.y, -46, 0, 16, 18, 2), p.STEEL, lift=8, bevel=7, shine=0.8)
    c.paint(box(c.x, c.y, 6, 0, 92, 32, 4), p.INK, lift=15, bevel=14, grain=0.15, shine=0.6)
    for x in range(-26, 44, 14):
        c.carve(np.maximum(np.abs(c.x - x) - 0.4, np.abs(c.y) - 16), 2.6, 0.45, 2)
    c.paint(ellipse(c.x, c.y, 50, 0, 4, 14), p.STEEL_DARK, lift=2, bevel=2, shine=0.6)
    c.paint(ellipse(c.x, c.y, 51, 0, 2, 5), (0.02, 0.02, 0.02), lift=-3)
    c.scratches(14, p.STEEL, 0.5, 12, within=c.alpha)
    c.finish(outline=0.4)


@icon("arsenal.laser_sight", turn=-25)
def laser_sight(c):
    red = rgb("c2402e")
    c.paint(box(c.x, c.y, -10, 0, 66, 30, 6), p.STEEL_DARK, lift=13, bevel=8, grain=0.15, shine=0.5)
    c.paint(box(c.x, c.y, -10, 19, 48, 9, 2), p.INK, lift=6, bevel=3, shine=0.4)
    for x in (-24, 4):
        c.paint(circle(c.x, c.y, x, 19, 3.4), p.STEEL, lift=4, bevel=2, shine=0.9)
    c.paint(box(c.x, c.y, 26, 0, 9, 22, 3), p.STEEL, lift=6, bevel=4, shine=0.8)
    c.paint(box(c.x, c.y, 46, 0, 34, 2.6, 1), red, shine=1.0)
    c.paint(circle(c.x, c.y, 31, 0, 4), red, lift=2, bevel=2, shine=1.0)
    c.paint(box(c.x, c.y, -18, -6, 24, 6, 2), p.PAINT_YELLOW, lift=1)
    c.finish(outline=0.5)


@icon("arsenal.extended_magazine", turn=12)
def extended_magazine(c):
    brass = rgb("a98645")
    c.paint(segment(c.x, c.y, -12, -42, 12, -44, 6, 5), brass, lift=8, bevel=6, shine=0.9)
    body = polygon(c.x, c.y, [(-18, -38), (18, -38), (22, 34), (-14, 38)]) - 2
    c.paint(body, p.STEEL_DARK, lift=12, bevel=7, grain=0.2, shine=0.6)
    for index in range(5):
        c.paint(circle(c.x, c.y, 1 + index * 0.8, -24 + index * 12, 3), brass, lift=-2, shine=0.8)
    c.paint(box(c.x, c.y, 4, 42, 48, 11, 3), p.INK, lift=12, bevel=4, shine=0.4)
    c.scratches(10, p.STEEL, 0.5, 12, within=c.alpha)
    c.finish(outline=0.5)
