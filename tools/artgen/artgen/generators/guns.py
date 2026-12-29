"""Firearms, bombs and what they shoot. Held pictures lie along the x axis with the grip as pivot."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import icon, sprite
from ..shapes import box, circle, ellipse, polygon, segment

BLUED = rgb("50555c")
BRASS = rgb("a98645")
SHELL_RED = rgb("8c3a2c")
SIGNAL = rgb("b4622c")


def _wood(c, distance, lift=6, bevel=4):
    c.paint(distance, p.WOOD, lift=lift, bevel=bevel, grain=0.35, shine=0.3)


@sprite("weapons.pistol", 44, 16, pivot=(8, 8))
def pistol_above(c):
    c.paint(box(c.x, c.y, 2, 0, 36, 9, 2), BLUED, lift=6, bevel=3, grain=0.15, shine=0.7)
    c.paint(box(c.x, c.y, -13, 0, 10, 7, 2), p.INK, lift=2, bevel=2)
    c.carve(box(c.x, c.y, 4, 0, 10, 4, 1), 1.5, 0.4, 1.2)
    c.finish(outline=0.6)


@sprite("weapons.flare_gun", 48, 20, pivot=(10, 10))
def flare_gun_above(c):
    c.paint(box(c.x, c.y, 3, 0, 36, 13, 4), SIGNAL, lift=8, bevel=5, grain=0.15, shine=0.4)
    c.paint(box(c.x, c.y, 19, 0, 5, 15, 2), p.STEEL_DARK, lift=5, bevel=2, shine=0.6)
    c.paint(box(c.x, c.y, -14, 0, 10, 9, 3), p.INK, lift=2, bevel=3)
    c.finish(outline=0.6)


@sprite("weapons.shotgun", 128, 20, pivot=(40, 10))
def shotgun_above(c):
    _wood(c, segment(c.x, c.y, -58, 0, -28, 0, 6.4, 4.6))
    c.paint(segment(c.x, c.y, -24, 0, 58, 0, 4.0), BLUED, lift=6, bevel=3, grain=0.2, shine=0.7)
    c.paint(box(c.x, c.y, -16, 0, 24, 11, 2), p.STEEL_DARK, lift=5, bevel=3, shine=0.6)
    _wood(c, box(c.x, c.y, 18, 0, 24, 12, 5))
    c.finish(outline=0.6)


@sprite("weapons.rifle", 144, 20, pivot=(42, 10))
def rifle_above(c):
    _wood(c, segment(c.x, c.y, -66, 0, -30, 0, 6.0, 4.4))
    c.paint(segment(c.x, c.y, -10, 0, 68, 0, 2.6), BLUED, lift=5, bevel=2, grain=0.2, shine=0.7)
    _wood(c, box(c.x, c.y, 10, 0, 44, 9, 4))
    c.paint(box(c.x, c.y, -20, 0, 24, 9, 2), p.STEEL_DARK, lift=5, bevel=3, shine=0.6)
    c.paint(segment(c.x, c.y, -30, 0, -4, 0, 3.4), p.INK, lift=7, bevel=3, shine=0.8)
    c.paint(segment(c.x, c.y, -22, 4, -22, 8, 1.4), p.STEEL, lift=4, bevel=1, shine=0.8)
    c.finish(outline=0.6)


@icon("weapons.crossbow", turn=-45, zoom=1.0, shift=(-3, 3))
@sprite("weapons.crossbow", 112, 96, pivot=(24, 48))
def crossbow_above(c):
    for side in (-1, 1):
        limb = segment(c.x, c.y, 34, side * 3, 20, side * 40, 4, 2)
        c.paint(limb, p.STEEL_DARK, lift=6, bevel=3, grain=0.2, shine=0.6)
        c.paint(segment(c.x, c.y, 20, side * 40, -6, 0, 0.9), p.LINEN, lift=4, bevel=0.8)
    _wood(c, segment(c.x, c.y, -50, 0, 38, 0, 6, 4.4))
    c.paint(segment(c.x, c.y, -6, 0, 48, 0, 1.6), p.STEEL, lift=6, bevel=1, shine=0.9)
    c.paint(polygon(c.x, c.y, [(46, -3), (54, 0), (46, 3)]), p.STEEL, lift=6, bevel=2, shine=0.9)
    c.finish(outline=0.6)


# --- Seen from the side, for the inventory


@icon("weapons.pistol", turn=-14, zoom=1.2, shift=(0, 2))
def pistol_side(c):
    c.paint(polygon(c.x, c.y, [(-30, -4), (-10, -4), (-15, 30), (-34, 27)]), p.LEATHER, lift=9, bevel=7,
            grain=0.3)
    for y in range(4, 26, 4):
        c.carve(segment(c.x, c.y, -29, y, -15, y - 2, 0.4), 1.6, 0.3, 1.5)
    guard = np.abs(ellipse(c.x, c.y, 0, 4, 11, 9)) - 1.8
    c.paint(guard, BLUED, lift=5, bevel=2, shine=0.6)
    c.paint(segment(c.x, c.y, 0, -2, -2, 8, 1.6), p.STEEL, lift=4, bevel=1.4, shine=0.8)
    c.paint(box(c.x, c.y, 4, -4, 70, 9, 2), p.STEEL_DARK, lift=8, bevel=3, grain=0.2, shine=0.5)
    c.paint(box(c.x, c.y, 4, -14, 74, 15, 3), BLUED, lift=11, bevel=5, grain=0.2, shine=0.8)
    for x in range(-28, -14, 4):
        c.carve(segment(c.x, c.y, x, -20, x, -9, 0.4), 2, 0.4, 1.4)
    c.carve(box(c.x, c.y, 8, -15, 18, 7, 1), 2, 0.4, 1.4)
    c.scratches(10, p.STEEL, 0.5, 14, within=c.alpha)
    c.finish(outline=0.55)


@icon("weapons.shotgun", turn=-40, zoom=1.02, barrel=3.6, scope=False)
@icon("weapons.rifle", turn=-40, zoom=1.02, barrel=2.4, scope=True)
def long_gun_side(c, barrel, scope):
    _wood(c, polygon(c.x, c.y, [(-64, -4), (-62, 14), (-52, 14), (-26, 2), (-18, -6), (-26, -9)]), 10, 6)
    c.paint(segment(c.x, c.y, 0, -6, 64, -6, barrel), BLUED, lift=8, bevel=barrel, grain=0.2, shine=0.8)
    if scope:
        _wood(c, box(c.x, c.y, 8, -1, 58, 9, 4), 9, 4)
        c.paint(segment(c.x, c.y, -18, -17, 14, -17, 4.0), p.INK, lift=9, bevel=4, shine=0.8)
        for x in (-20, 16):
            c.paint(box(c.x, c.y, x, -17, 8, 11, 2), p.STEEL_DARK, lift=5, bevel=3, shine=0.7)
        for x in (-10, 6):
            c.paint(box(c.x, c.y, x, -11, 4, 7), p.STEEL_DARK, lift=4, bevel=1)
        c.paint(segment(c.x, c.y, -14, -3, -18, 7, 1.6), p.STEEL, lift=6, bevel=1, shine=0.9)
        c.paint(circle(c.x, c.y, -18, 8, 3), p.STEEL, lift=6, bevel=3, shine=0.9)
    else:
        c.paint(segment(c.x, c.y, 2, 2, 56, 2, 3.2), BLUED, lift=6, bevel=3, grain=0.2, shine=0.7)
        _wood(c, box(c.x, c.y, 26, 2, 26, 11, 4), 11, 5)
        for x in range(17, 37, 4):
            c.carve(segment(c.x, c.y, x, -3, x, 7, 0.4), 1.6, 0.35, 1.5)
    c.paint(box(c.x, c.y, -8, -4, 34, 13, 3), p.STEEL_DARK, lift=10, bevel=4, grain=0.15, shine=0.6)
    c.paint(np.abs(ellipse(c.x, c.y, -12, 6, 8, 6)) - 1.4, p.STEEL_DARK, lift=5, bevel=1.4, shine=0.5)
    c.scratches(10, p.STEEL, 0.4, 14, within=c.alpha)
    c.finish(outline=0.55)


@icon("weapons.flare_gun", turn=-14, zoom=1.2, shift=(0, 2))
def flare_gun_side(c):
    c.paint(polygon(c.x, c.y, [(-32, -4), (-10, -4), (-12, 30), (-34, 30)]), p.INK, lift=9, bevel=7, grain=0.3)
    c.paint(np.abs(ellipse(c.x, c.y, -1, 5, 11, 9)) - 2, SIGNAL, lift=5, bevel=2)
    c.paint(box(c.x, c.y, 2, -12, 66, 22, 6), SIGNAL, lift=13, bevel=9, grain=0.18, shine=0.4)
    c.paint(box(c.x, c.y, 36, -12, 10, 27, 3), p.STEEL_DARK, lift=8, bevel=4, shine=0.6)
    c.paint(segment(c.x, c.y, -30, -20, -36, -28, 2.6), p.STEEL, lift=5, bevel=2, shine=0.8)
    c.grime(0.3, 20)
    c.finish(outline=0.55)


# --- What they shoot


def _cartridge(c, x, y, length, radius, tip):
    c.paint(box(c.x, c.y, x, y, radius * 2, length, 1.5), BRASS, lift=radius, bevel=radius, grain=0.12, shine=0.9)
    c.paint(box(c.x, c.y, x, y + length / 2, radius * 2.3, 3.4, 1), BRASS, lift=2, bevel=1.5, shine=0.9)
    nose = [(x - radius * 0.86, y - length / 2), (x - radius * 0.5, y - length / 2 - tip * 0.65),
            (x, y - length / 2 - tip), (x + radius * 0.5, y - length / 2 - tip * 0.65),
            (x + radius * 0.86, y - length / 2)]
    c.paint(polygon(c.x, c.y, nose), p.RUST, lift=radius * 0.9, bevel=radius, grain=0.1, shine=0.8)


@icon("weapons.pistol_rounds", radius=9, length=30, tip=17, places=((-26, 10), (0, 2), (26, 12)))
@icon("weapons.rifle_rounds", radius=7.5, length=48, tip=28, places=((-24, 14), (0, 8), (24, 16)))
def rounds(c, radius, length, tip, places):
    for x, y in places:
        _cartridge(c, x, y, length, radius, tip)
    c.grime(0.25, 18)
    c.finish(outline=0.5)


@icon("weapons.shells")
def shells(c):
    for x, y in ((-26, 4), (4, -4), (32, 8)):
        c.paint(box(c.x, c.y, x, y - 6, 24, 50, 3), SHELL_RED, lift=11, bevel=11, grain=0.2, shine=0.3)
        for ridge in range(-28, 14, 6):
            c.carve(segment(c.x, c.y, x - 11, y + ridge, x + 11, y + ridge, 0.3), 0.8, 0.14, 1.4)
        c.paint(box(c.x, c.y, x, y + 26, 26, 16, 2), BRASS, lift=12, bevel=12, grain=0.12, shine=0.9)
        c.paint(box(c.x, c.y, x, y + 34, 29, 4, 1), BRASS, lift=3, bevel=2, shine=0.9)
    c.finish(outline=0.5)


@icon("weapons.bolts", turn=-45)
def bolts(c):
    for y in (-20, 0, 20):
        c.paint(segment(c.x, c.y, -44, y, 40, y, 2.6), p.WOOD_PALE, lift=5, bevel=2.5, grain=0.3)
        c.paint(polygon(c.x, c.y, [(36, y - 6), (58, y), (36, y + 6), (40, y)]), p.STEEL, lift=6, bevel=4, shine=0.9)
        for side in (-1, 1):
            vane = [(-52, y + side * 8), (-30, y + side * 7), (-22, y + side), (-46, y + side)]
            c.paint(polygon(c.x, c.y, vane[::side]), p.BRICK, lift=3, bevel=2, grain=0.3)
    c.finish(outline=0.5)


@icon("weapons.flares", turn=-60)
def flares(c):
    for y in (-22, 0, 22):
        c.paint(box(c.x, c.y, -2, y, 66, 17, 3), SIGNAL, lift=9, bevel=8, grain=0.15, shine=0.3)
        c.paint(box(c.x, c.y, -34, y, 12, 18, 2), BRASS, lift=9, bevel=8, shine=0.9)
        c.paint(box(c.x, c.y, 12, y, 9, 17.5), p.PAINT, lift=9, bevel=8)
        c.paint(ellipse(c.x, c.y, 34, y, 5, 7.5), p.INK, lift=6, bevel=5)
    c.grime(0.25, 20)
    c.finish(outline=0.5)


# --- Bombs


@icon("weapons.pipe_bomb", turn=-35)
def pipe_bomb(c):
    fuse = np.abs(ellipse(c.x, c.y, 46, -14, 14, 15)) - 1.6
    c.paint(np.maximum(fuse, -c.y - 14), p.LINEN, lift=4, bevel=1.6, grain=0.3)
    c.paint(box(c.x, c.y, 0, 0, 66, 27, 3), p.STEEL, lift=14, bevel=13, grain=0.3, shine=0.6)
    for x in (-36, 34):
        c.paint(box(c.x, c.y, x, 0, 17, 34, 4), p.STEEL_DARK, lift=16, bevel=14, grain=0.2, shine=0.6)
        for y in (-10, 0, 10):
            c.carve(segment(c.x, c.y, x - 6, y, x + 6, y, 0.4), 1.6, 0.3, 1.5)
    for x in (-14, 12):
        c.paint(box(c.x, c.y, x, 0, 11, 29, 1), p.PAINT, lift=15, bevel=13, grain=0.2)
    c.tint(smooth((c.noise(18, 4) - 0.52) * 5), p.RUST, 0.6)
    c.finish(outline=0.5)


@icon("weapons.uv_flare", turn=-50)
def uv_flare(c):
    c.paint(box(c.x, c.y, -8, 0, 74, 24, 5), p.STEEL_DARK, lift=13, bevel=12, grain=0.2, shine=0.4)
    c.paint(box(c.x, c.y, -14, 0, 30, 25, 1), p.PAINT, lift=13, bevel=12, grain=0.15)
    c.paint(box(c.x, c.y, -14, 0, 9, 25.5, 1), p.UV, lift=13, bevel=12)
    c.paint(box(c.x, c.y, 34, 0, 18, 22, 6), p.UV, lift=12, bevel=11, shine=0.8)
    c.tint(smooth(1 - circle(c.x, c.y, 38, 0, 0) / 13), (0.92, 0.88, 1.0), 0.9)
    c.paint(np.abs(circle(c.x, c.y, -52, 0, 7)) - 2, p.STEEL, lift=4, bevel=2, shine=0.8)
    c.finish(outline=0.5)
