"""What only Coldwater Valley has: crops, ferns, farm and mine gear, and what the Choir builds."""

import math

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite, tile
from ..shapes import box, circle, ellipse, polygon, segment, turned
from .ground import _base
from .ground_region import roof_shingle, wall_wood

CORN = rgb("7d7444")
FERN = rgb("3d472f")
STRAW = rgb("9a8450")
CANVAS = rgb("6f6a4c")
BARN_RED = rgb("6b3a2e")

tile("coldwater.wall")(wall_wood)
tile("coldwater.roof")(roof_shingle)


def _rust(c, amount: float = 0.7, more: float = 0.58, cell: float = 36):
    c.tint(smooth((c.noise(cell, 5) - more) * 6), p.RUST, amount)


@tile("coldwater.corn")
def corn(c):
    """Rows of dry corn from edge to edge, taller than a man."""
    _base(c, p.DIRT, 0.5)
    c.shade(np.full(c.alpha.shape, 0.55))
    row = np.abs((c.y + c.height / 2) % 64 - 32) / 32
    stalks = smooth((1.0 - row) * 2.2) * (0.35 + c.noise(16, 3) * 0.9)
    leaf = smooth((c.noise(13, 3) + stalks * 0.7 - 0.78) * 5)
    c.tint(leaf, CORN, 0.95)
    c.shade(0.7 + leaf * (0.25 + c.noise(7, 2) * 0.5))
    c.tint(smooth((c.noise(60, 4) - 0.6) * 7) * leaf, p.GRASS, 0.5)
    c.relief += leaf * 14 + c.noise(9, 3) * 8
    c.finish()


@tile("coldwater.stubble")
def stubble(c):
    """A field after the harvest: soil and cut stalks in rows."""
    _base(c, p.DIRT, 0.5)
    row = np.abs((c.y + c.height / 2) % 64 - 32) / 32
    cut = smooth((c.noise(8, 2) + (1.0 - row) * 0.35 - 0.72) * 9)
    c.tint(cut, STRAW, 0.7)
    c.shade(0.82 + (1.0 - row) * 0.18)
    c.relief += cut * 3 + (1.0 - row) * 5 + c.noise(40, 4) * 4
    c.grime(0.35, 70)
    c.finish()


@tile("coldwater.fern")
def fern(c):
    """Bracken under the trees, high enough to hide in."""
    _base(c, FERN, 0.45)
    clumps = c.noise(54, 4)
    frond = smooth((c.noise(11, 3, 2.5) - 0.3) * 2.2)
    c.shade((0.42 + frond * 0.7) * (0.6 + clumps * 0.7))
    c.tint(smooth((c.noise(48, 4) - 0.62) * 8), p.RUST, 0.3)
    c.tint(smooth((c.noise(30, 4) - 0.66) * 8), p.INK, 0.5)
    c.relief += frond * 9 + clumps * 18
    c.finish()


@sprite("coldwater.silo", 832, 832)
def silo(c):
    """A steel grain silo from above: a cone of sheets with a hatch."""
    c.paint(circle(c.x, c.y, 0, 0, 392), p.STEEL_DARK, lift=30, bevel=10, grain=0.2, shine=0.3)
    c.paint(circle(c.x, c.y, 0, 0, 376), p.STEEL, lift=26, bevel=150, grain=0.15, shine=0.45)
    for index in range(16):
        angle = math.radians(index * 22.5)
        x, y = round(math.cos(angle), 6), round(math.sin(angle), 6)
        c.carve(segment(c.x, c.y, x * 70, y * 70, x * 372, y * 372, 1.5), 2, 0.4, 2)
    c.paint(circle(c.x, c.y, 0, 0, 62), p.STEEL_DARK, lift=14, bevel=8, shine=0.4)
    c.paint(box(c.x, c.y, 0, 230, 54, 300, 3), p.STEEL_DARK, lift=8, bevel=4, grain=0.2)
    for y in range(100, 371, 30):
        c.carve(box(c.x, c.y, 0, y, 44, 6, 1), 2, 0.6, 2)
    _rust(c, 0.75, 0.56, 90)
    c.grime(0.45, 120)
    c.finish(shadow=0.85, reach=14)


