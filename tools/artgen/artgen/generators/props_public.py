"""Things in schools, shops, clinics and stations. Sizes are true: 128 pixels are a metre."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import box, circle, ellipse, polygon, segment, turned

BOARD = rgb("33443c")
SCREEN = rgb("1d2629")
MIX = [p.RUST, p.LINEN, p.CLOTH_BLUE, p.CLOTH_GREEN, p.HAZARD, p.CONCRETE, p.CAR_TEAL]


def _rust(c, amount: float = 0.6, more: float = 0.56):
    c.tint(smooth((c.noise(28, 5) - more) * 6), p.RUST, amount)


def _goods(c, width: float, depth: float, count: int, full: float = 0.7):
    """Rows of tins and boxes, with gaps where somebody has been."""
    random = c.random()
    step = width / count
    for index in range(count):
        if random.random_sample() > full:
            continue
        x, tone = -width / 2 + (index + 0.5) * step, MIX[int(random.random_sample() * len(MIX))]
        y = (random.random_sample() - 0.5) * 3
        if index % 3 == 0:
            c.paint(circle(c.x, c.y, x, y, step * 0.4), tone, lift=6, bevel=3, shine=0.4)
        else:
            c.paint(box(c.x, c.y, x, y, step * 0.8, depth, 1.5), tone, lift=7, bevel=3, grain=0.2)


@sprite("world.school_desk", 112, 128)
def school_desk(c):
    """A desk and its chair, for one pupil."""
    c.paint(box(c.x, c.y, 0, 34, 46, 40, 8), p.CLOTH_BLUE, lift=7, bevel=6, grain=0.2, shine=0.2)
    c.paint(box(c.x, c.y, 0, 54, 48, 9, 4), p.CLOTH_BLUE, lift=12, bevel=4, shine=0.2)
    c.paint(box(c.x, c.y, 0, -20, 90, 54, 4), p.WOOD_PALE, lift=13, bevel=3, grain=0.25, shine=0.15)
    c.paint(box(*turned(c.x - 12, c.y + 22, 14), 0, 0, 24, 31, 0), p.PAINT, lift=1, bevel=1)
    c.scratches(8, p.WOOD_DARK, 0.7, 14, within=c.alpha)
    c.grime(0.4, 30)
    c.finish(shadow=0.7, reach=5)


@sprite("world.desk", 224, 128)
def desk(c):
    """An office or teacher's desk with a dead computer."""
    c.paint(box(c.x, c.y, 0, 0, 200, 96, 3), p.WOOD, lift=15, bevel=4, grain=0.3)
    c.paint(box(c.x, c.y, -40, -24, 62, 14, 3), p.STEEL_DARK, lift=16, bevel=4, shine=0.4)
    c.paint(box(c.x, c.y, -40, -15, 56, 5, 1), SCREEN, lift=2, shine=1.0)
    c.paint(box(c.x, c.y, -40, 18, 56, 18, 2), p.PLASTER, lift=3, bevel=2)
    for y in (13, 18, 23):
        c.carve(box(c.x, c.y, -40, y, 48, 0.6, 0), 0.8, 0.35, 1)
    for x, y, angle in ((48, -10, 8), (56, 14, -17), (30, 26, 30)):
        u, v = turned(c.x - x, c.y - y, angle)
        c.paint(box(u, v, 0, 0, 27, 36, 0), p.PAINT, lift=1.5, bevel=1)
    c.paint(circle(c.x, c.y, 82, -30, 9), p.CLOTH_GREEN, lift=8, bevel=3, shine=0.4)
    c.grime(0.4, 40)
    c.finish(shadow=0.75, reach=6)


@sprite("world.office_chair", 96, 96)
def office_chair(c):
    for angle in range(0, 360, 72):
        x, y = turned(c.x, c.y, angle)
        c.paint(segment(x, y, 0, 0, 36, 0, 5, 3.5), p.STEEL_DARK, lift=4, bevel=3, shine=0.4)
    c.paint(box(c.x, c.y, 0, -2, 54, 52, 14), p.STEEL_DARK, lift=12, bevel=10, grain=0.2)
    c.paint(box(c.x, c.y, 0, 25, 50, 13, 6), p.STEEL_DARK, lift=20, bevel=6, grain=0.2)
    c.grime(0.4, 26, p.DIRT)
    c.finish(shadow=0.7, reach=5)


