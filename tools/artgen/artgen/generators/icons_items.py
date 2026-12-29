"""Inventory pictures of everything that is not a weapon. Things stand upright or lie flat."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import icon
from ..shapes import box, circle, ellipse, polygon, segment, turned

FIRST_AID = rgb("4c7355")
MEDICAL = rgb("a5302a")
LIQUID = rgb("5e8a86")
BOTTLE = rgb("7a5a2c")
FLAME = rgb("d9822e")
FOOD_CAN = rgb("7c8d86")


def _ring(c, x, y, radius, thick, colour, **options):
    c.paint(np.abs(circle(c.x, c.y, x, y, radius)) - thick, colour, lift=thick * 1.6, bevel=thick, **options)


def _cross(c, x, y, size, colour=FIRST_AID):
    """Never red on white or white on red: those two emblems are protected by law."""
    c.paint(box(c.x, c.y, x, y, size * 0.34, size, 1), colour, lift=1.5, bevel=1)
    c.paint(box(c.x, c.y, x, y, size, size * 0.34, 1), colour, lift=1.5, bevel=1)


def _cylinder(c, x, y, width, height, colour, **options):
    """A can or a bottle's body, seen a little from above."""
    c.paint(box(c.x, c.y, x, y, width, height, 4), colour, lift=width * 0.32, bevel=width * 0.42, **options)


def _rag(c, distance, colour):
    c.paint(distance, colour, lift=9, bevel=9, grain=0.25)
    c.relief += (c.noise(12, 3) - 0.5) * 9 * np.clip(-distance / 6, 0, 1)


# --- Materials


@icon("items.scrap")
def scrap(c):
    plate = c.rough(polygon(c.x, c.y, [(-44, 6), (-20, -34), (22, -26), (10, 24)]), 1.5, 9)
    c.paint(plate, p.STEEL, lift=6, bevel=3, grain=0.35, shine=0.6)
    c.paint(circle(c.x, c.y, -12, -4, 4), p.INK, lift=-4)
    x, y = turned(c.x - 16, c.y - 16, 32)
    beam = np.minimum(box(x, y, 0, -10, 62, 9, 1), np.minimum(box(x, y, 0, 10, 62, 9, 1), box(x, y, 0, 0, 62, 5)))
    c.paint(beam, p.RUST, lift=9, bevel=4, grain=0.35, shine=0.2)
    hexagon = [(-34, 22), (-24, 16), (-14, 22), (-14, 34), (-24, 40), (-34, 34)]
    nut = np.maximum(polygon(c.x, c.y, hexagon), 5 - circle(c.x, c.y, -24, 28, 0))
    c.paint(nut, p.STEEL_DARK, lift=8, bevel=4, shine=0.8)
    c.tint(smooth((c.noise(16, 4) - 0.52) * 6), p.RUST, 0.65)
    c.finish(outline=0.5)


@icon("items.wood", turn=-28)
def wood(c):
    for x, y, length in ((4, -24, 88), (-6, 0, 98), (2, 24, 84)):
        plank = c.rough(box(c.x, c.y, x, y, length, 20, 1), 0.9, 7)
        c.paint(plank, p.WOOD if y else p.WOOD_PALE, lift=9, bevel=3, grain=0.35)
        for at in (-5, 1, 6):
            grain = segment(c.x, c.y, x - length / 2 + 4, y + at, x + length / 2 - 8, y + at * 0.7, 0.3)
            c.carve(np.maximum(grain, plank + 2), 1.2, 0.28, 1.3)
        c.paint(circle(c.x, c.y, x + length / 2 - 8, y - 3, 2), p.STEEL_DARK, lift=3, bevel=2, shine=0.8)
    c.finish(outline=0.5)


@icon("items.cloth")
def cloth(c):
    for index, colour in enumerate((p.CLOTH_BLUE, p.LINEN, p.BRICK)):
        fold = c.rough(box(c.x, c.y, index * 3 - 3, 22 - index * 19, 84 - index * 6, 23, 9), 1.5, 14)
        _rag(c, fold, colour)
        c.carve(np.maximum(np.abs(c.y - (22 - index * 19)) - 0.3, fold + 5), 2, 0.3, 1.8)
    c.finish(outline=0.5)