@sprite("coldwater.hay_bale", 224, 192)
def hay_bale(c):
    """A round bale on its side."""
    shape = c.rough(box(c.x, c.y, 0, 0, 190, 158, 18), 4, 12)
    c.paint(shape, STRAW, lift=22, bevel=52, grain=0.5)
    c.shade(0.72 + c.noise(5, 3, 14.0) * 0.5)
    for x in (-58, 0, 58):
        c.carve(np.maximum(np.abs(c.x - x), np.abs(c.y) - 78), 2, 0.5, 2)
    c.tint(smooth((c.noise(40, 4) - 0.6) * 7), p.WOOD_DARK, 0.5)
    c.finish(shadow=0.8, reach=8)


@sprite("coldwater.tractor", 512, 320)
def tractor(c):
    """An old row tractor, nose to the right."""
    for y in (-116, 116):
        c.paint(box(c.x, c.y, -110, y, 214, 66, 24), p.RUBBER, lift=24, bevel=16)
        for x in range(-200, -19, 22):
            c.carve(box(c.x, c.y, x, y, 5, 60, 1), 2, 0.6, 3)
    for y in (-72, 72):
        c.paint(box(c.x, c.y, 160, y, 104, 34, 12), p.RUBBER, lift=14, bevel=10)
    c.paint(box(c.x, c.y, 160, 0, 22, 130, 4), p.STEEL_DARK, lift=8, bevel=4)
    c.paint(box(c.x, c.y, 90, 0, 270, 84, 16), BARN_RED, lift=28, bevel=14, grain=0.25, shine=0.35)
    c.paint(box(c.x, c.y, -110, 0, 170, 150, 14), BARN_RED, lift=18, bevel=10, grain=0.3, shine=0.3)
    c.paint(box(c.x, c.y, -126, 0, 74, 80, 16), p.INK, lift=12, bevel=10, shine=0.2)
    c.paint(circle(c.x, c.y, -50, 0, 34) * 1.0, p.INK, lift=8, bevel=4)
    c.paint(circle(c.x, c.y, -50, 0, 25), p.STEEL_DARK, lift=-6, bevel=3)
    c.paint(circle(c.x, c.y, 120, 18, 11), p.STEEL_DARK, lift=18, bevel=4)
    c.paint(box(c.x, c.y, 226, 0, 12, 70, 3), p.STEEL, lift=2, bevel=3, shine=0.5)
    _rust(c, 0.85, 0.5, 34)
    c.grime(0.5, 70, p.DIRT)
    c.finish(shadow=0.8, reach=9)