@sprite("world.locker_row", 272, 88, colour=p.CLOTH_BLUE)
@sprite("world.filing_cabinets", 272, 88, colour=p.PLASTER)
def locker_row(c, colour):
    """Two metres of steel cupboards. One door hangs open."""
    c.paint(box(c.x, c.y, 0, -4, 256, 62, 2), colour, lift=20, bevel=3, grain=0.2, shine=0.4)
    for index in range(1, 6):
        c.carve(np.maximum(np.abs(c.x + 128 - index * 42.7), np.abs(c.y + 4) - 30), 2.5, 0.6, 1.5)
    for index in range(6):
        x = -106.7 + index * 42.7
        c.paint(box(c.x, c.y, x + 11, 28, 5, 6, 1), p.STEEL, lift=3, bevel=2, shine=0.7)
    u, v = turned(c.x + 42.7, c.y - 26, 52)
    c.paint(box(u, v, 0, 7, 5, 34, 1), colour, lift=14, bevel=2, shine=0.4)
    _rust(c)
    c.grime(0.4, 40)
    c.finish(shadow=0.75, reach=6)


@sprite("world.chalkboard", 384, 48)
def chalkboard(c):
    """On a wall, seen from above: the frame, the ledge and the chalk on it."""
    c.paint(box(c.x, c.y, 0, -4, 368, 16, 2), p.WOOD, lift=12, bevel=3, grain=0.3)
    c.paint(box(c.x, c.y, 0, 1, 356, 6, 0), BOARD, lift=2)
    c.paint(box(c.x, c.y, 0, 10, 340, 9, 2), p.WOOD_DARK, lift=5, bevel=3, grain=0.3)
    for x in (-120, -96, 30, 41, 130):
        c.paint(box(c.x, c.y, x, 10, 9, 3.4, 1), p.PAINT, lift=2, bevel=1)
    c.finish(shadow=0.6, reach=4)


@sprite("world.bleachers", 512, 288)
def bleachers(c):
    """Four rows of seats that rise away from the floor."""
    c.paint(box(c.x, c.y, 0, 0, 494, 266, 2), p.INK, lift=2)
    for index in range(4):
        y = 100 - index * 66
        c.paint(box(c.x, c.y, 0, y + 18, 490, 26, 1), p.STEEL_DARK, lift=4 + index * 6, bevel=2, grain=0.2)
        c.paint(box(c.x, c.y, 0, y - 10, 494, 34, 2), p.WOOD_PALE, lift=10 + index * 7, bevel=3, grain=0.3)
        for x in (-124, 0, 124):
            c.carve(np.maximum(np.abs(c.x - x), np.abs(c.y - y + 10) - 17), 2, 0.5, 1.4)
    c.scratches(40, p.WOOD_DARK, 0.5, 40, within=c.alpha)
    c.grime(0.45, 80)
    c.finish(shadow=0.75, reach=8)


@sprite("world.basketball_hoop", 256, 160, pivot=(40, 80))
def hoop(c):
    x = c.x + 88
    c.paint(segment(x, c.y, 0, 0, 70, 0, 7), p.STEEL_DARK, lift=10, bevel=5, shine=0.4)
    c.paint(box(x, c.y, 76, 0, 12, 146, 2), p.LINEN, lift=22, bevel=3, grain=0.15)
    c.paint(np.abs(circle(x, c.y, 112, 0, 27)) - 3, p.HAZARD, lift=18, bevel=3, shine=0.4)
    for angle in range(0, 360, 30):
        u, v = turned(x - 112, c.y, angle)
        c.paint(segment(u, v, 25, 0, 14, 5, 1.2), p.LINEN, lift=8, bevel=1)
    c.finish(shadow=0.45, reach=5)