@icon("items.chemicals")
def chemicals(c):
    _cylinder(c, -20, 10, 36, 62, p.LINEN, grain=0.12, shine=0.3)
    c.paint(box(c.x, c.y, -20, -28, 18, 14, 2), p.HAZARD, lift=9, bevel=7)
    c.paint(polygon(c.x, c.y, [(-20, -4), (-5, 11), (-20, 26), (-35, 11)]), p.HAZARD, lift=1.5, bevel=1)
    c.paint(segment(c.x, c.y, -20, 4, -20, 13, 2), p.INK)
    c.paint(circle(c.x, c.y, -20, 19, 2), p.INK)
    _cylinder(c, 24, 18, 30, 44, p.GLASS, shine=0.9)
    c.paint(box(c.x, c.y, 24, 26, 24, 24, 3), LIQUID, lift=1, shine=0.6)
    c.paint(box(c.x, c.y, 24, -9, 14, 12, 2), p.STEEL_DARK, lift=7, bevel=5, shine=0.6)
    c.grime(0.3, 22)
    c.finish(outline=0.5)


@icon("items.electronics", turn=-12)
def electronics(c):
    board = rgb("47604a")
    c.paint(box(c.x, c.y, 0, 0, 88, 66, 3), board, lift=5, bevel=2, grain=0.15)
    for y in (-26, -18, 20, 27):
        c.paint(segment(c.x, c.y, -38, y, 36, y, 0.9), p.PAINT_YELLOW, lift=1, shine=0.8)
    for x in (-30, -4, 22):
        c.paint(segment(c.x, c.y, x, -28, x, 28, 0.9), p.PAINT_YELLOW, lift=1, shine=0.8)
    for x, y, w, h in ((-16, -4, 30, 24), (20, -14, 20, 16)):
        for at in range(-12, 13, 4):
            c.paint(box(c.x, c.y, x + at * w / 34, y, 1.8, h + 7), p.STEEL, lift=3, bevel=1, shine=0.8)
        c.paint(box(c.x, c.y, x, y, w, h, 1), p.INK, lift=7, bevel=2, shine=0.4)
    for x, y in ((18, 14), (32, 14)):
        c.paint(circle(c.x, c.y, x, y, 6), p.STEEL, lift=11, bevel=4, shine=0.8)
        c.carve(segment(c.x, c.y, x - 3, y, x + 3, y, 0.3), 2, 0.4, 1.2)
    c.scratches(8, p.PAINT, 0.4, 14, within=c.alpha)
    c.finish(outline=0.5)


@icon("items.tape")
def tape(c):
    c.paint(polygon(c.x, c.y, [(0, 22), (48, 26), (50, 38), (0, 40)]), p.STEEL, lift=4, bevel=2, grain=0.1, shine=0.4)
    roll = np.maximum(ellipse(c.x, c.y, -6, 0, 42, 40), -ellipse(c.x, c.y, -6, 0, 20, 19))
    c.paint(roll, p.STEEL, lift=16, bevel=7, grain=0.1, shine=0.6)
    for radius in (25, 29, 33, 37):
        c.carve(ellipse(c.x, c.y, -6, 0, radius, radius * 0.95), 1, 0.16, 1.3)
    c.paint(np.abs(ellipse(c.x, c.y, -6, 0, 20, 19)) - 2.4, p.WOOD_PALE, lift=5, bevel=2)
    c.finish(outline=0.5)


@icon("items.blades", turn=-24)
def blades(c):
    for y, end in ((-24, 44), (2, 50), (28, 38)):
        blade = polygon(c.x, c.y, [(-46, y - 9), (end - 14, y - 9), (end, y + 8), (-46, y + 8)])
        c.paint(blade, p.STEEL, lift=6, bevel=3, grain=0.2, shine=0.9)
        c.paint(np.maximum(np.abs(c.y - y - 5) - 2.6, blade + 1), p.REFLECTOR, lift=-2, shine=1.0)
        c.paint(circle(c.x, c.y, -36, y, 2.8), p.INK, lift=-4)
    c.tint(smooth((c.noise(16, 4) - 0.6) * 7), p.RUST, 0.7)
    c.finish(outline=0.5)


@icon("items.fuel")
def fuel(c):
    red = rgb("8f3b2a")
    can = polygon(c.x, c.y, [(-34, -22), (14, -22), (32, -8), (32, 42), (-34, 42)]) - 4
    c.paint(can, red, lift=15, bevel=9, grain=0.2, shine=0.3)
    handle = np.maximum(np.abs(box(c.x, c.y, -10, -28, 42, 22, 8)) - 3.4, c.y + 23)
    c.paint(handle, red, lift=9, bevel=3.4, grain=0.2)
    c.paint(segment(c.x, c.y, 24, -18, 38, -36, 5.4, 4.4), p.INK, lift=8, bevel=5, shine=0.4)
    for start, end in (((-26, -12), (24, 34)), ((24, -12), (-26, 34))):
        c.carve(segment(c.x, c.y, *start, *end, 1.2), 3, 0.3, 2.6)
    c.scratches(18, p.STEEL, 0.5, 12, within=np.clip(-can / 2, 0, 1))
    c.grime(0.4, 24)
    c.finish(outline=0.5)


