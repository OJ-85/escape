"""Inventory pictures of the worn gear of the full set."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import icon
from ..shapes import box, circle, ellipse, polygon, segment

NIGHT = rgb("6f9a4c")


@icon("arsenal.riot_helmet")
def riot_helmet(c):
    c.paint(ellipse(c.x, c.y, 0, -10, 42, 40), p.CLOTH_BLUE, lift=20, bevel=22, grain=0.1, shine=0.5)
    c.paint(box(c.x, c.y, 0, 24, 70, 22, 9), p.INK, lift=8, bevel=7, grain=0.15)
    visor = polygon(c.x, c.y, [(-38, -14), (38, -14), (42, 16), (26, 42), (-26, 42), (-42, 16)]) - 4
    c.paint(visor, p.GLASS, lift=9, bevel=8, shine=1.0, cover=0.88)
    c.tint(np.clip(1 - np.abs(segment(c.x, c.y, -26, 30, -14, -8, 3)), 0, 1), p.REFLECTOR, 0.7)
    c.paint(box(c.x, c.y, 0, -16, 88, 7, 3), p.STEEL_DARK, lift=6, bevel=3, shine=0.6)
    for side in (-1, 1):
        c.paint(circle(c.x, c.y, side * 42, -14, 7), p.STEEL, lift=6, bevel=4, shine=0.7)
    c.scratches(18, p.LINEN, 0.45, 16, within=c.alpha)
    c.grime(0.25, 22)
    c.finish(outline=0.5)


@icon("arsenal.night_goggles")
def night_goggles(c):
    strap = np.maximum(np.abs(ellipse(c.x, c.y, 0, -8, 50, 30)) - 5, c.y + 2)
    c.paint(strap, p.CLOTH_GREEN, lift=5, bevel=4, grain=0.3)
    c.paint(box(c.x, c.y, 0, 2, 84, 22, 8), p.INK, lift=10, bevel=7, grain=0.15)
    c.paint(box(c.x, c.y, 0, -14, 26, 18, 4), p.STEEL_DARK, lift=9, bevel=4, shine=0.5)
    for side in (-1, 1):
        c.paint(circle(c.x, c.y, side * 22, 14, 21), p.STEEL_DARK, lift=16, bevel=7, grain=0.15, shine=0.5)
        c.paint(circle(c.x, c.y, side * 22, 14, 14), NIGHT, lift=3, bevel=9, shine=1.0)
        c.tint(np.clip(1 - circle(c.x, c.y, side * 22 - 5, 9, 3), 0, 1), p.BONE, 0.8)
        c.carve(np.abs(circle(c.x, c.y, side * 22, 14, 17)), 2, 0.4, 1.5)
    c.finish(outline=0.5)


@icon("arsenal.kevlar_vest")
def kevlar_vest(c):
    body = polygon(c.x, c.y, [(-34, -26), (-22, -46), (-12, -46), (-9, -28), (9, -28), (12, -46), (22, -46), (34, -26), (31, 42), (-31, 42)]) - 3
    c.paint(body, p.STEEL_DARK, lift=15, bevel=9, grain=0.25)
    c.paint(box(c.x, c.y, 0, -8, 50, 17, 2), p.INK, lift=3, bevel=2, grain=0.2)
    c.paint(box(c.x, c.y, 0, -8, 36, 7, 1), p.PAINT, lift=1, bevel=1)
    for x in (-19, 0, 19):
        c.paint(box(c.x, c.y, x, 22, 16, 24, 3), p.STEEL_DARK, lift=9, bevel=4, grain=0.25)
        c.paint(box(c.x, c.y, x, 14, 17, 7, 2), p.INK, lift=3, bevel=2)
    for side in (-1, 1):
        c.paint(box(c.x, c.y, side * 34, 10, 9, 14, 2), p.INK, lift=5, bevel=2)
    c.grime(0.35, 24)
    c.finish(outline=0.5)


@icon("arsenal.ghillie_cloak")
def ghillie_cloak(c):
    body = polygon(c.x, c.y, [(-14, -44), (14, -44), (34, -8), (42, 40), (-42, 40), (-34, -8)]) - 4
    c.paint(c.rough(body, 9, 7), p.CLOTH_GREEN, lift=12, bevel=12, grain=0.4)
    c.paint(ellipse(c.x, c.y, 0, -26, 13, 15), p.INK, lift=2, bevel=4)
    random = c.random()
    for _index in range(110):
        x, y = random.uniform(-40, 40), random.uniform(-44, 40)
        if abs(x) > 16 + (y + 44) * 0.32 or (abs(x) < 13 and -42 < y < -12):
            continue
        colour = (p.GRASS, p.GRASS_DRY, p.CLOTH_BROWN, p.CLOTH_GREEN)[random.randint(4)]
        c.paint(segment(c.x, c.y, x, y, x + random.uniform(-5, 5), y + random.uniform(9, 17), 2.4, 0.8), colour, lift=3, bevel=2, grain=0.2)
    c.finish(outline=0.5)


@icon("arsenal.handler_jacket")
def handler_jacket(c):
    for side in (-1, 1):
        sleeve = segment(c.x, c.y, side * 28, -24, side * 44, 26, 16, 15)
        c.paint(sleeve, p.WOOD_PALE, lift=13, bevel=13, grain=0.4)
        for at in (0.15, 0.4, 0.65, 0.9):
            x, y = side * (28 + 16 * at), -24 + 50 * at
            c.carve(np.maximum(segment(c.x, c.y, x - 15, y + side * 4, x + 15, y - side * 4, 0.4), sleeve + 1), 3, 0.3, 2)
    body = polygon(c.x, c.y, [(-22, -40), (22, -40), (30, -20), (28, 40), (-28, 40), (-30, -20)]) - 3
    c.paint(body, p.LINEN, lift=15, bevel=11, grain=0.4)
    c.paint(np.maximum(np.abs(c.x) - 5, body + 1), p.LEATHER, lift=3, bevel=2)
    for y in (-18, 2, 22):
        c.paint(box(c.x, c.y, 0, y, 20, 6, 2), p.LEATHER, lift=4, bevel=2)
        c.paint(box(c.x, c.y, 6, y, 5, 8, 1), p.STEEL, lift=3, bevel=1.5, shine=0.8)
    for x, y in ((38, 8), (42, 14), (35, 16)):
        c.carve(circle(c.x, c.y, x, y, 1.5), 4, 0.7, 2)
    c.paint(box(c.x, c.y, 0, -41, 36, 12, 5), p.LEATHER, lift=8, bevel=5)
    c.grime(0.35, 24)
    c.finish(outline=0.5)


@icon("arsenal.binoculars")
def binoculars(c):
    c.paint(np.maximum(np.abs(ellipse(c.x, c.y, 0, -26, 40, 22)) - 2.2, c.y + 26), p.LEATHER, lift=4, bevel=2)
    for side in (-1, 1):
        c.paint(segment(c.x, c.y, side * 13, -28, side * 23, 26, 10, 18), p.INK, lift=14, bevel=12, grain=0.2, shine=0.3)
        c.paint(box(c.x, c.y, side * 13, -34, 21, 9, 3), p.STEEL_DARK, lift=6, bevel=3, shine=0.5)
        c.paint(ellipse(c.x, c.y, side * 24, 36, 18, 9), p.STEEL_DARK, lift=6, bevel=3, shine=0.6)
        c.paint(ellipse(c.x, c.y, side * 24, 37, 13, 6), p.CLOTH_BLUE, lift=3, bevel=4, shine=1.0)
    c.paint(box(c.x, c.y, 0, -4, 16, 26, 4), p.STEEL_DARK, lift=8, bevel=4, shine=0.4)
    c.paint(box(c.x, c.y, 0, -18, 10, 12, 3), p.STEEL, lift=6, bevel=3, shine=0.6)
    c.scratches(12, p.STEEL, 0.4, 10, within=c.alpha)
    c.finish(outline=0.55)


@icon("arsenal.lock_gun", turn=-15)
def lock_gun(c):
    c.paint(segment(c.x, c.y, 22, -18, 58, -18, 2.2, 1.2), p.STEEL, lift=5, bevel=2, shine=0.9)
    c.paint(segment(c.x, c.y, 8, 0, 24, 38, 9, 8), p.STEEL, lift=9, bevel=6, grain=0.2, shine=0.6)
    c.paint(segment(c.x, c.y, -14, -2, 2, 32, 4, 4), p.STEEL_DARK, lift=6, bevel=4, shine=0.7)
    c.paint(polygon(c.x, c.y, [(-30, -30), (22, -30), (30, -20), (22, -4), (-24, -4), (-34, -16)]) - 2, p.STEEL, lift=12, bevel=7, grain=0.2, shine=0.7)
    c.paint(circle(c.x, c.y, -16, -17, 8), p.STEEL_DARK, lift=6, bevel=3, shine=0.7)
    for turn in range(6):
        angle = turn * np.pi / 3
        c.carve(circle(c.x, c.y, -16 + 6 * np.cos(angle), -17 + 6 * np.sin(angle), 0.6), 2, 0.5, 1.2)
    c.paint(box(c.x, c.y, 10, -17, 20, 9, 1), p.BRICK, lift=2, bevel=1)
    c.scratches(12, p.INK, 0.4, 10, within=c.alpha)
    c.grime(0.25, 18)
    c.finish(outline=0.5)


@icon("arsenal.multitool")
def multitool(c):
    for side in (-1, 1):
        c.paint(segment(c.x, c.y, side * 4, -10, side * 26, 42, 8, 7), p.STEEL, lift=10, bevel=5, grain=0.2, shine=0.7)
        c.carve(segment(c.x, c.y, side * 9, 2, side * 24, 38, 1.4), 3, 0.4, 2)
        jaw = polygon(c.x, c.y, [(side * 1, -14), (side * 13, -18), (side * 10, -40), (side * 1.5, -50)])
        c.paint(jaw, p.STEEL_DARK, lift=8, bevel=4, shine=0.8)
        for y in (-42, -38, -34, -30):
            c.carve(segment(c.x, c.y, side * 1, y, side * 6, y, 0.4), 1.6, 0.4, 1.2)
    c.paint(polygon(c.x, c.y, [(28, 34), (50, 2), (48, -10), (40, -4), (20, 26)]), p.REFLECTOR, lift=4, bevel=3, shine=1.0)
    c.paint(segment(c.x, c.y, -26, 34, -46, 4, 3, 2), p.STEEL, lift=4, bevel=2, shine=0.8)
    c.paint(circle(c.x, c.y, 0, -12, 7), p.STEEL, lift=8, bevel=4, shine=0.9)
    c.scratches(12, p.INK, 0.35, 10, within=c.alpha)
    c.finish(outline=0.5)


@icon("arsenal.headlamp")
def headlamp(c):
    c.paint(np.abs(ellipse(c.x, c.y, 0, -4, 48, 34)) - 6, p.CLOTH_BLUE, lift=6, bevel=4, grain=0.3)
    c.paint(np.maximum(np.abs(ellipse(c.x, c.y, 0, -4, 48, 34)) - 1, -c.y - 60), p.REFLECTOR, lift=1, bevel=1)
    c.paint(box(c.x, c.y, 0, 26, 48, 32, 8), p.STEEL_DARK, lift=13, bevel=7, grain=0.15, shine=0.4)
    c.paint(circle(c.x, c.y, 0, 26, 14), p.STEEL, lift=6, bevel=4, shine=0.8)
    c.paint(circle(c.x, c.y, 0, 26, 10), p.BONE, lift=2, bevel=8, shine=1.0)
    c.tint(smooth(1 - circle(c.x, c.y, 0, 26, 0) / 9), p.PAINT_YELLOW, 0.35)
    c.paint(box(c.x, c.y, 18, 13, 7, 5, 2), p.BRICK, lift=4, bevel=2)
    c.grime(0.2, 20)
    c.finish(outline=0.5)


@icon("arsenal.uv_torch", turn=-35)
def uv_torch(c):
    c.paint(segment(c.x, c.y, -48, 0, 16, 0, 11), p.INK, lift=12, bevel=9, grain=0.2, shine=0.4)
    for x in range(-40, 8, 8):
        c.carve(segment(c.x, c.y, x, -10, x, 10, 0.5), 2.4, 0.3, 1.6)
    c.paint(polygon(c.x, c.y, [(12, -12), (30, -20), (46, -20), (46, 20), (30, 20), (12, 12)]), p.STEEL_DARK, lift=14, bevel=9, shine=0.6)
    c.paint(box(c.x, c.y, 47, 0, 9, 38, 4), p.UV, lift=7, bevel=4, shine=1.0)
    c.tint(smooth(1 - np.abs(c.x - 48) / 14) * c.alpha, p.UV, 0.5)
    c.paint(box(c.x, c.y, -6, -9, 14, 6, 2), p.UV, lift=4, bevel=2, shine=0.6)
    c.scratches(10, p.STEEL, 0.4, 10, within=c.alpha)
    c.finish(outline=0.5)