@sprite("coldwater.airplane", 1152, 1408)
def airplane(c):
    """A two-seat bush plane, nose up. One wing tip is torn."""
    for x in (-86, 86):
        c.paint(box(c.x, c.y, x, -230, 34, 76, 14), p.RUBBER, lift=8, bevel=8)
    body = polygon(c.x, c.y, [(-62, -520), (62, -520), (78, -300), (60, 60), (20, 560), (-20, 560), (-60, 60), (-78, -300)])
    c.paint(body, p.LINEN, lift=24, bevel=34, grain=0.12, shine=0.4)
    c.paint(polygon(c.x, c.y, [(-210, 470), (210, 470), (196, 570), (-196, 570)]), p.LINEN, lift=8, bevel=7, grain=0.12, shine=0.35)
    c.paint(box(c.x, c.y, 0, 540, 13, 190, 5), p.CAR_TEAL, lift=24, bevel=5, grain=0.2)
    c.paint(box(c.x, c.y, 0, -372, 104, 66, 18), p.GLASS, lift=6, bevel=7, shine=1.0)
    wing = polygon(c.x, c.y, [(-548, -318), (490, -330), (532, -286), (500, -248), (536, -206), (470, -170), (-548, -172)])
    c.paint(wing, p.LINEN, lift=26, bevel=16, grain=0.12, shine=0.4)
    for x in range(-500, 481, 70):
        c.carve(np.maximum(np.abs(c.x - x), np.abs(c.y + 246) - 66), 2, 0.25, 1.5)
    for x in (-400, 330):
        c.paint(box(c.x, c.y, x, -246, 70, 142, 2), p.CAR_TEAL, lift=1, grain=0.2)
    c.paint(box(c.x, c.y, 0, -536, 260, 13, 6), p.WOOD_DARK, lift=8, bevel=4, grain=0.3)
    c.paint(circle(c.x, c.y, 0, -536, 21), p.STEEL, lift=12, bevel=9, shine=0.7)
    c.scratches(40, p.STEEL, 0.4, 70, within=c.alpha)
    _rust(c, 0.4, 0.66, 60)
    c.grime(0.45, 130)
    c.finish(shadow=0.8, reach=16)


@sprite("coldwater.headframe", 768, 768)
def headframe(c):
    """The tower over a mine shaft: four legs, cross beams and two wheels at the top."""
    for a, b in (((-330, -330), (330, 330)), ((-330, 330), (330, -330))):
        c.paint(segment(c.x, c.y, *a, *b, 19), p.WOOD_DARK, lift=24, bevel=7, grain=0.35)
    for at in (-318, 318):
        c.paint(box(c.x, c.y, 0, at, 690, 36, 2), p.WOOD_DARK, lift=30, bevel=6, grain=0.35)
        c.paint(box(c.x, c.y, at, 0, 36, 690, 2), p.WOOD_DARK, lift=30, bevel=6, grain=0.35)
    c.paint(box(c.x, c.y, 0, 0, 290, 260, 3), p.WOOD, lift=40, bevel=6, grain=0.4)
    for x in range(-116, 117, 58):
        c.carve(np.maximum(np.abs(c.x - x), np.abs(c.y) - 126), 2, 0.5, 2)
    for x in (-62, 62):
        c.paint(box(c.x, c.y, x, 0, 26, 236, 12), p.STEEL_DARK, lift=22, bevel=8, shine=0.5)
        c.paint(box(c.x, c.y, x, 0, 8, 224, 3), p.INK, lift=-5)
    c.paint(box(c.x, c.y, 0, 0, 190, 20, 4), p.STEEL, lift=8, bevel=6, shine=0.5)
    for x in (-62, 62):
        c.paint(segment(c.x, c.y, x, 110, x, 340, 3), p.STEEL_DARK, lift=4, bevel=2)
    _rust(c, 0.6, 0.6, 50)
    c.grime(0.5, 90)
    c.finish(shadow=0.85, reach=18)


@sprite("coldwater.mine_cart", 240, 176)
def mine_cart(c):
    """A steel tub half full of ore."""
    for x in (-62, 62):
        for y in (-66, 66):
            c.paint(circle(c.x, c.y, x, y, 17), p.STEEL_DARK, lift=5, bevel=4)
    c.paint(box(c.x, c.y, 0, 0, 206, 126, 14), p.STEEL_DARK, lift=24, bevel=6, grain=0.25, shine=0.4)
    c.paint(box(c.x, c.y, 0, 0, 182, 102, 9), p.INK, lift=-16, bevel=8)
    heap = c.rough(ellipse(c.x, c.y, -8, 4, 82, 42), 8, 16)
    c.paint(heap, p.TAR, lift=12, bevel=24, grain=0.8)
    _rust(c, 0.9, 0.48, 28)
    c.grime(0.4, 40)
    c.finish(shadow=0.8, reach=7)