@icon("items.bloom")
def bloom(c):
    """What grows in the dens: a pale flower with a wet red heart."""
    for ax, ay, bx, by in ((0, 10, -10, 52), (0, 10, 16, 50)):
        c.paint(c.rough(segment(c.x, c.y, ax, ay, bx, by, 3.4, 2), 1.2, 8), p.BRUISE, lift=5, bevel=3)
    for tier, (count, reach, wide) in enumerate(((7, 41, 11), (6, 27, 9))):
        for index in range(count):
            x, y = turned(c.x, c.y + 6, 360 / count * index + 17 * tier)
            petal = c.rough(ellipse(x, y, reach * 0.58, 0, reach * 0.52, wide), 1.0, 9)
            c.paint(petal, p.BONE if tier else p.BONE_SHADE, lift=6, bevel=8, grain=0.12, shine=0.25)
            c.carve(np.maximum(segment(x, y, 6, 0, reach, 0, 0.3), petal + 2), 1.4, 0.25, 1.4)
    c.paint(circle(c.x, c.y, 0, -6, 10), p.BLOOD, lift=9, bevel=9, shine=0.9)
    for x, y in ((-4, -9), (4, -4), (1, -12), (-2, -1)):
        c.paint(circle(c.x, c.y, x, y, 2), p.BLOOD_DARK, lift=2, bevel=2, shine=0.9)
    c.finish(outline=0.5)


# --- Medicine


@icon("items.bandage")
def bandage(c):
    c.paint(box(c.x, c.y, 22, 26, 62, 24, 2), p.LINEN, lift=5, bevel=3, grain=0.12)
    _cross(c, 38, 26, 15)
    c.paint(circle(c.x, c.y, -8, -2, 39), p.LINEN, lift=16, bevel=12, grain=0.12)
    for radius in (9, 15, 21, 27, 33):
        c.carve(circle(c.x, c.y, -8, -2, radius), 1.8, 0.24, 1.8)
    c.paint(circle(c.x, c.y, -8, -2, 4), p.INK, lift=-4)
    c.finish(outline=0.5)


@icon("items.first_aid_kit")
def first_aid_kit(c):
    c.paint(np.abs(box(c.x, c.y, 0, -34, 34, 20, 6)) - 3, p.INK, lift=6, bevel=3)
    c.paint(box(c.x, c.y, 0, 6, 96, 66, 8), FIRST_AID, lift=15, bevel=8, grain=0.18, shine=0.3)
    c.carve(np.maximum(np.abs(c.y + 8) - 0.4, box(c.x, c.y, 0, 6, 94, 64, 7)), 2.4, 0.45, 1.8)
    c.paint(circle(c.x, c.y, 0, 10, 20), p.LINEN, lift=2, bevel=2)
    _cross(c, 0, 10, 26)
    for x in (-34, 34):
        c.paint(box(c.x, c.y, x, -8, 12, 12, 2), p.STEEL, lift=5, bevel=2, shine=0.8)
    c.scratches(12, p.LINEN, 0.35, 12, within=c.alpha)
    c.finish(outline=0.5)


@icon("items.painkillers")
def painkillers(c):
    _cylinder(c, -8, 12, 46, 62, p.HAZARD, grain=0.08, shine=0.8)
    c.paint(box(c.x, c.y, -8, 14, 46, 32, 1), p.LINEN, lift=1, bevel=1, grain=0.1)
    _cross(c, -8, 14, 18)
    c.paint(box(c.x, c.y, -8, -26, 52, 18, 4), p.LINEN, lift=17, bevel=12, grain=0.1, shine=0.3)
    for x in range(-28, 14, 6):
        c.carve(segment(c.x, c.y, x, -33, x, -20, 0.4), 1.6, 0.25, 1.6)
    for x, y in ((34, 36), (44, 24)):
        c.paint(ellipse(c.x, c.y, x, y, 8, 6), p.LINEN, lift=5, bevel=5, shine=0.4)
        c.carve(segment(c.x, c.y, x - 5, y, x + 5, y, 0.3), 1, 0.3, 1.2)
    c.finish(outline=0.5)


