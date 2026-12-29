"""What only The Stacks has: freight containers, tanks, pipes, cranes and the river port."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite, tile
from ..shapes import box, circle, ellipse, polygon, segment, turned
from .ground import _base

HARBOUR = rgb("28343a")
OIL = rgb("55584a")
CRATE_RED = rgb("7a3f30")
CRATE_BLUE = rgb("3f5566")
CRATE_GREEN = rgb("4c5a48")
CRATE_GREY = rgb("6d6f6b")


def _rust(c, amount=0.75, more=0.58, cell=44):
    c.tint(smooth((c.noise(cell, 5) - more) * 6), p.RUST, amount)


def _pipe(c, ax, ay, bx, by, radius, colour):
    c.paint(segment(c.x, c.y, ax, ay, bx, by, radius), colour, lift=radius * 0.9, bevel=radius, grain=0.15, shine=0.4)


def _hatching(c, distance, step=36):
    stripes = np.maximum(np.abs((c.x + c.y + 2000) % step - step / 2) - step / 4, distance)
    c.paint(distance, p.PAINT_YELLOW, grain=0.25)
    c.paint(stripes, p.INK, grain=0.2)


@sprite("stacks.container_red", 800, 336, colour=CRATE_RED)
@sprite("stacks.container_blue", 800, 336, colour=CRATE_BLUE)
@sprite("stacks.container_green", 800, 336, colour=CRATE_GREEN)
@sprite("stacks.container_grey", 800, 336, colour=CRATE_GREY)
def container(c, colour):
    """A freight container of six metres. The doors are on the right."""
    c.paint(box(c.x, c.y, 0, 0, 768, 304, 4), colour, lift=34, bevel=7, grain=0.2, shine=0.25)
    for index in range(29):
        c.carve(np.maximum(np.abs(c.x + 350 - index * 25), np.abs(c.y) - 132), 3.5, 0.28, 5)
    for x in (-372, 372):
        for y in (-140, 140):
            c.paint(box(c.x, c.y, x, y, 22, 22, 2), p.STEEL_DARK, lift=5, bevel=3, shine=0.4)
    c.paint(box(c.x, c.y, 376, 0, 9, 250, 1), p.STEEL_DARK, lift=2, bevel=2, shine=0.4)
    c.scratches(46, p.STEEL, 0.4, 60, within=c.alpha)
    _rust(c, 0.85, 0.57, 70)
    c.grime(0.5, 120, p.DIRT)
    c.finish(shadow=0.85, reach=12)


@sprite("stacks.container_open", 800, 336)
def container_open(c):
    """The same without a roof. Whatever was in it is gone."""
    c.paint(box(c.x, c.y, 0, 0, 768, 304, 4), CRATE_BLUE, lift=34, bevel=6, grain=0.2, shine=0.2)
    c.paint(box(c.x, c.y, 6, 0, 742, 272, 2), p.WOOD_DARK, lift=-26, bevel=4, grain=0.4)
    for y in range(-110, 111, 44):
        c.carve(np.maximum(np.abs(c.y - y), np.abs(c.x) - 366), 1.5, 0.5, 2)
    for x, y, turn in ((-220, 40, 12), (60, -60, 70), (250, 60, 30)):
        u, v = turned(c.x - x, c.y - y, turn)
        c.paint(box(u, v, 0, 0, 90, 60, 3), p.WOOD_PALE, lift=10, bevel=4, grain=0.3)
    _rust(c, 0.7, 0.6, 60)
    c.grime(0.55, 90)
    c.finish(shadow=0.85, reach=12)


@sprite("stacks.tank_wagon", 1312, 352)
def tank_wagon(c):
    """A rail tanker of ten metres."""
    c.paint(box(c.x, c.y, 0, 0, 1270, 210, 6), p.STEEL_DARK, lift=8, bevel=5, grain=0.25)
    for x in (-430, 430):
        for y in (-92, 92):
            c.paint(box(c.x, c.y, x, y, 250, 24, 6), p.RUST, lift=5, bevel=5, grain=0.3)
    c.paint(box(c.x, c.y, 0, 0, 1190, 292, 130), CRATE_GREY, lift=70, bevel=130, grain=0.12, shine=0.5)
    for x in (-380, -130, 130, 380):
        c.carve(np.maximum(np.abs(c.x - x), np.abs(c.y) - 140), 2, 0.45, 2.5)
    c.paint(box(c.x, c.y, 0, 0, 900, 46, 3), p.STEEL_DARK, lift=6, bevel=3, grain=0.4)
    c.paint(circle(c.x, c.y, 0, 0, 52), p.STEEL, lift=16, bevel=8, shine=0.4)
    c.carve(circle(c.x, c.y, 0, 0, 38), 2, 0.5, 2)
    for y in (-112, 112):
        _hatching(c, box(c.x, c.y, -490, y, 120, 26, 2))
    _rust(c, 0.85, 0.58, 90)
    c.grime(0.5, 140, p.DIRT)
    c.finish(shadow=0.85, reach=12)


@sprite("stacks.boxcar", 1568, 416)
def boxcar(c):
    """The roof of a goods wagon, twelve metres long."""
    for x in (-770, 770):
        c.paint(box(c.x, c.y, x, 0, 24, 60, 6), p.STEEL_DARK, lift=8, bevel=5)
    c.paint(box(c.x, c.y, 0, 0, 1510, 372, 6), CRATE_RED, lift=30, bevel=16, grain=0.2, shine=0.2)
    for index in range(17):
        c.carve(np.maximum(np.abs(c.x + 720 - index * 90), np.abs(c.y) - 176), 3, 0.35, 3)
    c.paint(box(c.x, c.y, 0, 0, 1480, 56, 2), p.WOOD_DARK, lift=6, bevel=3, grain=0.45)
    for x in range(-700, 701, 100):
        c.carve(np.maximum(np.abs(c.x - x), np.abs(c.y) - 26), 1.5, 0.5, 2)
    _rust(c, 0.85, 0.55, 90)
    c.grime(0.5, 140, p.DIRT)
    c.finish(shadow=0.85, reach=12)


@sprite("stacks.storage_tank", 1056, 1056, colour=p.PLASTER, radius=500)
@sprite("stacks.silo", 672, 672, colour=p.CONCRETE, radius=312)
def round_tank(c, colour, radius):
    """A tank from above: a flat cone of plates, a hatch and a railing round the rim."""
    c.paint(circle(c.x, c.y, 0, 0, radius), colour, lift=60, bevel=14, grain=0.16, shine=0.25)
    away = np.sqrt(c.x**2 + c.y**2)
    c.relief += np.clip(1.0 - away / radius, 0.0, 1.0) * 40.0
    for ring in (0.35, 0.68):
        c.carve(np.abs(away - radius * ring), 2, 0.4, 2)
    for turn in range(0, 180, 30):
        u, v = turned(c.x, c.y, turn)
        c.carve(np.maximum(np.abs(v), np.abs(u) - radius * 0.94), 1.6, 0.35, 2)
    rail = np.abs(away - radius * 0.94) - 5
    c.paint(rail, p.STEEL_DARK, lift=12, bevel=4, shine=0.4)
    c.paint(circle(c.x, c.y, radius * 0.3, -radius * 0.2, radius * 0.11), p.STEEL, lift=14, bevel=6, shine=0.4)
    c.carve(circle(c.x, c.y, radius * 0.3, -radius * 0.2, radius * 0.08), 2, 0.5, 2)
    c.paint(box(c.x, c.y, radius * 0.62, 0, radius * 0.6, 44, 2), p.STEEL_DARK, lift=5, bevel=3, grain=0.4)
    _rust(c, 0.8, 0.56, 110)
    c.grime(0.5, 150)
    c.finish(shadow=0.9, reach=14)


@sprite("stacks.column", 448, 448)
def column(c):
    """A distillation column with its platform."""
    c.paint(circle(c.x, c.y, 0, 0, 204), p.STEEL_DARK, lift=10, bevel=5, grain=0.4)
    for step in range(-190, 191, 18):
        c.carve(np.maximum(np.abs(c.x - step), circle(c.x, c.y, 0, 0, 196)), 2, 0.5, 3)
    c.paint(np.abs(np.sqrt(c.x**2 + c.y**2) - 200) - 5, p.PAINT_YELLOW, lift=8, bevel=4, grain=0.2)
    c.paint(circle(c.x, c.y, 0, 0, 132), p.STEEL, lift=60, bevel=70, grain=0.12, shine=0.6)
    for angle in range(0, 360, 30):
        u, v = turned(c.x, c.y, angle)
        c.paint(circle(u, v, 116, 0, 6), p.STEEL_DARK, lift=5, bevel=3)
    _pipe(c, 0, 0, 170, 96, 24, p.STEEL)
    _rust(c, 0.8, 0.57, 60)
    c.grime(0.5, 70)
    c.finish(shadow=0.9, reach=12)


@sprite("stacks.pipe_run", 512, 144)
def pipe_run(c):
    """Four metres of three pipes side by side, which join end to end."""
    for x in (-150, 106):
        c.paint(box(c.x, c.y, x, 0, 20, 136, 2), p.STEEL_DARK, lift=5, bevel=3)
    for y, radius, colour in ((-42, 20, p.STEEL), (4, 16, p.PAINT_YELLOW), (44, 18, p.RUST)):
        c.paint(np.abs(c.y - y) - radius, colour, lift=radius, bevel=radius, grain=0.15, shine=0.45)
        for x in (-150, 106):
            c.paint(box(c.x, c.y, x, y, 14, radius * 2 + 10, 3), p.STEEL_DARK, lift=5, bevel=4, shine=0.4)
    c.tint(smooth((c.noise(50, 5) - 0.56) * 6), p.RUST, 0.7)
    c.finish(outline=0.5, shadow=0.6, reach=6)


@sprite("stacks.transformer", 320, 256)
def transformer(c):
    c.paint(box(c.x, c.y, 0, 0, 280, 212, 5), p.CONCRETE, lift=5, bevel=4, grain=0.3)
    c.paint(box(c.x, c.y, 0, 0, 200, 130, 8), p.CLOTH_GREEN, lift=34, bevel=10, grain=0.2, shine=0.3)
    for y in (-84, 84):
        for x in range(-88, 89, 22):
            c.paint(box(c.x, c.y, x, y, 12, 30, 2), p.CLOTH_GREEN, lift=20, bevel=4, grain=0.2)
    for x in (-60, 0, 60):
        for radius, colour in ((20, p.BRICK), (13, p.BRICK), (6, p.STEEL)):
            c.paint(circle(c.x, c.y, x, 0, radius), colour, lift=12, bevel=6, shine=0.6)
    _hatching(c, box(c.x, c.y, 0, 98, 268, 12, 1), 28)
    _rust(c, 0.7, 0.6, 36)
    c.grime(0.5, 50)
    c.finish(shadow=0.8, reach=8)


@sprite("stacks.cable_drum", 224, 224)
def cable_drum(c):
    c.paint(circle(c.x, c.y, 0, 0, 98), p.WOOD, lift=26, bevel=5, grain=0.4)
    for x in range(-90, 91, 30):
        c.carve(np.maximum(np.abs(c.x - x), circle(c.x, c.y, 0, 0, 94)), 2, 0.55, 2)
    c.paint(np.abs(np.sqrt(c.x**2 + c.y**2) - 58) - 3, p.STEEL_DARK, lift=3, bevel=2)
    c.paint(circle(c.x, c.y, 0, 0, 17), p.INK, lift=-14, bevel=3)
    for angle in (0, 120, 240):
        u, v = turned(c.x, c.y, angle)
        c.paint(circle(u, v, 58, 0, 7), p.STEEL, lift=5, bevel=3, shine=0.5)
    c.grime(0.5, 40)
    c.finish(shadow=0.8, reach=8)


@sprite("stacks.forklift", 416, 192)
def forklift(c):
    for x in (-110, 40):
        for y in (-66, 66):
            c.paint(box(c.x, c.y, x, y, 62, 28, 8), p.RUBBER, lift=6, bevel=6)
    c.paint(box(c.x, c.y, -40, 0, 210, 122, 16), p.HAZARD, lift=24, bevel=12, grain=0.2, shine=0.4)
    c.paint(box(c.x, c.y, -40, 0, 104, 92, 6), p.INK, lift=-4, bevel=4)
    c.paint(box(c.x, c.y, -52, 0, 54, 56, 10), p.LEATHER, lift=8, bevel=8, grain=0.2)
    for y in (-46, 46):
        c.paint(box(c.x, c.y, -40, y, 116, 8, 2), p.STEEL_DARK, lift=16, bevel=3, shine=0.4)
    c.paint(box(c.x, c.y, 76, 0, 20, 112, 3), p.STEEL_DARK, lift=20, bevel=4, shine=0.4)
    for y in (-34, 34):
        c.paint(box(c.x, c.y, 136, y, 112, 18, 3), p.STEEL, lift=5, bevel=3, shine=0.5)
    _rust(c, 0.8, 0.57, 34)
    c.grime(0.5, 50, p.DIRT)
    c.finish(shadow=0.75, reach=8)


@sprite("stacks.boat", 1248, 448)
def boat(c):
    """A river trawler, nine metres long, that points right."""
    hull = [(-580, -150), (260, -190), (450, -140), (596, 0), (450, 140), (260, 190), (-580, 150)]
    c.paint(polygon(c.x, c.y, hull), CRATE_BLUE, lift=26, bevel=16, grain=0.2, shine=0.35)
    deck = [(-556, -126), (250, -160), (420, -116), (540, 0), (420, 116), (250, 160), (-556, 126)]
    c.paint(polygon(c.x, c.y, deck), p.WOOD, lift=-14, bevel=4, grain=0.4)
    for y in range(-140, 141, 28):
        c.carve(np.maximum(np.abs(c.y - y), polygon(c.x, c.y, deck) + 4), 1.5, 0.45, 2)
    c.paint(box(c.x, c.y, 130, 0, 260, 212, 10), p.PLASTER, lift=36, bevel=8, grain=0.2, shine=0.2)
    c.paint(box(c.x, c.y, 246, 0, 26, 176, 4), p.GLASS, lift=-3, bevel=4, shine=1.0)
    c.paint(circle(c.x, c.y, 90, -50, 30), p.STEEL, lift=14, bevel=20, shine=0.6)
    c.paint(box(c.x, c.y, -260, 0, 200, 140, 4), p.INK, lift=-12, bevel=4)
    c.paint(box(c.x, c.y, -260, 0, 176, 116, 4), p.WOOD_DARK, lift=10, bevel=4, grain=0.4)
    c.paint(circle(c.x, c.y, -470, 62, 40), p.RUBBER, lift=12, bevel=14)
    c.paint(circle(c.x, c.y, -470, 62, 18), p.WOOD, lift=-4, bevel=4)
    _rust(c, 0.7, 0.6, 60)
    c.grime(0.5, 110)
    c.finish(shadow=0.8, reach=12)


@sprite("stacks.bollard", 80, 80)
def bollard(c):
    c.paint(box(c.x, c.y, 0, 0, 58, 58, 6), p.STEEL_DARK, lift=5, bevel=4, grain=0.3)
    c.paint(circle(c.x, c.y, 0, 0, 22), p.PAINT_YELLOW, lift=20, bevel=10, grain=0.25, shine=0.3)
    c.paint(box(c.x, c.y, 0, 0, 62, 11, 5), p.STEEL_DARK, lift=8, bevel=5, shine=0.3)
    _rust(c, 0.8, 0.5, 18)
    c.finish(shadow=0.75, reach=6)


@sprite("stacks.crane_leg", 192, 192)
def crane_leg(c):
    """A foot of a gantry crane."""
    c.paint(box(c.x, c.y, 0, 0, 160, 160, 4), p.CONCRETE, lift=5, bevel=5, grain=0.35)
    c.paint(box(c.x, c.y, 0, 0, 104, 104, 4), p.PAINT_YELLOW, lift=40, bevel=6, grain=0.2, shine=0.3)
    c.paint(box(c.x, c.y, 0, 0, 74, 74, 2), p.STEEL_DARK, lift=-10, bevel=3)
    for turn in (45, 135):
        u, v = turned(c.x, c.y, turn)
        c.paint(box(u, v, 0, 0, 100, 10, 1), p.PAINT_YELLOW, lift=8, bevel=3, grain=0.2)
    _rust(c, 0.8, 0.55, 40)
    c.grime(0.5, 40)
    c.finish(shadow=0.85, reach=8)


@sprite("stacks.girder", 512, 176)
def girder(c):
    """Four metres of the bridge of a crane, seen from above."""
    for y in (-66, 66):
        c.paint(np.abs(c.y - y) - 13, p.PAINT_YELLOW, lift=16, bevel=4, grain=0.2, shine=0.3)
        c.paint(np.abs(c.y - y) - 4, p.STEEL, lift=5, bevel=3, shine=0.7)
    for x in (-256, -128, 0, 128, 256):
        c.paint(box(c.x, c.y, x, 0, 12, 126, 1), p.PAINT_YELLOW, lift=8, bevel=3, grain=0.2)
    for index in range(4):
        x = -192 + index * 128
        c.paint(segment(c.x, c.y, x - 58, -54, x + 58, 54, 4), p.PAINT_YELLOW, lift=6, bevel=3, grain=0.2)
    _rust(c, 0.8, 0.56, 40)
    c.finish(outline=0.6)


@sprite("stacks.crane_trolley", 176, 192)
def crane_trolley(c):
    c.paint(box(c.x, c.y, 0, 0, 140, 164, 5), p.STEEL_DARK, lift=16, bevel=6, grain=0.25, shine=0.3)
    c.paint(box(c.x, c.y, 0, 0, 96, 60, 14), p.HAZARD, lift=16, bevel=10, grain=0.2, shine=0.4)
    for x in range(-36, 37, 12):
        c.carve(np.maximum(np.abs(c.x - x), np.abs(c.y) - 30), 3, 0.5, 3)
    for y in (-60, 60):
        c.paint(circle(c.x, c.y, 0, y, 18), p.STEEL, lift=8, bevel=6, shine=0.6)
    _rust(c, 0.7, 0.58, 30)
    c.grime(0.4, 30)
    c.finish()


@sprite("stacks.crane_load", 352, 288)
def crane_load(c):
    """A bundle of steel beams in a sling."""
    for y in (-96, -48, 0, 48, 96):
        c.paint(box(c.x, c.y, 0, y, 312, 42, 2), p.RUST if y % 96 else p.STEEL_DARK, lift=20, bevel=4, grain=0.3, shine=0.25)
        c.paint(box(c.x, c.y, 0, y, 312, 10, 0), p.STEEL, lift=6, bevel=2, grain=0.2, shine=0.4)
    for x in (-90, 90):
        c.paint(box(c.x, c.y, x, 0, 16, 256, 3), p.HAZARD, lift=9, bevel=4, grain=0.2)
    for x in (-90, 90):
        for y in (-110, 110):
            c.paint(segment(c.x, c.y, x, y, 0, 0, 3.5), p.INK, lift=5, bevel=2)
    c.paint(circle(c.x, c.y, 0, 0, 16), p.STEEL, lift=12, bevel=7, shine=0.6)
    c.grime(0.45, 60)
    c.finish(shadow=0.4, reach=8)


@sprite("stacks.crane_control", 128, 112)
def crane_control(c):
    c.paint(box(c.x, c.y, 0, 0, 100, 78, 5), p.PAINT_YELLOW, lift=20, bevel=6, grain=0.2, shine=0.3)
    c.paint(box(c.x, c.y, 0, 2, 78, 54, 3), p.STEEL_DARK, lift=3, bevel=3, grain=0.2)
    c.paint(segment(c.x, c.y, -20, 8, -20, -20, 5), p.STEEL, lift=10, bevel=4, shine=0.7)
    c.paint(circle(c.x, c.y, -20, -22, 9), p.INK, lift=10, bevel=8, shine=0.5)
    for y in (-10, 14):
        c.paint(circle(c.x, c.y, 20, y, 8), p.HAZARD if y < 0 else p.CLOTH_GREEN, lift=5, bevel=4, shine=0.6)
    _rust(c, 0.6, 0.62, 24)
    c.finish(shadow=0.75, reach=6)


@sprite("stacks.valve", 128, 128)
def valve(c):
    """A hand wheel on a yellow pipe."""
    _pipe(c, -50, 0, 50, 0, 14, p.PAINT_YELLOW)
    for x in (-34, 34):
        c.paint(box(c.x, c.y, x, 0, 10, 44, 2), p.STEEL_DARK, lift=6, bevel=3, shine=0.3)
    for turn in (20, 80, 140):
        u, v = turned(c.x, c.y, turn)
        c.paint(box(u, v, 0, 0, 82, 8, 3), p.HAZARD, lift=9, bevel=4, grain=0.2)
    c.paint(np.abs(np.sqrt(c.x**2 + c.y**2) - 42) - 6, p.HAZARD, lift=14, bevel=6, grain=0.2, shine=0.4)
    c.paint(circle(c.x, c.y, 0, 0, 10), p.STEEL, lift=8, bevel=5, shine=0.6)
    c.grime(0.4, 24)
    c.finish(shadow=0.75, reach=6)


@sprite("stacks.leak", 160, 96)
def leak(c):
    """A burst joint of a yellow pipe."""
    _pipe(c, -72, 0, -12, 0, 17, p.PAINT_YELLOW)
    _pipe(c, 14, 3, 72, 0, 17, p.PAINT_YELLOW)
    for x in (-18, 20):
        c.paint(box(c.x, c.y, x, 1, 11, 54, 2), p.STEEL_DARK, lift=8, bevel=3, shine=0.3)
    split = c.rough(ellipse(c.x, c.y, 1, 2, 13, 17), 5, 9)
    c.paint(split, p.INK, lift=-8, bevel=3)
    c.tint(smooth((c.noise(16, 4) - 0.5) * 6), p.RUST, 0.7)
    c.finish(shadow=0.7, reach=6)


@sprite("stacks.cable_end", 144, 112)
def cable_end(c):
    """A torn cable with its copper bare."""
    for ax, ay, bx, by in ((-66, 26, -30, 4), (-30, 4, 6, 14), (6, 14, 30, -6)):
        c.paint(segment(c.x, c.y, ax, ay, bx, by, 7), p.INK, lift=8, bevel=6, shine=0.4)
    for end in ((56, -26), (60, -8), (50, 10)):
        c.paint(segment(c.x, c.y, 30, -6, end[0], end[1], 3, 1.2), p.HAZARD, lift=5, bevel=2, shine=0.8)
    c.tint(smooth((40 - np.sqrt((c.x - 40) ** 2 + c.y**2)) / 20) * 0.6, p.INK, 0.6)
    c.finish(shadow=0.6, reach=5)


@sprite("stacks.shutter", 128, 128)
def shutter(c):
    c.paint(box(c.x, c.y, 0, 0, 128, 128, 0), p.STEEL, lift=10, bevel=2, grain=0.2, shine=0.4)
    for y in range(-56, 57, 16):
        c.carve(np.abs(c.y - y), 4, 0.35, 3)
    for y in (-60, 60):
        _hatching(c, box(c.x, c.y, 0, y, 128, 8, 0), 32)
    _rust(c, 0.7, 0.58, 30)
    c.grime(0.45, 40)
    c.finish(outline=0.4)


@sprite("stacks.conveyor", 512, 144)
def conveyor(c):
    """Four metres of belt that join end to end."""
    for y in (-58, 58):
        c.paint(np.abs(c.y - y) - 9, p.STEEL_DARK, lift=16, bevel=4, grain=0.2, shine=0.3)
    c.paint(np.abs(c.y) - 49, p.RUBBER, lift=10, bevel=8, grain=0.25)
    for x in range(-224, 256, 64):
        c.carve(np.maximum(np.abs(c.x - x), np.abs(c.y) - 48), 2.5, 0.4, 3)
    c.tint(smooth((c.noise(40, 5) - 0.55) * 5), p.DIRT, 0.6)
    c.finish(outline=0.5, shadow=0.6, reach=6)


@sprite("stacks.lab_bench", 272, 112)
def lab_bench(c):
    c.paint(box(c.x, c.y, 0, 0, 252, 90, 3), p.LINEN, lift=18, bevel=4, grain=0.12, shine=0.4)
    c.paint(box(c.x, c.y, -76, -4, 60, 50, 6), p.STEEL_DARK, lift=14, bevel=6, shine=0.5)
    c.paint(circle(c.x, c.y, -66, -4, 13), p.STEEL, lift=12, bevel=6, shine=0.8)
    for x, y in ((6, -18), (24, -14), (14, 6), (34, 10)):
        c.paint(circle(c.x, c.y, x, y, 7), p.GLASS, lift=7, bevel=4, shine=1.0)
    c.paint(box(c.x, c.y, 86, 0, 54, 40, 2), p.PLASTER, lift=3, bevel=2, grain=0.3)
    c.grime(0.35, 40)
    c.finish(shadow=0.75, reach=7)


@sprite("stacks.cryo_tank", 144, 144)
def cryo_tank(c):
    c.paint(circle(c.x, c.y, 0, 0, 60), p.STEEL, lift=36, bevel=20, grain=0.1, shine=0.8)
    c.paint(circle(c.x, c.y, 0, 0, 34), p.CLOTH_BLUE, lift=10, bevel=8, grain=0.15, shine=0.4)
    c.paint(circle(c.x, c.y, 0, 0, 12), p.STEEL_DARK, lift=9, bevel=5, shine=0.6)
    _pipe(c, 34, 0, 64, 20, 6, p.STEEL_DARK)
    c.tint(smooth((c.noise(20, 4) - 0.6) * 7), p.LINEN, 0.5)
    c.finish(shadow=0.8, reach=7)


@sprite("stacks.server_rack", 128, 144)
def server_rack(c):
    c.paint(box(c.x, c.y, 0, 0, 104, 120, 3), p.STEEL_DARK, lift=30, bevel=5, grain=0.15, shine=0.4)
    for y in range(-44, 45, 11):
        c.carve(np.maximum(np.abs(c.y - y), np.abs(c.x) - 38), 2.5, 0.5, 2)
    _pipe(c, -30, -62, -30, -40, 5, p.CLOTH_BLUE)
    c.grime(0.4, 30)
    c.finish(shadow=0.75, reach=7)


@tile("stacks.water")
def harbour_water(c):
    """Deep, slow and slick with oil."""
    _base(c, HARBOUR, 0.05)
    swell = c.noise(110, 4)
    c.relief += swell * 14.0 + c.noise(30, 3) * 5.0
    c.shade(0.7 + swell * 0.55)
    c.tint(smooth((c.noise(150, 4) - 0.6) * 7), OIL, 0.45)
    ripple = c.noise(16, 3, 5.0)
    c.relief += ripple * 7.0
    c.shade(0.84 + ripple * 0.3)
    c.shine[:] = 0.8
    c.finish()
