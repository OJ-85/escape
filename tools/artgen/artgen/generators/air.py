"""The Air route: the medevac helicopter at Tanner Field, its rotor, and the parts it lacks."""

import math

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import icon, sprite
from ..shapes import box, circle, ellipse, polygon, segment

WHITE = rgb("b9bbb2")
# Never red: a red cross on white is protected by law.
GREEN = rgb("3f7253")
FUEL_DIRTY = rgb("4f4a2c")
FUEL_CLEAN = rgb("b79a4e")
JERRYCAN = rgb("55604a")


@sprite("air.helicopter", 1344, 512)
def helicopter(c):
    """A medevac helicopter, nine metres long, seen from above with its nose to the right."""
    for y in (-150, 150):
        c.paint(segment(c.x, c.y, -110, y, 380, y, 9), p.STEEL_DARK, lift=6, bevel=5, shine=0.4)
        for x in (10, 230):
            c.paint(segment(c.x, c.y, x, y * 0.4, x, y, 8), p.STEEL_DARK, lift=5, bevel=5, shine=0.3)
    boom = polygon(c.x, c.y, [(-120, -46), (-560, -18), (-560, 18), (-120, 46)])
    c.paint(boom, WHITE, lift=18, bevel=18, grain=0.15, shine=0.3)
    c.paint(polygon(c.x, c.y, [(-470, -92), (-420, -92), (-410, 92), (-460, 92)]), WHITE, lift=10, bevel=7, shine=0.3)
    c.paint(box(c.x, c.y, -590, 0, 96, 16, 6), GREEN, lift=20, bevel=6, shine=0.3)
    c.paint(segment(c.x, c.y, -590, 22, -590, 100, 5), p.STEEL_DARK, lift=10, bevel=4)
    c.paint(segment(c.x, c.y, -640, 34, -540, 34, 6, 6), p.STEEL, lift=12, bevel=4, shine=0.5)
    body = ellipse(c.x, c.y, 130, 0, 330, 126)
    c.paint(body, WHITE, lift=36, bevel=70, grain=0.15, shine=0.35)
    c.paint(np.maximum(ellipse(c.x, c.y, 130, 0, 322, 118), 300 - c.x), p.GLASS, lift=3, bevel=14, shine=1.0)
    c.paint(np.maximum(box(c.x, c.y, 380, 0, 180, 10, 2), body + 6), WHITE, lift=5, bevel=3)
    for side in (-1, 1):
        c.paint(box(c.x, c.y, 236, side * 98, 84, 22, 8), p.GLASS, lift=2, bevel=6, shine=0.9)
        c.carve(np.abs(box(c.x, c.y, 88, side * 84, 170, 60, 6)) - 0.5, 3, 0.4, 3)
        c.paint(np.maximum(box(c.x, c.y, 60, side * 116, 420, 10, 2), body + 5), GREEN, lift=1)
    c.paint(box(c.x, c.y, 30, 0, 260, 96, 30), WHITE, lift=16, bevel=20, grain=0.15, shine=0.3)
    for y in (-26, 26):
        c.paint(box(c.x, c.y, -76, y, 56, 26, 8), p.INK, lift=-8, bevel=5)
    for width, height in ((22, 66), (66, 22)):
        c.paint(box(c.x, c.y, 200, 0, width, height, 2), GREEN, lift=1.5, bevel=1)
    c.paint(circle(c.x, c.y, 77, 0, 30), p.STEEL_DARK, lift=16, bevel=8, shine=0.5)
    c.scratches(50, p.STEEL_DARK, 0.3, 60, within=c.alpha)
    c.tint(smooth((c.noise(70, 4) - 0.6) * 7), p.DIRT, 0.45)
    c.grime(0.45, 100, p.DIRT)
    c.finish(shadow=0.85, reach=12)


@sprite("air.rotor", 1344, 1344, blades=(0, 1, 2, 3))
@sprite("air.rotor_short", 1344, 1344, blades=(0, 1, 2))
def rotor(c, blades):
    """The main rotor on its hub. The short one lacks a blade, as the player finds it."""
    for blade in range(4):
        angle = math.radians(24 + blade * 90)
        x, y = math.cos(angle), math.sin(angle)
        reach = 640 if blade in blades else 74
        c.paint(segment(c.x, c.y, 0, 0, x * 74, y * 74, 13), p.STEEL, lift=10, bevel=5, shine=0.5)
        if blade in blades:
            c.paint(segment(c.x, c.y, x * 70, y * 70, x * reach, y * reach, 15), p.INK, lift=8, bevel=6, shine=0.3)
            c.paint(segment(c.x, c.y, x * 585, y * 585, x * 610, y * 610, 15), p.PAINT_YELLOW, lift=1)
    c.paint(circle(c.x, c.y, 0, 0, 34), p.STEEL_DARK, lift=16, bevel=10, shine=0.6)
    c.paint(circle(c.x, c.y, 0, 0, 13), p.STEEL, lift=8, bevel=5, shine=0.8)
    c.finish(shadow=0.4, reach=6)