@sprite("world.gym_mat", 272, 144, colour=p.CLOTH_BLUE)
@sprite("world.mattress", 272, 144, colour=p.LINEN)
def mat(c, colour):
    pad = c.rough(box(c.x, c.y, 0, 0, 250, 122, 8), 1.5, 30)
    c.paint(pad, colour, lift=9, bevel=9, grain=0.22)
    if colour is p.LINEN:
        near = np.sqrt((c.x % 42 - 21) ** 2 + (c.y % 40 - 20) ** 2)
        c.relief -= np.clip(1.0 - near / 9.0, 0, 1) * 5.0
    else:
        c.carve(np.abs(c.x), 4, 0.5, 2.5)
    c.tint(smooth((c.noise(60, 4) - 0.6) * 7), p.DIRT, 0.55)
    c.grime(0.35, 60)
    c.finish(shadow=0.6, reach=6)


@sprite("world.bench", 288, 80, colour=p.WOOD)
@sprite("world.bench_metal", 288, 80, colour=p.STEEL)
def bench(c, colour):
    for x in (-100, 100):
        c.paint(box(c.x, c.y, x, 0, 12, 62, 2), p.STEEL_DARK, lift=5, bevel=3, shine=0.4)
    for index in range(4):
        slat = box(c.x, c.y, 0, -21 + index * 13.5, 262, 11, 1.5)
        c.paint(slat, colour, lift=10, bevel=3, grain=0.35, shine=0.4 if colour is p.STEEL else 0.0)
    c.paint(box(c.x, c.y, 0, -29, 264, 7, 2), colour, lift=20, bevel=3, grain=0.35)
    if colour is p.STEEL:
        _rust(c)
    c.grime(0.35, 40)
    c.finish(shadow=0.7, reach=6)


@sprite("world.gondola", 400, 144, full=0.45)
@sprite("world.gondola_empty", 400, 144, full=0.08)
def gondola(c, full):
    """Supermarket shelving with goods on both sides."""
    c.paint(box(c.x, c.y, 0, 0, 380, 122, 2), p.STEEL, lift=8, bevel=3, grain=0.2, shine=0.25)
    c.paint(box(c.x, c.y, 0, 0, 370, 112, 1), p.STEEL_DARK, lift=-4, bevel=2, grain=0.25)
    y = c.y
    for shift in (-32, 32):
        c.y = y - shift
        _goods(c, 356, 34, 17, full)
    c.y = y
    c.paint(box(c.x, c.y, 0, 0, 380, 10, 1), p.STEEL, lift=20, bevel=3, grain=0.2, shine=0.4)
    c.grime(0.5, 50)
    c.finish(shadow=0.75, reach=7)


@sprite("world.checkout", 336, 160)
def checkout(c):
    c.paint(box(c.x, c.y, 0, -14, 312, 92, 4), p.PLASTER, lift=15, bevel=4, grain=0.2, shine=0.2)
    c.paint(box(c.x, c.y, -58, -20, 184, 52, 2), p.RUBBER, lift=-3, bevel=2, grain=0.2, shine=0.2)
    for x in range(-140, 34, 18):
        c.carve(np.maximum(np.abs(c.x - x), np.abs(c.y + 20) - 25), 0.8, 0.3, 1.2)
    c.paint(box(c.x, c.y, 74, -20, 44, 50, 2), p.STEEL, lift=3, bevel=2, shine=0.7)
    c.paint(box(c.x, c.y, 74, -20, 20, 26, 1), SCREEN, lift=1, shine=1.0)
    c.paint(box(c.x, c.y, 124, -14, 48, 56, 4), p.STEEL_DARK, lift=14, bevel=6, shine=0.4)
    c.paint(box(c.x, c.y, 118, 0, 30, 18, 1), p.CLOTH_GREEN, lift=2, bevel=1)
    c.paint(box(*turned(c.x - 104, c.y - 54, 6), 0, 0, 78, 24, 1), p.CLOTH_BROWN, lift=4, bevel=2, grain=0.3)
    c.grime(0.45, 50)
    c.finish(shadow=0.75, reach=7)


@sprite("world.shopping_cart", 128, 96)
def shopping_cart(c):
    basket = polygon(c.x, c.y, [(-46, -30), (46, -22), (46, 22), (-46, 30)])
    c.paint(basket, p.INK, lift=2, cover=0.55)
    grid = np.minimum(np.abs(c.x % 11 - 5.5), np.abs(c.y % 11 - 5.5)) - 1.2
    c.paint(np.maximum(grid, basket), p.STEEL, lift=7, bevel=1.5, shine=0.7)
    c.paint(np.abs(basket) - 2.6, p.STEEL, lift=15, bevel=3, shine=0.8)
    c.paint(segment(c.x, c.y, -54, -28, -54, 28, 4.2), p.RUST, lift=17, bevel=4)
    _rust(c, 0.6, 0.6)
    c.finish(shadow=0.55, reach=5)