@sprite("coldwater.log_pile", 544, 320)
def log_pile(c):
    """Seven trunks, bark on, stacked two high."""
    for y in (-114, -57, 0, 57, 114):
        c.paint(c.rough(box(c.x, c.y, y * 0.1, y, 480, 54, 14), 3, 20), p.WOOD_DARK, lift=14, bevel=24, grain=0.5)
    for y in (-58, 22):
        c.paint(c.rough(box(c.x, c.y, y * 0.3, y, 460, 58, 14), 3, 20), p.WOOD_DARK, lift=24, bevel=26, grain=0.5)
    for side in (-1, 1):
        for y in (-114, -57, 0, 57, 114):
            c.paint(ellipse(c.x, c.y, side * 238 + y * 0.1, y, 9, 23), p.WOOD_PALE, lift=1, grain=0.3)
    c.tint(smooth((c.noise(40, 4) - 0.6) * 8), p.GRASS, 0.5)
    c.grime(0.45, 50)
    c.finish(shadow=0.85, reach=10)


@sprite("coldwater.tent", 368, 304)
def tent(c):
    """A ridge tent. The flap at the right is open."""
    c.paint(box(c.x, c.y, 0, 0, 320, 250, 8), CANVAS, lift=8, bevel=110, grain=0.25)
    c.carve(np.maximum(np.abs(c.y), np.abs(c.x) - 160), 3, 0.35, -5)
    c.paint(polygon(c.x, c.y, [(164, -4), (164, 74), (96, 0)]), p.INK, lift=-6, bevel=4)
    for x in (-160, 160):
        for y in (-125, 125):
            c.paint(segment(c.x, c.y, x, y, x * 1.08, y * 1.13, 2), p.LINEN, lift=2)
    c.shade(0.82 + c.noise(34, 4) * 0.3)
    c.scratches(4, p.INK, 0.8, 40, within=c.alpha)
    c.grime(0.5, 60)
    c.finish(shadow=0.75, reach=8)


@sprite("coldwater.beehive", 112, 112)
def beehive(c):
    c.paint(box(c.x, c.y, 0, 0, 84, 90, 3), p.LINEN, lift=24, bevel=5, grain=0.3)
    c.paint(box(c.x, c.y, 0, -2, 92, 84, 3), p.PLASTER, lift=6, bevel=4, grain=0.35)
    c.paint(circle(c.x, c.y, 10, -6, 15), p.CONCRETE, lift=8, bevel=9, grain=0.4)
    c.grime(0.5, 30)
    c.finish(shadow=0.8, reach=6)


@sprite("coldwater.saw_bench", 640, 224)
def saw_bench(c):
    """The bench of a sawmill with a log on it and the blade up."""
    c.paint(box(c.x, c.y, 0, 0, 600, 176, 4), p.STEEL_DARK, lift=16, bevel=5, grain=0.25, shine=0.3)
    for x in range(-270, 271, 54):
        c.paint(box(c.x, c.y, x, 0, 17, 158, 7), p.STEEL, lift=4, bevel=5, shine=0.5)
    c.paint(c.rough(box(c.x, c.y, -140, -14, 280, 82, 16), 3, 20), p.WOOD_DARK, lift=20, bevel=30, grain=0.5)
    c.paint(ellipse(c.x, c.y, 2, -14, 10, 36), p.WOOD_PALE, lift=1, grain=0.4)
    c.paint(box(c.x, c.y, 60, -14, 176, 9, 4), p.STEEL, lift=22, bevel=3, shine=0.9)
    c.paint(box(c.x, c.y, 60, 42, 70, 46, 6), p.HAZARD, lift=16, bevel=6, grain=0.25)
    c.tint(smooth((c.noise(44, 4) - 0.55) * 7), p.WOOD_PALE, 0.5)
    _rust(c, 0.6, 0.62, 30)
    c.grime(0.4, 50)
    c.finish(shadow=0.8, reach=8)


