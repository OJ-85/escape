"""What only The Buffer has: things of the Containment Authority, craters, mines and Gavel."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite, tile
from ..shapes import box, circle, ellipse, polygon, segment, turned
from .ground import _base, _cracks

CANVAS = rgb("4f5545")
CANVAS_DARK = rgb("3a3f34")
OLIVE = rgb("474c3a")
ARMOUR = rgb("4c5866")
ARMOUR_DARK = rgb("2b323a")
PLATE = rgb("66727f")
CLAY = rgb("4a3d31")


@tile("buffer.wall")
def wall(c):
    """Precast concrete panels, seen from above, with a lifting eye in each."""
    _base(c, p.CONCRETE, 0.4)
    c.shade(np.full(c.alpha.shape, 0.5))
    x = (c.x + 1024) % 128 - 64
    y = (c.y + 1024) % 128 - 64
    joint = np.minimum(64 - np.abs(x), 64 - np.abs(y))
    c.relief += np.clip(joint, 0, 5) * 1.2
    c.tint(np.clip(1.6 - joint * 0.5, 0, 1), p.INK, 0.7)
    c.carve(circle(x, y, 0, 0, 9), 3, 0.5, 2.5)
    c.tint(smooth((c.noise(50, 4) - 0.58) * 6), p.RUST, 0.3)
    c.grime(0.35, 60)
    c.finish()


@tile("buffer.scorched", metres=8)
def scorched(c):
    """Ground that was cleared with fire and tracked vehicles."""
    _base(c, CLAY, 0.22, 256)
    c.relief += c.noise(24, 4) * 12 + c.noise(90, 3) * 7
    c.shade(0.90 + c.noise(14, 4) * 0.2)
    # Soft and even: whatever stands out here is seen again every eight metres.
    c.tint(smooth((c.noise(190, 6) - 0.45) * 3), p.INK, 0.22)
    c.tint(smooth((c.noise(110, 5) - 0.56) * 5), p.CONCRETE, 0.20)
    near, _, tag = c.cells(17)
    stone = np.clip(2.6 - near / (1.2 + tag * 1.6), 0, 1) * (tag > 0.86)
    c.tint(stone, p.GRAVEL, 0.30)
    c.relief += stone * 3
    near, _, tag = c.cells(11)
    c.tint((tag > 0.80) * np.clip(1.6 - near / 2, 0, 1), p.INK, 0.6)
    _cracks(c, 12, 26, 1.3, 2.0)
    c.shine[:] = 0.04
    c.finish()


@sprite("buffer.mine", 64, 64)
def mine(c):
    """Only the lid shows, in loose earth."""
    earth = c.rough(circle(c.x, c.y, 0, 0, 25), 4, 9)
    c.paint(earth, p.DIRT, lift=4, bevel=10, grain=0.5, soft=6)
    c.paint(circle(c.x, c.y, 0, 0, 16), OLIVE, lift=5, bevel=4, grain=0.3, shine=0.2)
    for angle in range(0, 180, 45):
        u, v = turned(c.x, c.y, angle)
        c.carve(np.maximum(np.abs(v), np.abs(u) - 13), 1.5, 0.4, 1.4)
    c.paint(circle(c.x, c.y, 0, 0, 5), p.STEEL_DARK, lift=3, bevel=2, shine=0.5)
    c.tint(smooth((c.noise(14, 4) - 0.5) * 6), p.DIRT, 0.6)
    c.finish(shadow=0.4, reach=4)


@sprite("buffer.mine_sign", 96, 64)
def mine_sign(c):
    """A triangle on a post, leaning so that it can be read from above."""
    c.paint(segment(c.x, c.y, -40, 0, 4, 0, 3.5), p.STEEL_DARK, lift=6, bevel=3, shine=0.3)
    plate = polygon(c.x, c.y, [(-6, -27), (-6, 27), (40, 0)])
    c.paint(plate, p.PAINT_YELLOW, lift=8, bevel=3, grain=0.2)
    c.carve(plate + 5, 1, 0.8, 1.8)
    c.paint(segment(c.x, c.y, 24, 0, 9, 0, 2, 3), p.INK)
    c.paint(circle(c.x, c.y, 1, 0, 3), p.INK)
    c.scratches(5, p.RUST, 0.7, 10, within=c.alpha)
    c.grime(0.4, 20, p.DIRT)
    c.finish(shadow=0.7, reach=5)


@sprite("buffer.razor_wire", 512, 80)
def razor_wire(c):
    """Coils of wire along two rails."""
    for y in (-9, 9):
        c.paint(segment(c.x, c.y, -250, y, 250, y, 1.6), p.STEEL_DARK, lift=5, bevel=1.5, shine=0.4)
    for index in range(20):
        x = -238 + index * 25
        ring = np.abs(ellipse(c.x, c.y, x, (index * 13) % 7 - 3, 17, 29)) - 1.3
        c.paint(ring, p.STEEL, lift=8, bevel=1.5, shine=0.7)
        for step in range(6):
            u, v = turned(c.x - x, c.y, step * 60 + index * 17)
            barb = box(u, v / 1.7, 17, 0, 6, 1.6)
            c.paint(barb, p.STEEL, lift=2, shine=0.8)
    c.tint(smooth((c.noise(30, 4) - 0.5) * 6), p.RUST, 0.6)
    c.finish(shadow=0.35, reach=5)


@sprite("buffer.blast_wall", 512, 112)
def blast_wall(c):
    """Four concrete segments, side by side."""
    for index in range(4):
        x = -189 + index * 126
        c.paint(box(c.x, c.y, x, 0, 120, 88, 3), p.CONCRETE, lift=9, bevel=6, grain=0.3)
        c.paint(box(c.x, c.y, x, 0, 122, 34, 3), p.PLASTER, lift=26, bevel=5, grain=0.35)
        for side in (-34, 34):
            c.carve(circle(c.x, c.y, x + side, 0, 5), 4, 0.6, 2.5)
    c.paint(np.maximum(np.abs(c.y) - 8, np.abs(c.x + 60) - 34), p.HAZARD, cover=0.5)
    c.scratches(18, p.STEEL_DARK, 0.4, 18, within=c.alpha)
    c.grime(0.5, 50)
    c.finish(shadow=0.8, reach=8)


@sprite("buffer.tent", 800, 544)
def tent(c):
    """An army tent of 6 by 4 metres, ridge along its length."""
    for x in (-340, -115, 115, 340):
        for y in (-1, 1):
            c.paint(segment(c.x, c.y, x, y * 220, x * 1.05, y * 262, 2), p.LINEN, lift=3, bevel=2)
            c.paint(circle(c.x, c.y, x * 1.05, y * 262, 5), p.STEEL_DARK, lift=5, bevel=3)
    hull = c.rough(box(c.x, c.y, 0, 0, 752, 456, 10), 2, 40)
    c.paint(hull, CANVAS, lift=12, bevel=10, grain=0.18)
    c.relief += np.clip(1 - np.abs(c.y) / 228, 0, 1) * 60 * (hull < 0)
    c.shade(np.where(hull < 0, 0.86 + np.clip(-c.y / 228, -1, 1) * 0.16, 1.0))
    for x in (-250, 0, 250):
        c.carve(np.maximum(np.abs(c.x - x), hull), 3, 0.4, 3)
    c.carve(np.maximum(np.abs(c.y), hull), 2, 0.5, 3)
    c.relief += (c.noise(44, 4) - 0.5) * 12 * (hull < 0)
    c.paint(box(c.x, c.y, 200, 110, 90, 90, 4), p.PAINT, cover=0.75)
    for a, b in ((64, 20), (20, 64)):
        c.paint(box(c.x, c.y, 200, 110, a, b, 1), p.CLOTH_GREEN)
    c.tint(smooth((c.noise(90, 5) - 0.55) * 5), CANVAS_DARK, 0.6)
    c.grime(0.35, 80, p.DIRT)
    c.finish(shadow=0.85, reach=10)


@sprite("buffer.army_truck", 864, 352)
def army_truck(c):
    """A six-wheeled truck with a canvas bed. Points right. 6.2 by 2.4 metres."""
    for x in (-280, -170, 270):
        for y in (-138, 138):
            c.paint(box(c.x, c.y, x, y, 92, 34, 8), p.RUBBER, lift=6, bevel=8)
    c.paint(box(c.x, c.y, -10, 0, 780, 230, 10), p.STEEL_DARK, lift=8, bevel=6)
    c.paint(box(c.x, c.y, -140, 0, 520, 300, 14), CANVAS, lift=26, bevel=30, grain=0.2)
    for x in range(-370, 100, 92):
        c.relief += np.clip(1 - np.abs(c.x - x) / 9, 0, 1) * 9 * (np.abs(c.y) < 146)
    cab = polygon(c.x, c.y, [(130, -140), (290, -140), (400, -112), (400, 112), (290, 140), (130, 140)])
    c.paint(cab, OLIVE, lift=22, bevel=14, grain=0.15, shine=0.3)
    c.paint(polygon(c.x, c.y, [(268, -118), (300, -108), (300, 108), (268, 118)]), p.GLASS, lift=3, bevel=5, shine=1)
    c.paint(box(c.x, c.y, 200, 0, 116, 236, 8), OLIVE, lift=6, bevel=8, grain=0.15, shine=0.3)
    c.carve(box(c.x, c.y, 200, 0, 66, 66, 30), 2, 0.4, 2)
    for y in (-96, 96):
        c.paint(ellipse(c.x, c.y, 392, y, 8, 15), p.LINEN, shine=1)
    c.tint(smooth((c.noise(40, 5) - 0.62) * 7), p.RUST, 0.6)
    c.grime(0.5, 90, p.DIRT)
    c.finish(shadow=0.8, reach=10)


@sprite("buffer.crater", 448, 448)
def crater(c):
    """What a shell or a mine left: a rim of thrown earth around a dark hole."""
    rim = c.rough(circle(c.x, c.y, 0, 0, 168), 22, 34)
    c.paint(rim, p.DIRT, lift=16, bevel=70, grain=0.5, soft=26)
    hole = c.rough(circle(c.x, c.y, 0, 0, 98), 12, 26)
    c.relief -= np.clip(-hole / 90, 0, 1) * 70
    c.tint(np.clip(-hole / 44, 0, 1), p.INK, 0.8)
    soot = c.rough(circle(c.x, c.y, 0, 0, 150), 34, 40)
    c.tint(np.clip(-soot / 70, 0, 1), p.INK, 0.35)
    random = c.random()
    for _ in range(26):
        x, y = (random.random_sample(2) - 0.5) * 340
        c.paint(c.rough(circle(c.x, c.y, x, y, 3 + random.random_sample() * 7), 2, 6), p.GRAVEL, lift=6, bevel=5)
    c.finish(outline=0.0)


@sprite("buffer.ammo_crate", 160, 112)
def ammo_crate(c):
    c.paint(box(c.x, c.y, 0, 0, 134, 82, 3), OLIVE, lift=18, bevel=4, grain=0.35)
    for y in (-22, 0, 22):
        c.carve(np.maximum(np.abs(c.y - y), np.abs(c.x) - 66), 2, 0.4, 1.6)
    for x in (-42, 42):
        c.paint(box(c.x, c.y, x, 0, 11, 84, 1), p.STEEL_DARK, lift=3, bevel=2, shine=0.4)
    c.paint(box(c.x, c.y, 0, 0, 44, 20, 1), p.PAINT, cover=0.7)
    c.grime(0.45, 30, p.DIRT)
    c.finish(shadow=0.75, reach=6)


@sprite("buffer.antenna", 400, 400)
def antenna(c):
    """A lattice mast from straight above, with its dishes and guy wires."""
    for angle in (45, 135, 225, 315):
        u, v = turned(c.x, c.y, angle)
        c.paint(segment(u, v, 0, 0, 196, 0, 1.4), p.STEEL, lift=2, shine=0.4)
        c.paint(box(u, v, 180, 0, 24, 24, 3), p.CONCRETE, lift=8, bevel=4, grain=0.3)
    c.paint(box(c.x, c.y, 0, 0, 128, 128, 4), p.CONCRETE, lift=6, bevel=5, grain=0.35)
    for size, lift in ((92, 8), (62, 10), (34, 12)):
        frame = np.abs(box(c.x, c.y, 0, 0, size, size, 2)) - 3.4
        c.paint(frame, p.STEEL, lift=lift, bevel=3, shine=0.5)
    for angle in (0, 90):
        u, v = turned(c.x, c.y, angle + 45)
        c.paint(segment(u, v, -58, 0, 58, 0, 2.6), p.STEEL_DARK, lift=5, bevel=2)
    for angle in (20, 160, 265):
        u, v = turned(c.x, c.y, angle)
        c.paint(ellipse(u, v, 58, 0, 13, 32), p.PLASTER, lift=14, bevel=10, shine=0.3)
        c.paint(circle(u, v, 74, 0, 5), p.STEEL_DARK, lift=5, bevel=3)
    c.paint(circle(c.x, c.y, 0, 0, 7), p.BLOOD, lift=6, bevel=4, shine=1.0)
    c.grime(0.3, 40)
    c.finish(shadow=0.6, reach=8)


@sprite("buffer.fuel_bladder", 512, 352)
def fuel_bladder(c):
    """A rubber fuel tank that lies on the ground like a pillow."""
    c.paint(box(c.x, c.y, 0, 0, 488, 326, 6), p.STEEL_DARK, lift=4, bevel=4, grain=0.3)
    skin = c.rough(box(c.x, c.y, 0, 0, 436, 274, 46), 3, 40)
    c.paint(skin, CANVAS_DARK, lift=44, bevel=110, grain=0.12, shine=0.35)
    for x in (-110, 0, 110):
        c.carve(np.maximum(np.abs(c.x - x), skin), 5, 0.35, 4)
    c.paint(circle(c.x, c.y, 0, 0, 20), p.STEEL, lift=8, bevel=5, shine=0.6)
    c.paint(segment(c.x, c.y, 0, 0, 0, 168, 6), p.INK, lift=6, bevel=5, shine=0.3)
    c.grime(0.35, 60, p.DIRT)
    c.finish(shadow=0.7, reach=8)


@sprite("buffer.stump", 128, 128)
def stump(c):
    """Every tree here was felled, to give the guns a clear view."""
    c.paint(c.rough(circle(c.x, c.y, 0, 0, 42), 9, 16), p.WOOD_DARK, lift=14, bevel=8, grain=0.5)
    cut = c.rough(circle(c.x, c.y, 1, 0, 30), 2, 12)
    c.paint(cut, p.WOOD_PALE, lift=6, bevel=3, grain=0.3)
    for radius in (8, 15, 22):
        c.carve(np.maximum(np.abs(circle(c.x, c.y, 2, 1, radius)), cut), 1, 0.35, 1.4)
    c.tint(smooth((c.noise(30, 4) - 0.5) * 6), p.INK, 0.5)
    c.finish(shadow=0.7, reach=6)


@sprite("buffer.gavel", 320, 288)
def gavel(c):
    """The hunter drone: an armoured hammer head between four shrouded rotors."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            c.paint(segment(c.x, c.y, sx * 20, sy * 20, sx * 92, sy * 84, 13, 9), ARMOUR_DARK, lift=10, bevel=6, shine=0.4)
            ring = np.abs(circle(c.x, c.y, sx * 92, sy * 84, 47)) - 5
            c.paint(ring, ARMOUR, lift=16, bevel=5, grain=0.12, shine=0.45)
            c.paint(circle(c.x, c.y, sx * 92, sy * 84, 11), p.STEEL_DARK, lift=12, bevel=5, shine=0.6)
    hull = polygon(c.x, c.y, [(-86, -30), (-52, -52), (38, -46), (84, -58), (108, -46), (108, 46), (84, 58),
                              (38, 46), (-52, 52), (-86, 30)])
    c.paint(hull, ARMOUR, lift=30, bevel=14, grain=0.12, shine=0.45)
    c.carve(hull + 11, 2.5, 0.4, 2)
    c.paint(box(c.x, c.y, 88, 0, 30, 98, 3), PLATE, lift=12, bevel=6, grain=0.15, shine=0.6)
    c.paint(np.maximum(np.abs(c.x + c.y * 0.5 + 24) - 6, hull + 13), p.PAINT, cover=0.8)
    for y in (-22, 0, 22):
        c.carve(np.maximum(np.abs(c.y - y), np.abs(c.x + 56) - 18), 3, 0.6, 2)
    c.scratches(26, p.STEEL, 0.6, 20, within=np.clip(-hull, 0, 1))
    c.grime(0.3, 30)
    c.finish(outline=0.65)


@sprite("buffer.desk_radio", 256, 128)
def desk_radio(c):
    """A field radio desk with its sets."""
    c.paint(box(c.x, c.y, 0, 0, 240, 104, 3), OLIVE, lift=14, bevel=4, grain=0.3)
    for x, width in ((-72, 74), (8, 66), (78, 54)):
        c.paint(box(c.x, c.y, x, -18, width, 52, 3), ARMOUR_DARK, lift=14, bevel=4, shine=0.3)
        for step in range(3):
            c.paint(circle(c.x, c.y, x - width / 4 + step * width / 4, 2, 4), p.STEEL, lift=4, bevel=2, shine=0.7)
    c.paint(box(c.x, c.y, -20, 32, 60, 26, 1), p.LINEN, grain=0.1)
    c.finish(shadow=0.7, reach=6)
