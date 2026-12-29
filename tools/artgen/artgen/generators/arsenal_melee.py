"""Melee weapons of the full set. One drawing from above serves the hand and the inventory."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import icon, sprite
from ..shapes import box, circle, ellipse, polygon, segment

SIGN = rgb("4f6652")


def weapon(name, width, height, pivot, zoom=1.0, shift=(0, 0)):
    """The grip is the pivot of the held picture. The one in the inventory stands on a slant."""

    def register(draw):
        icon(f"arsenal.{name}", turn=-45, zoom=zoom, shift=shift)(draw)
        return sprite(f"weapons.{name}", width, height, pivot=pivot)(draw)

    return register


def _shaft(c, start, end, thick, colour=p.WOOD, tip=None):
    metal = colour not in (p.WOOD, p.WOOD_DARK, p.WOOD_PALE)
    c.paint(segment(c.x, c.y, start, 0, end, 0, thick, tip), colour, lift=6, bevel=4, grain=0.3,
            shine=0.6 if metal else 0.1)


def _grip(c, start, end, thick, colour=p.LEATHER):
    c.paint(segment(c.x, c.y, start, 0, end, 0, thick), colour, lift=2, bevel=3, grain=0.3)
    for x in range(int(start) + 3, int(end), 5):
        c.carve(np.maximum(np.abs(c.x - x) - 0.3, np.abs(c.y) - thick), 1.2, 0.25, 1.2)


def _blade(c, points, edge=None, colour=p.STEEL):
    shape = polygon(c.x, c.y, points)
    c.paint(shape, colour, lift=4, bevel=5, grain=0.15, shine=0.8)
    if edge is not None:
        c.paint(np.maximum(segment(c.x, c.y, *edge, 1.8), shape), p.REFLECTOR, lift=-1, shine=1.0)


def _rust(c, amount):
    c.tint(smooth((c.noise(16, 4) - 0.52) * 6), p.RUST, amount)


# --- Tier 1: what lies around


@weapon("screwdriver", 72, 20, (16, 10), zoom=1.6)
def screwdriver(c):
    c.paint(segment(c.x, c.y, -8, 0, 27, 0, 1.8), p.STEEL, lift=5, bevel=2, shine=0.9)
    c.paint(polygon(c.x, c.y, [(25, -2), (33, -3), (33, 3), (25, 2)]), p.STEEL, lift=4, bevel=2, shine=0.9)
    c.paint(segment(c.x, c.y, -28, 0, -10, 0, 5.6, 4.6), p.HAZARD, lift=7, bevel=5, shine=0.6)
    for y in (-2.4, 2.4):
        c.carve(segment(c.x, c.y, -28, y, -12, y, 0.3), 1.6, 0.35, 1.2)
    c.finish(outline=0.6)


@weapon("frying_pan", 104, 52, (16, 26), zoom=1.25, shift=(-3, 3))
def frying_pan(c):
    c.paint(segment(c.x, c.y, -44, 0, 6, 0, 4.2, 3.4), p.STEEL_DARK, lift=5, bevel=3, grain=0.2, shine=0.4)
    c.paint(circle(c.x, c.y, 25, 0, 23), p.STEEL_DARK, lift=9, bevel=4, grain=0.25, shine=0.5)
    c.paint(circle(c.x, c.y, 25, 0, 18.5), p.INK, lift=-5, bevel=3, grain=0.4, shine=0.3)
    c.paint(circle(c.x, c.y, -42, 0, 1.8), p.INK, lift=-3)
    _rust(c, 0.35)
    c.finish(outline=0.6)


@weapon("table_leg", 112, 24, (20, 12), zoom=1.2)
def table_leg(c):
    c.paint(segment(c.x, c.y, -50, 0, 26, 0, 3.6, 6.4), p.WOOD_DARK, lift=7, bevel=6, grain=0.3, shine=0.3)
    for x, radius in ((-6, 6), (4, 7.6), (14, 6.6)):
        c.paint(ellipse(c.x, c.y, x, 0, 4, radius), p.WOOD_DARK, lift=4, bevel=4, grain=0.2, shine=0.4)
    c.paint(box(c.x, c.y, 38, 0, 28, 17, 2), p.WOOD_DARK, lift=7, bevel=3, grain=0.3, shine=0.2)
    c.paint(segment(c.x, c.y, 46, 6, 52, 11, 1.2), p.STEEL, lift=3, bevel=1, shine=0.9)
    c.finish(outline=0.6)


@weapon("hockey_stick", 144, 40, (24, 14), zoom=0.98, shift=(-6, -4))
def hockey_stick(c):
    c.paint(segment(c.x, c.y, -66, -6, 48, -6, 3.6), p.WOOD_PALE, lift=6, bevel=3, grain=0.3)
    c.paint(segment(c.x, c.y, 48, -6, 63, 13, 4, 5), p.WOOD_PALE, lift=6, bevel=4, grain=0.3)
    c.paint(segment(c.x, c.y, 55, 3, 64, 14, 5), p.INK, lift=2, bevel=3, grain=0.3)
    c.paint(segment(c.x, c.y, -66, -6, -38, -6, 4.2), p.LINEN, lift=2, bevel=3, grain=0.3)
    for x in (0, 6, 24):
        c.tint(np.clip(2.4 - np.abs(c.x - x), 0, 1), p.CLOTH_BLUE, 0.8)
    c.finish(outline=0.6)


# --- Tier 2: proper tools


@weapon("crowbar", 120, 32, (22, 14), zoom=1.15, shift=(-2, -2))
def crowbar(c):
    c.paint(segment(c.x, c.y, -52, -2, 42, -2, 4), p.CAR_TEAL, lift=6, bevel=4, grain=0.3, shine=0.5)
    c.paint(segment(c.x, c.y, 42, -2, 53, 4, 4, 3.6), p.CAR_TEAL, lift=6, bevel=4, grain=0.3, shine=0.5)
    c.paint(segment(c.x, c.y, 53, 4, 48, 13, 3.6, 1.6), p.STEEL, lift=6, bevel=3, shine=0.8)
    c.paint(segment(c.x, c.y, -52, -2, -58, 3, 3.6, 1.8), p.STEEL, lift=6, bevel=3, shine=0.8)
    c.scratches(18, p.STEEL, 0.6, 12, within=c.alpha)
    _rust(c, 0.4)
    c.finish(outline=0.6)


@weapon("hatchet", 88, 44, (18, 20), zoom=1.35, shift=(-3, -3))
def hatchet(c):
    _shaft(c, -40, 34, 3.8, p.WOOD_PALE)
    head = [(20, -9), (35, -9), (37, 4), (42, 19), (18, 19), (23, 4)]
    _blade(c, head, (18, 18, 42, 18), p.STEEL_DARK)
    _grip(c, -40, -20, 4.4)
    c.finish(outline=0.6)


@weapon("nail_bat", 128, 36, (22, 18), zoom=1.1)
def nail_bat(c):
    for x, side, lean in ((22, -1, -2), (30, 1, 3), (38, -1, 2), (46, 1, -1), (53, -1, 3), (14, 1, 0)):
        c.paint(segment(c.x, c.y, x, side * 3, x + lean, side * 15, 1.5, 0.8), p.STEEL, lift=4, bevel=1, shine=0.9)
    _shaft(c, -50, 52, 3.4, p.WOOD, 8.4)
    for x, y in ((18, 1), (27, -3), (35, 3), (43, -1), (50, 3)):
        c.paint(circle(c.x, c.y, x, y, 1.6), p.STEEL_DARK, lift=3, bevel=1, shine=0.8)
    _grip(c, -54, -28, 4.2, p.STEEL_DARK)
    c.tint(smooth((c.x - 20) / 24 + (c.noise(9, 3) - 0.6)), p.BLOOD_DARK, 0.6)
    c.finish(outline=0.6)


@weapon("hunting_knife", 84, 24, (18, 12), zoom=1.45)
def hunting_knife(c):
    points = [(-8, -4), (18, -5), (24, -3), (38, -4), (28, 5), (-8, 5)]
    _blade(c, points, (-8, 4.4, 28, 4.4))
    c.carve(segment(c.x, c.y, -4, -1, 18, -1, 0.4), 1.4, 0.3, 1.4)
    c.paint(box(c.x, c.y, -10, 0, 4, 16, 1.5), p.PAINT_YELLOW, lift=5, bevel=2, shine=0.8)
    c.paint(segment(c.x, c.y, -34, 0, -13, 0, 4.8, 4.0), p.WOOD_DARK, lift=5, bevel=4, grain=0.35, shine=0.3)
    c.finish(outline=0.6)


# --- Tier 3: made for heavy work


@weapon("machete", 120, 28, (20, 14), zoom=1.15)
def machete(c):
    points = [(-26, -5), (38, -7), (52, -9), (57, -1), (48, 9), (30, 6), (-26, 5)]
    _blade(c, points, (-24, 5, 47, 8))
    _grip(c, -52, -28, 5, p.INK)
    for x in (-46, -34):
        c.paint(circle(c.x, c.y, x, 0, 1.5), p.STEEL, lift=2, bevel=1, shine=0.9)
    _rust(c, 0.35)
    c.finish(outline=0.6)


@weapon("sledgehammer", 144, 52, (30, 26), zoom=1.0, shift=(-3, 3))
def sledgehammer(c):
    _shaft(c, -66, 54, 4.4)
    c.paint(box(c.x, c.y, 52, 0, 22, 44, 4), p.STEEL_DARK, lift=13, bevel=6, grain=0.25, shine=0.5)
    for y in (-19, 19):
        c.paint(box(c.x, c.y, 52, y, 19, 5, 2), p.STEEL, lift=2, bevel=2, shine=0.8)
    c.paint(box(c.x, c.y, 52, 0, 7, 9, 2), p.WOOD_PALE, lift=1, grain=0.3)
    _grip(c, -66, -40, 5)
    _rust(c, 0.4)
    c.finish(outline=0.6)


@weapon("pitchfork", 160, 44, (50, 22), zoom=0.88)
def pitchfork(c):
    _shaft(c, -74, 34, 3.6, p.WOOD_PALE)
    c.paint(segment(c.x, c.y, 28, 0, 40, 0, 4.4), p.STEEL_DARK, lift=5, bevel=3, shine=0.6)
    c.paint(segment(c.x, c.y, 41, -17, 41, 17, 2.4), p.STEEL_DARK, lift=5, bevel=2, shine=0.6)
    for y in (-17, -6, 6, 17):
        c.paint(segment(c.x, c.y, 41, y, 77, y * 0.9, 2.2, 0.8), p.STEEL, lift=5, bevel=2, shine=0.9)
    _rust(c, 0.4)
    c.finish(outline=0.6)


@weapon("meat_cleaver", 84, 36, (16, 14), zoom=1.4, shift=(-1, -1))
def meat_cleaver(c):
    points = [(-12, -8), (38, -8), (39, 13), (-8, 13), (-12, 4)]
    _blade(c, points, (-8, 12.4, 39, 12.4))
    c.paint(circle(c.x, c.y, 32, -3, 2.4), p.INK, lift=-3)
    c.paint(segment(c.x, c.y, -36, -3, -14, -3, 4.8, 4.2), p.WOOD_DARK, lift=5, bevel=4, grain=0.3)
    c.tint(smooth((c.y - 4) / 6 + (c.noise(9, 3) - 0.6) * 2), p.BLOOD_DARK, 0.6)
    c.finish(outline=0.6)


@weapon("boar_spear", 176, 32, (60, 16), zoom=0.82)
def boar_spear(c):
    _shaft(c, -84, 48, 3.6, p.WOOD_DARK)
    c.paint(segment(c.x, c.y, 44, -11, 44, 11, 2.2), p.STEEL_DARK, lift=5, bevel=2, shine=0.7)
    points = [(48, -4), (60, -9), (85, 0), (60, 9), (48, 4)]
    _blade(c, points)
    c.carve(segment(c.x, c.y, 52, 0, 80, 0, 0.3), 2, 0.3, 1.4)
    _grip(c, -32, -8, 4.4)
    _grip(c, 32, 46, 4.4, p.LINEN)
    c.finish(outline=0.6)


# --- Tier 4: made with care, or taken from people who had the best


@weapon("halligan_bar", 128, 48, (28, 24), zoom=1.08, shift=(-3, 3))
def halligan_bar(c):
    _shaft(c, -58, 46, 4.4, p.STEEL)
    c.paint(polygon(c.x, c.y, [(38, -5), (50, -5), (47, -22), (41, -22)]), p.STEEL_DARK, lift=7, bevel=4, shine=0.7)
    c.paint(segment(c.x, c.y, 47, 2, 60, 6, 5, 2.6), p.STEEL_DARK, lift=7, bevel=4, shine=0.7)
    c.paint(segment(c.x, c.y, 43, 4, 38, 21, 4, 1), p.STEEL_DARK, lift=7, bevel=3, shine=0.7)
    for y in (-3.4, 3.4):
        c.paint(segment(c.x, c.y, -58, y * 0.4, -44, y, 2.4), p.STEEL_DARK, lift=5, bevel=2, shine=0.6)
    c.paint(segment(c.x, c.y, -26, 0, -2, 0, 5), p.BRICK, lift=2, bevel=3, grain=0.2)
    c.finish(outline=0.6)


@weapon("combat_knife", 88, 24, (20, 12), zoom=1.42)
def combat_knife(c):
    black = rgb("33373a")
    _blade(c, [(-8, -5), (26, -5), (41, 0), (28, 5), (-8, 5)], (-6, 4.4, 28, 4.4), black)
    for x in range(-5, 14, 4):
        c.paint(polygon(c.x, c.y, [(x, -5.6), (x + 3, -5.6), (x + 1.5, -2.5)]), p.INK, lift=-2)
    c.paint(box(c.x, c.y, -10, 0, 4, 17, 2), p.STEEL_DARK, lift=5, bevel=2, shine=0.6)
    _grip(c, -36, -13, 5, p.CLOTH_GREEN)
    c.finish(outline=0.6)


@weapon("saw_axe", 144, 60, (30, 30), zoom=0.98, shift=(-5, 5))
def saw_axe(c):
    _shaft(c, -66, 58, 4.4, p.WOOD_DARK)
    angle = np.arctan2(c.y, c.x - 46)
    teeth = 2.6 * np.abs(((angle * 18 / np.pi) % 1.0) * 2 - 1)
    c.paint(circle(c.x, c.y, 46, 0, 24) + teeth, p.STEEL, lift=4, bevel=3, grain=0.2, shine=0.9)
    c.carve(circle(c.x, c.y, 46, 0, 16), 1.5, 0.3, 1.4)
    c.paint(circle(c.x, c.y, 46, 0, 7), p.STEEL_DARK, lift=5, bevel=3, shine=0.7)
    c.paint(circle(c.x, c.y, 46, 0, 2.6), p.HAZARD, lift=3, bevel=2, shine=0.8)
    _grip(c, 12, 26, 5.4, p.STEEL_DARK)
    _grip(c, -66, -40, 5)
    c.tint(smooth((c.x - 46) / 20 + (c.noise(9, 3) - 0.7) * 2), p.BLOOD_DARK, 0.6)
    c.finish(outline=0.6)


@weapon("rebar_maul", 144, 56, (32, 28), zoom=0.98, shift=(-4, 4))
def rebar_maul(c):
    c.paint(segment(c.x, c.y, -66, 0, 40, 0, 4), p.RUST, lift=6, bevel=4, grain=0.3, shine=0.3)
    for x in range(-34, 26, 6):
        c.carve(segment(c.x, c.y, x, -5, x + 3, 5, 0.4), 1.8, 0.35, 1.4)
    block = c.rough(box(c.x, c.y, 47, 0, 34, 44, 5), 2.2, 9)
    c.paint(block, p.CONCRETE, lift=14, bevel=6, grain=0.35)
    for y in (-14, 0, 14):
        c.paint(segment(c.x, c.y, 60, y, 69, y * 1.15, 2, 1.4), p.RUST, lift=4, bevel=2, shine=0.4)
    for x in (36, 56):
        c.paint(box(c.x, c.y, x, 0, 3.4, 45, 1), p.STEEL_DARK, lift=2, bevel=1, shine=0.6)
    _grip(c, -66, -38, 5)
    c.grime(0.35, 20)
    c.finish(outline=0.6)


@weapon("sabre", 144, 36, (22, 20), zoom=0.98)
def sabre(c):
    points = [(-44, -1), (0, -5), (40, -5), (69, 5), (40, 1), (0, 1), (-44, 5)]
    _blade(c, points, (-40, 4, 40, 0.6), p.REFLECTOR)
    c.paint(segment(c.x, c.y, -66, 2, -46, 2, 4), p.INK, lift=5, bevel=4, grain=0.2)
    guard = np.maximum(np.abs(ellipse(c.x, c.y, -56, 2, 14, 12)) - 1.5, -(c.y - 2))
    c.paint(guard, p.PAINT_YELLOW, lift=5, bevel=1.5, shine=0.9)
    c.paint(box(c.x, c.y, -44, 2, 4, 17, 2), p.PAINT_YELLOW, lift=5, bevel=2, shine=0.9)
    c.finish(outline=0.6)


@weapon("sign_glaive", 176, 48, (64, 24), zoom=0.82, shift=(-3, 3))
def sign_glaive(c):
    _shaft(c, -84, 46, 4, p.STEEL)
    for x in range(-78, 24, 9):
        c.paint(circle(c.x, c.y, x, 0, 1.4), p.INK, lift=-2)
    blade = [(32, -9), (52, -21), (84, -6), (74, 6), (52, 11), (32, 8)]
    c.paint(polygon(c.x, c.y, blade), SIGN, lift=5, bevel=3, grain=0.15, shine=0.4)
    c.paint(segment(c.x, c.y, 40, -8, 66, -8, 2), p.LINEN, lift=1)
    c.paint(segment(c.x, c.y, 44, 2, 60, 2, 2), p.LINEN, lift=1)
    for a, b in zip(blade[1:4], blade[2:5], strict=True):
        c.paint(segment(c.x, c.y, *a, *b, 1.7), p.REFLECTOR, lift=1, shine=1.0)
    for x in (37, 47):
        c.paint(circle(c.x, c.y, x, -2, 2.2), p.STEEL_DARK, lift=4, bevel=2, shine=0.8)
    _grip(c, -36, -10, 4.8)
    _rust(c, 0.3)
    c.finish(outline=0.6)