@sprite("coldwater.campfire", 192, 192)
def campfire(c):
    c.paint(c.rough(circle(c.x, c.y, 0, 0, 58), 7, 14), p.INK, lift=1, bevel=20, grain=0.8)
    for index in range(10):
        angle = math.radians(index * 36 + 8)
        x, y = round(math.cos(angle) * 68, 3), round(math.sin(angle) * 68, 3)
        c.paint(c.rough(circle(c.x, c.y, x, y, 17), 4, 9), p.CONCRETE, lift=10, bevel=10, grain=0.4)
    for angle in (20, 80, 140):
        u, v = turned(c.x, c.y, angle)
        c.paint(box(u, v, 6, 0, 88, 13, 5), p.WOOD_DARK, lift=9, bevel=5, grain=0.5)
    c.finish(shadow=0.6, reach=5)


@sprite("coldwater.effigy", 256, 256)
def effigy(c):
    """What the Choir leaves at its borders: a ring of branches, bone and cloth on a pole."""
    for index in range(9):
        u, v = turned(c.x, c.y, index * 40 + 7)
        c.paint(segment(u, v, -36, 82, 40, 74, 6, 3), p.WOOD_DARK, lift=13, bevel=5, grain=0.5)
    for index in range(5):
        u, v = turned(c.x, c.y, index * 72)
        c.paint(segment(u, v, 0, 12, 0, 80, 4, 2), p.BONE_SHADE, lift=9, bevel=3, grain=0.2)
        c.paint(c.rough(polygon(u, v, [(-8, 86), (10, 86), (4, 118), (-3, 108)]), 2, 8), p.CLOTH_BLUE, lift=3, bevel=3)
    c.paint(circle(c.x, c.y, 0, 0, 15), p.WOOD, lift=26, bevel=6, grain=0.4)
    c.paint(ellipse(c.x, c.y, 0, 0, 9, 11), p.BONE_SHADE, lift=8, bevel=7)
    c.grime(0.4, 30)
    c.finish(shadow=0.75, reach=9)


@sprite("coldwater.boat", 512, 192)
def boat(c):
    """A rowing boat pulled ashore."""
    hull = polygon(c.x, c.y, [(-228, -52), (60, -74), (170, -50), (236, 0), (170, 50), (60, 74), (-228, 52)])
    c.paint(hull, p.WOOD, lift=20, bevel=6, grain=0.4)
    c.paint(hull + 13, p.WOOD_DARK, lift=-14, bevel=12, grain=0.45)
    for x in (-130, 10, 120):
        c.paint(box(c.x, c.y, x, 0, 32, 116 - abs(x) * 0.18, 2), p.WOOD, lift=11, bevel=3, grain=0.4)
    c.paint(segment(c.x, c.y, -170, 26, 90, 44, 4), p.WOOD_PALE, lift=8, bevel=3)
    c.grime(0.5, 50)
    c.finish(shadow=0.8, reach=8)


@sprite("coldwater.horn", 144, 128, lamp=p.INK)
@sprite("coldwater.horn_on", 144, 128, lamp=p.HAZARD)
def horn(c, lamp):
    """The shift horn of the mine on its post. The small lamp says whether it has power."""
    c.paint(box(c.x, c.y, -40, 0, 34, 62, 4), p.STEEL_DARK, lift=16, bevel=5, grain=0.25, shine=0.3)
    c.paint(segment(c.x, c.y, -26, 0, 46, 0, 9, 38), p.PAINT_YELLOW, lift=22, bevel=16, grain=0.25, shine=0.4)
    c.paint(ellipse(c.x, c.y, 44, 0, 12, 34), p.INK, lift=-14, bevel=8)
    c.paint(circle(c.x, c.y, -40, -18, 7), lamp, lift=5, bevel=4, shine=0.8)
    _rust(c, 0.7, 0.58, 26)
    c.grime(0.4, 36)
    c.finish(shadow=0.8, reach=7)