@sprite("world.vending_machine", 144, 128, colour=p.CAR_TEAL)
@sprite("world.ticket_machine", 144, 128, colour=p.HAZARD)
def vending(c, colour):
    c.paint(box(c.x, c.y, 0, -4, 118, 94, 4), colour, lift=26, bevel=6, grain=0.2, shine=0.4)
    c.paint(box(c.x, c.y, 0, -12, 92, 54, 3), p.STEEL_DARK, lift=2, bevel=3, grain=0.2)
    for x in range(-34, 35, 17):
        c.carve(np.maximum(np.abs(c.x - x) - 2, np.abs(c.y + 12) - 18), 2, 0.6, 2)
    c.paint(box(c.x, c.y, -14, 47, 74, 8, 1), SCREEN, lift=2, bevel=2, shine=1.0)
    c.paint(box(c.x, c.y, 42, 47, 16, 10, 1), p.STEEL, lift=5, bevel=2, shine=0.7)
    _rust(c, 0.6, 0.58)
    c.grime(0.4, 40)
    c.finish(shadow=0.8, reach=6)


@sprite("world.clothes_rack", 240, 112)
def clothes_rack(c):
    for x in (-104, 104):
        c.paint(segment(c.x, c.y, x, -42, x, 42, 4), p.STEEL_DARK, lift=4, bevel=3, shine=0.4)
    c.paint(segment(c.x, c.y, -106, 0, 106, 0, 3.4), p.STEEL, lift=18, bevel=3, shine=0.7)
    random = c.random()
    for index in range(11):
        if index in (3, 7, 8):
            continue
        x, tilt = -88 + index * 17, (random.random_sample() - 0.5) * 16
        u, v = turned(c.x - x, c.y, tilt)
        c.paint(c.rough(box(u, v, 0, 0, 11, 68, 5), 1.5, 9), MIX[index % 7], lift=14, bevel=5, grain=0.3)
    c.grime(0.4, 30)
    c.finish(shadow=0.65, reach=5)


@sprite("world.washing_machine", 112, 112)
def washer(c):
    c.paint(box(c.x, c.y, 0, -2, 86, 84, 4), p.LINEN, lift=20, bevel=5, grain=0.1, shine=0.4)
    c.paint(box(c.x, c.y, 0, -34, 78, 14, 2), p.PLASTER, lift=5, bevel=3)
    for x in (-24, -8, 24):
        c.paint(circle(c.x, c.y, x, -34, 4.5), p.STEEL, lift=4, bevel=2, shine=0.7)
    c.carve(box(c.x, c.y, 0, 8, 62, 52, 6), 2, 0.4, 1.8)
    _rust(c, 0.6, 0.6)
    c.grime(0.4, 40)
    c.finish(shadow=0.75, reach=6)


@sprite("world.pallet", 160, 160, load=False)
@sprite("world.pallet_boxes", 160, 160, load=True)
def pallet(c, load):
    for x in (-58, 0, 58):
        c.paint(box(c.x, c.y, x, 0, 13, 136, 1), p.WOOD_DARK, lift=4, bevel=2, grain=0.3)
    for index in range(6):
        tone = p.WOOD if index % 2 else p.WOOD_PALE
        c.paint(box(c.x, c.y, 0, -59 + index * 23.6, 138, 16, 1), tone, lift=9, bevel=2, grain=0.35)
    if load:
        for x, y, w, h, angle in ((-32, -30, 58, 60, 2), (32, -34, 56, 52, -3), (-26, 34, 70, 54, -2), (42, 28, 46, 62, 7)):
            u, v = turned(c.x - x, c.y - y, angle)
            c.paint(box(u, v, 0, 0, w, h, 1), rgb("8c6f4e"), lift=18, bevel=3, grain=0.2)
            c.paint(np.maximum(np.abs(v) - 4, box(u, v, 0, 0, w, h)), p.WOOD_PALE, lift=1, cover=0.8)
    c.grime(0.4, 44)
    c.finish(shadow=0.75, reach=6)