@icon("items.splint", turn=-42)
def splint(c):
    for y in (-12, 12):
        c.paint(box(c.x, c.y, 0, y, 104, 14, 4), p.WOOD_PALE, lift=8, bevel=4, grain=0.35)
    for x in (-30, 0, 30):
        _rag(c, c.rough(box(c.x, c.y, x, 0, 17, 46, 5), 1.0, 9), p.LINEN)
        for at in (-4, 3):
            c.carve(segment(c.x, c.y, x + at, -20, x + at - 2, 20, 0.3), 1.6, 0.25, 1.6)
    c.finish(outline=0.5)


@icon("items.suppressant", turn=-45)
def suppressant(c):
    c.paint(segment(c.x, c.y, 34, 0, 60, 0, 1.3, 0.8), p.REFLECTOR, lift=3, bevel=1, shine=1.0)
    c.paint(box(c.x, c.y, 30, 0, 12, 12, 2), p.LINEN, lift=8, bevel=5)
    c.paint(box(c.x, c.y, -2, 0, 56, 24, 3), p.GLASS, lift=12, bevel=11, shine=0.9)
    c.paint(box(c.x, c.y, 4, 0, 40, 17, 2), LIQUID, lift=2, bevel=6, shine=0.9)
    for x in range(-12, 24, 7):
        c.paint(segment(c.x, c.y, x, 4, x, 9, 0.7), p.LINEN)
    c.paint(box(c.x, c.y, -31, 0, 6, 34, 2), p.LINEN, lift=7, bevel=3)
    c.paint(box(c.x, c.y, -43, 0, 22, 7, 1), p.STEEL, lift=6, bevel=3, shine=0.8)
    c.paint(box(c.x, c.y, -55, 0, 6, 26, 3), p.LINEN, lift=7, bevel=3)
    c.finish(outline=0.5)


@icon("viral.filter")
def respirator_filter(c):
    c.paint(circle(c.x, c.y, 0, 0, 46), p.CLOTH_GREEN, lift=20, bevel=9, grain=0.15, shine=0.3)
    c.paint(circle(c.x, c.y, 0, 0, 35), p.STEEL_DARK, lift=-5, bevel=3, shine=0.4)
    for index in range(12):
        x, y = turned(c.x, c.y, index * 30)
        c.paint(box(x, y, 22, 0, 18, 4.4, 2), p.INK, lift=-4)
    _ring(c, 0, 0, 11, 2.4, p.STEEL, shine=0.7)
    c.paint(circle(c.x, c.y, 0, 0, 6), p.HAZARD, lift=4, bevel=4)
    c.scratches(10, p.PAINT, 0.35, 14, within=c.alpha)
    c.grime(0.3, 24)
    c.finish(outline=0.5)


# --- Food and drink


def _can(c, y, height, colour, wide=62):
    _cylinder(c, 0, y, wide, height, colour, grain=0.12, shine=0.7)
    for at in (y - height / 2 + 3, y + height / 2 - 3):
        c.paint(box(c.x, c.y, 0, at, wide + 3, 5, 2), p.STEEL, lift=wide * 0.34, bevel=wide * 0.4, shine=0.9)


@icon("items.canned_food", label=p.BRICK, bad=False)
@icon("viral.tainted_rations", label=rgb("6d6a4a"), bad=True)
def canned_food(c, label, bad):
    _can(c, 8, 72, FOOD_CAN)
    c.paint(box(c.x, c.y, 0, 10, 62, 44), label, lift=1, grain=0.15)
    c.paint(ellipse(c.x, c.y, 0, 10, 19, 15), p.LINEN, lift=0.5, grain=0.1)
    if bad:
        for x, y, radius in ((-22, -24, 13), (2, -31, 16), (22, -23, 11), (-28, 8, 8), (26, 30, 9), (10, 22, 7)):
            growth = c.rough(circle(c.x, c.y, x, y, radius), 2.4, 8)
            c.paint(growth, p.BONE, lift=10, bevel=9, grain=0.2, shine=0.4)
        c.tint(smooth((c.noise(10, 3) - 0.56) * 7), p.BRUISE, 0.6)
    else:
        c.paint(ellipse(c.x, c.y, -4, 11, 9, 6), p.HAZARD, lift=1)
        c.paint(ellipse(c.x, c.y, 5, 9, 8, 6), p.PAINT_YELLOW, lift=1)
        c.paint(np.abs(ellipse(c.x, c.y, 6, -34, 9, 5)) - 1.8, p.STEEL, lift=5, bevel=1.8, shine=0.9)
    c.grime(0.3, 24)
    c.finish(outline=0.5)