@icon("air.rotor_blade", turn=-35)
def rotor_blade(c):
    c.paint(box(c.x, c.y, 8, 0, 108, 17, 4), p.INK, lift=8, bevel=6, shine=0.5)
    c.paint(box(c.x, c.y, 48, 0, 12, 17, 1), p.PAINT_YELLOW, lift=1)
    c.carve(segment(c.x, c.y, -36, 4, 58, 4, 0.4), 2, 0.35, 1.5)
    c.paint(box(c.x, c.y, -47, 0, 24, 22, 4), p.STEEL, lift=10, bevel=4, shine=0.8)
    for y in (-5, 5):
        c.paint(circle(c.x, c.y, -48, y, 3), p.STEEL_DARK, lift=3, bevel=2)
    c.scratches(10, p.STEEL, 0.5, 20, within=c.alpha)
    c.finish(outline=0.5)


@icon("air.avionics")
def avionics(c):
    c.paint(box(c.x, c.y, 0, 4, 104, 74, 5), p.STEEL_DARK, lift=12, bevel=5, grain=0.2, shine=0.3)
    for x, turn in ((-26, -50), (26, 20)):
        c.paint(circle(c.x, c.y, x, -4, 21), p.STEEL, lift=5, bevel=3, shine=0.8)
        c.paint(circle(c.x, c.y, x, -4, 17), p.INK, lift=-3, bevel=2, shine=0.8)
        end = (x + math.sin(math.radians(turn)) * 14, -4 - math.cos(math.radians(turn)) * 14)
        c.paint(segment(c.x, c.y, x, -4, *end, 1.5), p.PAINT, lift=2)
    for x in (-34, -17, 0, 17, 34):
        c.paint(box(c.x, c.y, x, 30, 9, 7, 2), p.PAINT_YELLOW if x == 0 else p.STEEL, lift=4, bevel=2)
    for index, colour in enumerate((p.BLOOD, p.CLOTH_BLUE, p.PAINT_YELLOW)):
        x = -30 + index * 14
        c.paint(segment(c.x, c.y, x, -32, x - 8 + index * 4, -54, 2.4), colour, lift=5, bevel=2)
    c.grime(0.3, 24)
    c.finish(outline=0.5)


@icon("air.fouled_fuel", liquid=FUEL_DIRTY, is_clean=False)
@icon("air.aviation_fuel", liquid=FUEL_CLEAN, is_clean=True)
def fuel_can(c, liquid, is_clean):
    c.paint(box(c.x, c.y, 0, 10, 72, 86, 8), JERRYCAN, lift=20, bevel=12, grain=0.15, shine=0.35)
    for x in (-18, 0, 18):
        c.paint(box(c.x, c.y, x, -40, 7, 14, 2), JERRYCAN, lift=10, bevel=3, shine=0.4)
    c.paint(box(c.x, c.y, -3, -49, 50, 8, 3), JERRYCAN, lift=14, bevel=4, shine=0.4)
    c.paint(box(c.x, c.y, 30, -42, 18, 16, 4), p.STEEL, lift=10, bevel=5, shine=0.7)
    c.paint(box(c.x, c.y, 0, 14, 46, 40, 4), liquid, lift=2, bevel=2, shine=0.5)
    if is_clean:
        c.paint(polygon(c.x, c.y, [(0, 0), (11, 18), (0, 29), (-11, 18)]), p.PAINT, lift=2, bevel=2)
    else:
        for x, y, size in ((-10, 6, 4), (8, 18, 6), (-6, 24, 3), (13, 4, 3)):
            c.paint(circle(c.x, c.y, x, y, size), p.INK, lift=1)
        c.tint(smooth((c.noise(18, 4) - 0.55) * 7), p.RUST, 0.6)
    c.scratches(10, p.STEEL, 0.4, 14, within=c.alpha)
    c.finish(outline=0.5)