@sprite("world.hospital_bed", 288, 144)
def hospital_bed(c):
    for x in (-124, 124):
        c.paint(box(c.x, c.y, x, 0, 10, 110, 4), p.STEEL, lift=18, bevel=4, shine=0.7)
    c.paint(box(c.x, c.y, 0, 0, 240, 100, 8), p.LINEN, lift=12, bevel=8, grain=0.12)
    c.paint(c.rough(box(c.x, c.y, -88, 0, 46, 72, 12), 2, 18), p.PAINT, lift=8, bevel=12, grain=0.12)
    sheet = c.rough(box(c.x, c.y, 34, 4, 164, 104, 6), 4, 40)
    c.paint(sheet, p.CAR_TEAL, lift=5, bevel=6, grain=0.2)
    c.relief += np.clip(0.5 - sheet, 0, 1) * c.noise(34, 4, stretch=2) * 9
    for y in (-58, 58):
        c.paint(segment(c.x, c.y, -50, y, 60, y, 3), p.STEEL, lift=16, bevel=3, shine=0.7)
    c.tint(smooth((c.noise(60, 4) - 0.62) * 9), p.BLOOD_DARK, 0.8)
    c.grime(0.35, 60)
    c.finish(shadow=0.7, reach=6)


@sprite("world.medical_cart", 112, 96)
def medical_cart(c):
    """Bottles and a tray. The cross is green: a red one on white is a protected emblem."""
    c.paint(box(c.x, c.y, 0, 0, 88, 64, 5), p.STEEL, lift=14, bevel=4, grain=0.15, shine=0.6)
    c.paint(box(c.x, c.y, 0, 0, 78, 54, 3), p.STEEL, lift=-3, bevel=2, shine=0.6)
    c.paint(box(c.x, c.y, -18, 0, 32, 26, 3), p.PAINT, lift=8, bevel=3)
    for w, h in ((14, 5), (5, 14)):
        c.paint(box(c.x, c.y, -18, 0, w, h), p.CLOTH_GREEN, lift=1)
    for x, y, tone in ((14, -14, p.GLASS), (28, -10, p.WOOD), (18, 8, p.GLASS), (31, 12, p.LINEN)):
        c.paint(circle(c.x, c.y, x, y, 6), tone, lift=9, bevel=3, shine=0.8)
    c.grime(0.35, 30)
    c.finish(shadow=0.7, reach=5)


@sprite("world.body_bag", 272, 112)
def body_bag(c):
    u = c.x + (c.noise(80, 2) - 0.5) * 10
    shape = np.minimum(ellipse(u, c.y, 20, 0, 106, 34), ellipse(u, c.y, -76, 0, 40, 26))
    c.paint(c.rough(shape, 4, 26), p.RUBBER, lift=20, bevel=28, shine=0.6)
    folds = np.abs(c.noise(30, 4, stretch=2) - 0.5) * 12
    c.relief -= np.clip(3.0 - folds, 0.0, 3.0) * 1.6
    c.paint(np.maximum(np.abs(c.y + 3) - 1.6, shape + 6), p.STEEL, lift=2, bevel=1, shine=0.8)
    c.paint(box(*turned(c.x - 96, c.y - 26, 20), 0, 0, 16, 22, 1), p.PAINT_YELLOW, lift=2, bevel=1)
    c.finish(shadow=0.7, reach=6)


@sprite("world.turnstile", 144, 144)
def turnstile(c):
    for y in (-56, 56):
        c.paint(box(c.x, c.y, 0, y, 128, 26, 6), p.STEEL, lift=20, bevel=6, grain=0.2, shine=0.5)
        c.paint(box(c.x, c.y, -34, y, 26, 12, 2), SCREEN, lift=1, shine=1.0)
    c.paint(circle(c.x, c.y, 10, 40, 10), p.STEEL_DARK, lift=14, bevel=5, shine=0.5)
    c.paint(segment(c.x, c.y, 10, 38, 10, -22, 4), p.STEEL, lift=14, bevel=4, shine=0.8)
    c.paint(segment(c.x, c.y, 10, 40, 42, 22, 3.4), p.STEEL, lift=9, bevel=3, shine=0.7)
    _rust(c, 0.6, 0.62)
    c.finish(shadow=0.65, reach=5)