@icon("items.water_bottle")
def water_bottle(c):
    blue = rgb("7f9ba3")
    body = np.minimum(box(c.x, c.y, 0, 14, 44, 76, 9), segment(c.x, c.y, 0, -22, 0, -38, 19, 9))
    c.paint(body, blue, lift=15, bevel=17, shine=1.0)
    c.tint(smooth((-c.y - 12) / 12), p.LINEN, 0.35)
    c.paint(np.maximum(np.abs(c.y - 14) - 13, body + 0.5), rgb("4d6b7d"), lift=1, grain=0.1)
    for y in (-8, 36, 42):
        c.carve(np.maximum(np.abs(c.y - y) - 0.4, body + 1), 2, 0.2, 2)
    c.paint(box(c.x, c.y, 0, -46, 20, 12, 3), p.LINEN, lift=9, bevel=7, shine=0.3)
    c.finish(outline=0.45)


@icon("items.energy_drink")
def energy_drink(c):
    _can(c, 4, 90, p.INK, 46)
    bolt = [(8, -30), (-13, 8), (-1, 8), (-8, 38), (14, -4), (2, -4)]
    c.paint(polygon(c.x, c.y, bolt), p.PAINT_YELLOW, lift=1, shine=0.6)
    c.scratches(8, p.STEEL, 0.4, 12, within=c.alpha)
    c.finish(outline=0.5)


@icon("crafting.hot_meal")
def hot_meal(c):
    c.paint(ellipse(c.x, c.y, 0, 8, 52, 38), p.STEEL_DARK, lift=14, bevel=9, grain=0.2, shine=0.6)
    c.paint(ellipse(c.x, c.y, 0, 5, 43, 29), rgb("7a4a28"), lift=-4, bevel=4, grain=0.25, shine=0.7)
    for x, y, rx, ry, colour in ((-20, 0, 9, 7, p.HAZARD), (6, -8, 10, 7, p.WOOD_PALE), (22, 8, 8, 7, p.HAZARD),
                                 (-6, 16, 10, 6, p.BRICK), (-26, 14, 6, 5, p.GRASS_DRY), (10, 10, 7, 5, p.GRASS_DRY)):
        c.paint(c.rough(ellipse(c.x, c.y, x, y, rx, ry), 1.2, 6), colour, lift=5, bevel=5, shine=0.6)
    c.paint(segment(c.x, c.y, 22, -4, 50, -46, 3, 4), p.STEEL, lift=7, bevel=3, shine=0.9)
    c.finish(outline=0.5)


@icon("crafting.pine_tea")
def pine_tea(c):
    _ring(c, 40, 10, 17, 5, p.STEEL, grain=0.2, shine=0.6)
    _cylinder(c, 0, 14, 72, 66, p.STEEL, grain=0.2, shine=0.6)
    c.paint(ellipse(c.x, c.y, 0, -18, 36, 13), p.STEEL_DARK, lift=4, bevel=3, shine=0.7)
    c.paint(ellipse(c.x, c.y, 0, -17, 31, 9.5), rgb("6b5a2c"), lift=-3, shine=0.9)
    for index in range(7):
        tip = -26 + index * 7
        c.paint(segment(c.x, c.y, -2, -14, tip, -50 + abs(index - 3) * 6, 1.6, 0.6), rgb("55683f"), lift=4, bevel=1)
    c.scratches(14, p.INK, 0.4, 14, within=c.alpha)
    c.finish(outline=0.5)


# --- Throwables


def _bottle_shape(c, y=0):
    neck = segment(c.x, c.y, 0, -14 + y, 0, -40 + y, 14, 7.5)
    return np.minimum(box(c.x, c.y, 0, 18 + y, 46, 64, 8), neck)


@icon("items.bottle", turn=18)
def bottle(c):
    c.paint(_bottle_shape(c), rgb("4e6249"), lift=15, bevel=17, shine=1.0)
    c.paint(box(c.x, c.y, 0, 22, 45, 28), p.PAINT, lift=1, grain=0.2)
    c.paint(box(c.x, c.y, 0, -46, 18, 7, 2), rgb("4e6249"), lift=9, bevel=5, shine=1.0)
    c.grime(0.35, 20)
    c.finish(outline=0.5)


