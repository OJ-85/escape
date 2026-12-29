"""Inventory pictures of the supplies of the full set."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import icon
from ..shapes import box, circle, ellipse, polygon, segment

BLOOM = rgb("a07a86")


@icon("arsenal.adrenaline_shot", turn=-35)
def adrenaline_shot(c):
    c.paint(segment(c.x, c.y, 40, 0, 60, 0, 1.5, 0.7), p.REFLECTOR, lift=4, bevel=1, shine=1.0)
    c.paint(segment(c.x, c.y, -34, 0, 34, 0, 12), p.PAINT_YELLOW, lift=13, bevel=10, grain=0.12, shine=0.4)
    c.paint(box(c.x, c.y, 34, 0, 16, 18, 4), p.HAZARD, lift=9, bevel=5, shine=0.4)
    c.paint(box(c.x, c.y, -46, 0, 14, 16, 4), p.STEEL_DARK, lift=9, bevel=4, shine=0.5)
    c.paint(box(c.x, c.y, -4, 0, 34, 11, 3), p.GLASS, lift=3, bevel=3, shine=1.0)
    c.paint(box(c.x, c.y, -10, 1, 20, 7, 2), p.BRICK, lift=1, bevel=2, shine=0.6)
    c.scratches(8, p.INK, 0.35, 8, within=c.alpha)
    c.finish(outline=0.5)


@icon("arsenal.clotting_powder")
def clotting_powder(c):
    packet = polygon(c.x, c.y, [(-32, -42), (32, -42), (34, 42), (-34, 42)]) - 1
    c.paint(packet, p.CLOTH_GREEN, lift=11, bevel=12, grain=0.15, shine=0.4)
    for y in (-37, 37):
        c.carve(np.maximum(np.abs(c.y - y) - 0.4, packet + 1), 2.5, 0.35, 1.6)
    c.paint(box(c.x, c.y, 0, 2, 44, 46, 2), p.PAINT, lift=1, bevel=1, grain=0.15)
    drop = np.minimum(circle(c.x, c.y, 0, 9, 12), polygon(c.x, c.y, [(0, -18), (10, 4), (-10, 4)]))
    c.paint(drop, p.BLOOD, lift=1, bevel=2)
    c.paint(segment(c.x, c.y, -16, 22, 16, -14, 2.4), p.PAINT, lift=1)
    c.tint(smooth((c.noise(12, 3) - 0.62) * 8), p.INK, 0.3)
    c.finish(outline=0.5)


@icon("arsenal.bloom_extract")
def bloom_extract(c):
    c.paint(box(c.x, c.y, 0, 8, 38, 66, 12), p.GLASS, lift=13, bevel=13, shine=1.0)
    c.paint(box(c.x, c.y, 0, 16, 29, 45, 9), BLOOM, lift=3, bevel=10, shine=0.5)
    for index in range(7):
        x = -9 + index * 3
        sway = np.sin(index * 2.1) * 8
        c.paint(segment(c.x, c.y, x, 34, x + sway, 2 + index % 3 * 6, 1.6, 0.7), p.BONE, lift=2, bevel=1)
    c.paint(box(c.x, c.y, 0, -28, 22, 12, 3), p.GLASS, lift=9, bevel=5, shine=0.9)
    c.paint(box(c.x, c.y, 0, -40, 26, 16, 4), p.WOOD_PALE, lift=9, bevel=5, grain=0.4)
    c.tint(np.clip(1 - np.abs(segment(c.x, c.y, -13, -14, -13, 26, 1.2)), 0, 1), p.BONE, 0.6)
    c.finish(outline=0.5)


@icon("arsenal.prophylactic")
def prophylactic(c):
    card = box(c.x, c.y, 0, 0, 84, 62, 7)
    c.paint(card, p.REFLECTOR, lift=5, bevel=3, grain=0.12, shine=0.9)
    for row in (-1, 1):
        for column in (-1, 0, 1):
            x, y = column * 26, row * 14
            taken = row == 1 and column == 1
            c.paint(ellipse(c.x, c.y, x, y, 11, 9), p.STEEL if taken else p.UV, lift=-2 if taken else 8, bevel=6, shine=0.9)
            if taken:
                c.carve(segment(c.x, c.y, x - 7, y, x + 6, y - 3, 0.5), 3, 0.5, 2)
    c.carve(np.maximum(np.abs(c.y) - 0.3, card + 1), 1.8, 0.25, 1.4)
    c.finish(outline=0.5)


@icon("arsenal.caffeine_pills")
def caffeine_pills(c):
    c.paint(box(c.x, c.y, -6, 6, 46, 64, 8), p.HAZARD, lift=14, bevel=12, grain=0.1, shine=0.6)
    c.paint(box(c.x, c.y, -6, -32, 40, 18, 4), p.BONE, lift=11, bevel=6, shine=0.4)
    for x in range(-22, 14, 6):
        c.carve(segment(c.x, c.y, x, -38, x, -27, 0.5), 2, 0.25, 1.4)
    c.paint(box(c.x, c.y, -6, 8, 46, 34, 1), p.PAINT, lift=1, bevel=1, grain=0.12)
    c.paint(polygon(c.x, c.y, [(-2, -8), (-18, 11), (-8, 11), (-12, 24), (6, 4), (-5, 4)]), p.INK, lift=1)
    for x, y in ((30, 36), (42, 24), (24, 24)):
        c.paint(circle(c.x, c.y, x, y, 8), p.BONE, lift=6, bevel=4, shine=0.3)
        c.carve(segment(c.x, c.y, x - 6, y, x + 6, y, 0.4), 1.8, 0.3, 1.4)
    c.finish(outline=0.5)


@icon("arsenal.jerky", turn=-20)
def jerky(c):
    for index, (y, bend) in enumerate(((-24, 6), (0, -5), (24, 4))):
        shape = np.minimum(segment(c.x, c.y, -46, y, 0, y + bend, 9, 11), segment(c.x, c.y, 0, y + bend, 46, y - bend, 11, 8))
        c.paint(c.rough(shape, 7, 9), p.BLOOD_DARK if index == 1 else p.WOOD_DARK, lift=8, bevel=6, grain=0.5, shine=0.35)
        for line in (-4, 1, 6):
            c.carve(np.maximum(np.abs(c.y - y - line - bend * 0.4 - np.sin(c.x / 9 + index) * 1.6) - 0.3, shape + 2), 2, 0.3, 1.6)
        c.tint(smooth((c.noise(7, 3) - 0.6) * 8) * (shape < 0), p.BRICK, 0.6)
    c.finish(outline=0.5)


@icon("arsenal.moonshine")
def moonshine(c):
    c.paint(box(c.x, c.y, 0, 10, 58, 68, 13), p.GLASS, lift=16, bevel=16, shine=1.0)
    c.paint(box(c.x, c.y, 0, 18, 48, 48, 10), p.LINEN, lift=3, bevel=12, shine=0.7, cover=0.6)
    c.paint(box(c.x, c.y, 0, -34, 46, 17, 4), p.STEEL, lift=10, bevel=5, grain=0.15, shine=0.8)
    for y in (-37, -31):
        c.carve(segment(c.x, c.y, -20, y, 20, y, 0.4), 1.8, 0.3, 1.4)
    c.paint(box(c.x, c.y, 0, 16, 40, 24, 1), p.PAINT, lift=1, bevel=1, grain=0.2)
    for x in (-10, 0, 10):
        for lean in (-1, 1):
            c.paint(segment(c.x, c.y, x - 4 * lean, 9, x + 4 * lean, 23, 1.4), p.INK, lift=0.5)
    c.tint(np.clip(1 - np.abs(segment(c.x, c.y, -22, -12, -22, 30, 1.6)), 0, 1), p.BONE, 0.6)
    c.finish(outline=0.5)


@icon("arsenal.trauma_kit")
def trauma_kit(c):
    c.paint(np.abs(box(c.x, c.y, 0, -32, 34, 24, 8)) - 3, p.INK, lift=5, bevel=3)
    bag = box(c.x, c.y, 0, 8, 100, 62, 12)
    c.paint(bag, p.HAZARD, lift=16, bevel=13, grain=0.2)
    c.paint(np.maximum(np.abs(c.y + 6) - 2, bag + 1), p.INK, lift=2, bevel=1.5)
    c.paint(np.maximum(np.abs(np.abs(c.x) - 34) - 5, bag + 1), p.REFLECTOR, lift=2, bevel=1.5, shine=0.9)
    # No red cross on white: that sign belongs to the Red Cross.
    c.paint(circle(c.x, c.y, 0, 14, 17), p.CLOTH_GREEN, lift=3, bevel=2)
    c.paint(np.minimum(box(c.x, c.y, 0, 14, 22, 7), box(c.x, c.y, 0, 14, 7, 22)), p.BONE, lift=1, bevel=1)
    c.grime(0.35, 24)
    c.finish(outline=0.5)