@icon("items.petrol_bomb")
def petrol_bomb(c):
    c.paint(_bottle_shape(c, 8), BOTTLE, lift=15, bevel=17, shine=1.0)
    c.tint(smooth((c.y - 8) / 6) * np.clip(-box(c.x, c.y, 0, 26, 40, 58, 8) / 2, 0, 1), FLAME, 0.4)
    rag = c.rough(polygon(c.x, c.y, [(-9, -30), (9, -30), (15, -50), (2, -44), (-12, -52)]), 1.2, 7)
    _rag(c, rag, p.LINEN)
    flame = c.rough(polygon(c.x, c.y, [(-12, -44), (-4, -62), (2, -54), (9, -63), (15, -44), (2, -38)]), 1.4, 8)
    c.paint(flame, FLAME, lift=3, bevel=5)
    c.paint(ellipse(c.x, c.y, 2, -45, 6, 6), rgb("f0c36a"), lift=2, bevel=4)
    c.finish(outline=0.45)


@icon("items.firecrackers", turn=-20)
def firecrackers(c):
    c.paint(c.rough(segment(c.x, c.y, -50, -26, 48, -20, 1.8), 1.5, 14), p.LINEN, lift=5, bevel=2)
    for index in range(6):
        x = -40 + index * 16
        c.paint(segment(c.x, c.y, x, -24, x + 1, -10, 1), p.LINEN, lift=4, bevel=1)
        c.paint(box(c.x, c.y, x, 12 + index % 2 * 4, 13, 42, 2), MEDICAL, lift=8, bevel=6, grain=0.15, shine=0.3)
        for y in (-5, 29):
            c.paint(box(c.x, c.y, x, y + index % 2 * 4, 13.5, 4), p.PAINT_YELLOW, lift=8, bevel=6, shine=0.6)
    c.finish(outline=0.5)


# --- Tools and gear


@icon("items.lockpick", turn=-45)
def lockpick(c):
    for y, hook in ((-14, 9), (2, -7), (18, 12)):
        c.paint(box(c.x, c.y, -34, y, 40, 8, 2), p.STEEL_DARK, lift=5, bevel=3, grain=0.15, shine=0.6)
        c.paint(segment(c.x, c.y, -16, y, 44, y, 2.4, 1.8), p.STEEL, lift=5, bevel=2, shine=0.9)
        c.paint(segment(c.x, c.y, 44, y, 53, y - hook, 1.8, 1.4), p.STEEL, lift=5, bevel=1.4, shine=0.9)
    _ring(c, -54, 2, 11, 2.2, p.STEEL, shine=0.8)
    c.finish(outline=0.5)


@icon("items.battery", turn=14)
def battery(c):
    for x in (-21, 21):
        c.paint(box(c.x, c.y, x, -44, 12, 9, 2), p.STEEL, lift=8, bevel=4, shine=0.9)
        _cylinder(c, x, 2, 36, 84, p.INK, grain=0.1, shine=0.6)
        c.paint(box(c.x, c.y, x, -26, 36, 27, 3), p.HAZARD, lift=1, shine=0.6)
        c.paint(box(c.x, c.y, x, -26, 12, 3), p.INK)
        c.paint(box(c.x, c.y, x, -26, 3, 12), p.INK)
    c.scratches(10, p.STEEL, 0.4, 12, within=c.alpha)
    c.finish(outline=0.5)


@icon("items.respirator")
def respirator(c):
    for side in (-1, 1):
        strap = segment(c.x, c.y, side * 24, -18, side * 48, -44, 4.5, 3.5)
        c.paint(strap, p.INK, lift=5, bevel=3)
    mask = polygon(c.x, c.y, [(-12, -38), (12, -38), (36, -8), (28, 26), (0, 38), (-28, 26), (-36, -8)]) - 4
    c.paint(mask, p.CLOTH_GREEN, lift=19, bevel=20, grain=0.12, shine=0.3)
    c.paint(circle(c.x, c.y, 0, 12, 14), p.STEEL_DARK, lift=8, bevel=5, shine=0.5)
    for y in (6, 12, 18):
        c.carve(segment(c.x, c.y, -8, y, 8, y, 0.6), 2.5, 0.5, 2)
    for side in (-1, 1):
        c.paint(circle(c.x, c.y, side * 36, 20, 19), p.STEEL_DARK, lift=13, bevel=7, shine=0.5)
        c.paint(circle(c.x, c.y, side * 36, 20, 12), p.HAZARD, lift=3, bevel=3, grain=0.15)
        c.carve(circle(c.x, c.y, side * 36, 20, 6), 1.6, 0.35, 1.6)
    c.grime(0.3, 24)
    c.finish(outline=0.5)


@icon("items.padded_jacket")
def padded_jacket(c):
    for side in (-1, 1):
        sleeve = segment(c.x, c.y, side * 26, -26, side * 46, 24, 13, 10)
        c.paint(sleeve, p.CLOTH_BLUE, lift=9, bevel=10, grain=0.2)
        for at in (0.2, 0.45, 0.7):
            x, y = side * (26 + 20 * at), -26 + 50 * at
            c.carve(np.maximum(segment(c.x, c.y, x - 12, y + side * 5, x + 12, y - side * 5, 0.4), sleeve + 1), 3, 0.28, 2)
    body = polygon(c.x, c.y, [(-24, -40), (24, -40), (30, -20), (28, 42), (-28, 42), (-30, -20)]) - 2
    c.paint(body, p.CLOTH_BLUE, lift=14, bevel=10, grain=0.2)
    for y in range(-24, 40, 13):
        c.carve(np.maximum(np.abs(c.y - y) - 0.4, body + 1), 3.5, 0.3, 2.4)
    c.paint(np.maximum(np.abs(c.x) - 1.8, body + 1), p.STEEL, lift=2, bevel=1.5, shine=0.8)
    c.paint(box(c.x, c.y, 0, -40, 34, 13, 6), p.CLOTH_BROWN, lift=9, bevel=6, grain=0.25)
    c.grime(0.35, 24)
    c.finish(outline=0.5)


@icon("items.grapple_line")
def grapple_line(c):
    for radius in (34, 26, 18):
        _ring(c, -8, 14, radius, 4.4, p.WOOD_PALE, grain=0.35)
        for index in range(0, 24):
            x, y = turned(c.x + 8, c.y - 14, index * 15)
            c.carve(segment(x, y, radius - 4, 0, radius + 4, 3, 0.3), 1.4, 0.24, 1.3)
    c.paint(segment(c.x, c.y, 20, -8, 34, -26, 4), p.WOOD_PALE, lift=5, bevel=4, grain=0.3)
    c.paint(segment(c.x, c.y, 32, -24, 40, -36, 4), p.STEEL_DARK, lift=8, bevel=4, shine=0.7)
    for ax, ay, bx, by in ((40, -36, 18, -46), (40, -36, 56, -20), (40, -36, 52, -52)):
        c.paint(segment(c.x, c.y, ax, ay, bx, by, 3.6, 1.6), p.STEEL, lift=7, bevel=3, shine=0.9)
    c.finish(outline=0.5)


@icon("items.shop_key", turn=-45, shift=(5, -7), tag=p.BRICK, metal=p.PAINT_YELLOW)
@icon("items.gate_key", turn=-45, shift=(5, -7), tag=p.STEEL_DARK, metal=p.STEEL, teeth=3, wide=1.35)
def key(c, tag, metal, teeth=2, wide=1.0):
    _ring(c, -44, 0, 13, 2.2, p.STEEL, shine=0.8)
    c.paint(box(c.x, c.y, -48, 26, 22, 34, 3), tag, lift=5, bevel=3, grain=0.15)
    c.paint(box(c.x, c.y, -48, 28, 13, 12, 1), p.PAINT, lift=1)
    head = np.maximum(ellipse(c.x, c.y, -18, 0, 18, 16 * wide), 6 - circle(c.x, c.y, -25, 0, 0))
    c.paint(head, metal, lift=7, bevel=4, grain=0.15, shine=0.8)
    c.paint(segment(c.x, c.y, -4, 0, 50, 0, 4.4 * wide), metal, lift=7, bevel=4, grain=0.15, shine=0.8)
    for index in range(teeth):
        c.paint(box(c.x, c.y, 46 - index * 11, 8 * wide, 6, 14 - index % 2 * 4, 1), metal, lift=6, bevel=2, shine=0.8)
    c.scratches(8, p.INK, 0.4, 10, within=c.alpha)
    c.finish(outline=0.5)


@icon("crafting.blueprint")
def blueprint(c):
    blue = rgb("4a6478")
    c.paint(polygon(c.x, c.y, [(-46, -34), (42, -40), (48, 34), (-42, 40)]), blue, lift=4, bevel=2, grain=0.12)
    for at in range(-30, 40, 12):
        c.tint(np.clip(1 - np.maximum(np.abs(c.x - at), np.abs(c.y) - 36), 0, 1), p.LINEN, 0.16)
        c.tint(np.clip(1 - np.maximum(np.abs(c.y - at), np.abs(c.x) - 42), 0, 1), p.LINEN, 0.16)
    for shape in (circle(c.x, c.y, -12, -4, 19), circle(c.x, c.y, -12, -4, 7), box(c.x, c.y, 22, 6, 22, 34)):
        c.tint(np.clip(1.4 - np.abs(shape), 0, 1), p.LINEN, 0.95)
    c.tint(np.clip(1.4 - segment(c.x, c.y, -12, -4, 22, 6, 0), 0, 1), p.LINEN, 0.95)
    c.carve(np.maximum(np.abs(c.x - 2) - 0.3, np.abs(c.y) - 38), 2, 0.25, 2)
    c.paint(segment(c.x, c.y, -46, -36, -42, 41, 6), np.array(blue) * 1.2, lift=9, bevel=6, grain=0.12)
    c.grime(0.25, 24)
    c.finish(outline=0.5)


# --- Weapon mods


@icon("weapons.shock_coil", turn=-30)
def shock_coil(c):
    c.paint(segment(c.x, c.y, -48, 0, 48, 0, 8), p.STEEL_DARK, lift=9, bevel=7, shine=0.5)
    for x in range(-30, 33, 9):
        c.paint(segment(c.x, c.y, x - 3, -18, x + 3, 18, 4), p.HAZARD, lift=9, bevel=4, shine=0.9)
    c.paint(box(c.x, c.y, 0, 30, 34, 18, 3), p.INK, lift=8, bevel=3)
    bolt = [(8, -46), (-10, -28), (0, -28), (-7, -14), (13, -33), (3, -33)]
    c.paint(polygon(c.x, c.y, bolt), rgb("b9d4dd"), lift=2, shine=1.0)
    c.finish(outline=0.5)


@icon("weapons.burn_wrap", turn=-30)
def burn_wrap(c):
    c.paint(segment(c.x, c.y, -52, 0, 52, 0, 7), p.WOOD, lift=8, bevel=6, grain=0.3)
    for x in range(-22, 34, 10):
        _rag(c, c.rough(segment(c.x, c.y, x - 5, 15, x + 5, -15, 7), 1.0, 8), p.LINEN)
    c.tint(smooth((c.noise(18, 4) - 0.42) * 5) * smooth((c.x + 30) / 20), p.INK, 0.6)
    flame = c.rough(polygon(c.x, c.y, [(-8, -16), (0, -44), (10, -28), (20, -50), (32, -16), (12, -10)]), 1.8, 9)
    c.paint(flame, FLAME, lift=3, bevel=8)
    c.paint(c.rough(ellipse(c.x, c.y, 13, -21, 9, 9), 1.5, 7), rgb("f0c36a"), lift=2, bevel=6)
    c.finish(outline=0.45)


@icon("weapons.serrated_edge", turn=-35)
def serrated_edge(c):
    c.paint(box(c.x, c.y, 0, -8, 100, 20, 2), p.STEEL, lift=6, bevel=3, grain=0.2, shine=0.8)
    for x in range(-45, 46, 10):
        tooth = polygon(c.x, c.y, [(x - 5, 0), (x + 5, 0), (x - 2, 19)])
        c.paint(tooth, p.REFLECTOR, lift=5, bevel=3, shine=1.0)
    for x in (-36, 0, 36):
        c.paint(circle(c.x, c.y, x, -9, 4), p.STEEL_DARK, lift=5, bevel=3, shine=0.7)
    c.tint(smooth((c.noise(14, 4) - 0.62) * 7), p.RUST, 0.6)
    c.finish(outline=0.5)


@icon("weapons.uv_strip", turn=-35)
def uv_strip(c):
    c.paint(box(c.x, c.y, 0, 0, 102, 26, 5), p.STEEL_DARK, lift=8, bevel=4, grain=0.12, shine=0.4)
    for x in range(-38, 39, 19):
        c.paint(circle(c.x, c.y, x, 0, 7.5), p.UV, lift=5, bevel=6, shine=1.0)
        c.tint(smooth(1.1 - circle(c.x, c.y, x, 0, 0) / 6), (0.94, 0.9, 1.0), 0.95)
    c.paint(c.rough(segment(c.x, c.y, -51, 4, -58, 26, 2.4), 1, 7), p.INK, lift=4, bevel=2)
    c.finish(outline=0.5)
