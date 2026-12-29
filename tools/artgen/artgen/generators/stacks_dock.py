"""The working things of the port and the ground of The Stacks."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite, tile
from ..shapes import box, circle, ellipse, polygon, segment, turned
from .ground import _base, _cracks, _hollow

TARP = rgb("4d5f58")
FISH = rgb("8b9596")
NET = rgb("5d6b58")


def _rust(c, amount: float, more: float = 0.58, cell: float = 36):
    c.tint(smooth((c.noise(cell, 5) - more) * 6), p.RUST, amount)


@tile("stacks.cobbles", metres=6)
def cobbles(c):
    """Granite setts, worn round by a century of carts, with a tide of grit between them."""
    _base(c, p.STEEL_DARK, 0.3)
    x, y, tag = _hollow(c, 32, 24, 13)
    sett = c.rough(box(x, y, 0, 0, 28, 20, 7), 2.0, 9)
    body = np.clip(-sett / 8, 0, 1)
    c.colour[:] = np.array(p.DIRT) * 0.55
    stone = np.clip(0.8 - sett, 0, 1)
    tone = np.array(p.GRAVEL)[None, None, :] * (0.66 + tag * 0.42)[..., None]
    c.colour = c.colour + (tone - c.colour) * stone[..., None]
    c.tint(stone * (tag > 0.86), p.BRICK, 0.35)
    c.relief += body * 7 + (tag - 0.5) * 4
    wet = smooth((c.noise(220, 4) - 0.55) * 6)
    c.shade(1.0 - wet * 0.30)
    c.shine[:] = 0.10 + wet * 0.55 * stone
    c.shade(0.90 + c.noise(260, 4) * 0.2)
    c.tint(smooth((c.noise(60, 4) - 0.66) * 8) * (1 - stone), p.GRASS, 0.7)
    c.grime(0.35, 120)
    c.finish()


@tile("stacks.oily_concrete", metres=6)
def oily_concrete(c):
    """Slabs of three metres. Oil has soaked in and never dries."""
    _base(c, p.CONCRETE, 0.30, 200)
    c.shade(0.70 + c.noise(9, 3) * 0.12)
    x, y, tag = _hollow(c, 384, 384)
    joint = np.clip(box(x, y, 0, 0, 384, 384, 2) + 3.4, 0, 3) / 3
    c.shade(0.93 + tag * 0.12)
    c.relief -= joint * 4
    c.tint(joint, p.INK, 0.75)
    _cracks(c, 7, 34, 1.7, 2.0)
    near, second, stone = c.cells(9)
    c.tint((stone > 0.93) * np.clip(1.6 - near / 2, 0, 1), p.GRAVEL, 0.5)
    field = c.noise(210, 5)
    soaked = smooth((field - 0.53) * 9)
    c.tint(soaked, p.TAR, 0.34)
    fresh = smooth((field - 0.66) * 16)
    c.tint(fresh, p.INK, 0.42)
    c.tint(smooth((c.noise(120, 4) - 0.66) * 8), p.RUST, 0.18)
    c.shine[:] = 0.05 + soaked * 0.22 + fresh * 0.6
    c.grime(0.16, 130)
    c.finish()


@sprite("stacks.crane_cab", 384, 384)
def crane_cab(c):
    """The operator sat here, on the right, with a glass floor under the boots."""
    for y in (-126, 126):
        c.paint(box(c.x, c.y, -20, y, 330, 34, 3), p.STEEL_DARK, lift=14, bevel=5, grain=0.2, shine=0.3)
        for x in range(-160, 121, 40):
            c.paint(circle(c.x, c.y, x, y, 4), p.STEEL, lift=3, bevel=3, shine=0.6)
    c.paint(box(c.x, c.y, -10, 0, 316, 252, 12), p.PAINT_YELLOW, lift=34, bevel=9, grain=0.25, shine=0.35)
    c.paint(box(c.x, c.y, -74, 0, 150, 206, 4), p.STEEL_DARK, lift=8, bevel=5, grain=0.2)
    for x in range(-134, -13, 15):
        c.carve(np.maximum(np.abs(c.x - x) - 2, np.abs(c.y) - 88), 4, 0.65, 2)
    c.paint(polygon(c.x, c.y, [(56, -108), (140, -92), (140, 92), (56, 108)]), p.GLASS, lift=-5, bevel=5, shine=1.0)
    for y in (-34, 34):
        c.paint(segment(c.x, c.y, 58, y, 140, y * 0.9, 5), p.PAINT_YELLOW, lift=8, bevel=3, grain=0.2)
    broken = c.rough(ellipse(c.x, c.y, 100, 62, 24, 20), 9, 9)
    c.paint(np.maximum(broken, np.abs(c.y - 66) - 26), p.INK, lift=-6)
    c.paint(circle(c.x, c.y, 24, -92, 13), p.HAZARD, lift=14, bevel=9, shine=0.8)
    c.scratches(40, p.STEEL, 0.4, 40, within=c.alpha)
    _rust(c, 0.85, 0.53, 56)
    c.grime(0.45, 100)
    c.finish(shadow=0.85, reach=11)


@sprite("stacks.gantry_stairs", 384, 192)
def gantry_stairs(c):
    """Steps of grating that climb to the right, between two handrails."""
    for y in (-78, 78):
        c.paint(box(c.x, c.y, 0, y, 364, 14, 2), p.STEEL_DARK, lift=16, bevel=4, grain=0.2, shine=0.3)
    for index in range(12):
        x = -165 + index * 30
        step = box(c.x, c.y, x, 0, 27, 144, 1)
        c.paint(step, p.STEEL, lift=4 + index * 1.6, bevel=2, grain=0.25, shine=0.4)
        c.paint(np.maximum(np.abs(c.y % 9 - 4.5) - 2.2, np.maximum(step + 4, x - 6 - c.x)), p.INK, lift=-3)
        c.shade(1.0 - np.clip(0.5 - step, 0, 1) * (0.42 - index * 0.036))
    for y in (-78, 78):
        c.paint(segment(c.x, c.y, -178, y, 178, y, 4.5), p.PAINT_YELLOW, lift=24, bevel=4, grain=0.3, shine=0.4)
        for x in (-172, -60, 60, 172):
            c.paint(circle(c.x, c.y, x, y, 7), p.PAINT_YELLOW, lift=6, bevel=4, grain=0.2)
    _rust(c, 0.8, 0.54, 28)
    c.grime(0.35, 60)
    c.finish(shadow=0.75, reach=8)


@sprite("stacks.market_awning", 512, 320)
def market_awning(c):
    """A sail and a lorry sheet, sewn together and roped to four poles."""
    for x, y in ((-240, -146), (240, -146), (-240, 146), (240, 146)):
        c.paint(segment(c.x, c.y, x * 0.88, y * 0.84, x, y, 2.4), p.LINEN, lift=8, bevel=2)
        c.paint(circle(c.x, c.y, x, y, 8), p.WOOD_DARK, lift=16, bevel=5, grain=0.3)
    sag = 14 * (1.0 - (c.x / 230) ** 2)
    sheet = c.rough(np.maximum(np.abs(c.x) - 222 - 10 * (c.y / 130) ** 2, np.abs(c.y) - 118 - (14 - sag)), 3, 30)
    c.paint(sheet, TARP, lift=26, bevel=9, grain=0.22, shine=0.15)
    cover = np.clip(0.5 - sheet, 0, 1)
    seam = c.x - 40 - c.y * 0.12
    c.tint(np.clip(seam, 0, 1) * cover, p.LINEN, 0.80)
    c.carve(np.maximum(np.abs(seam), sheet), 3, 0.5, 2.2)
    c.relief += cover * (smooth(1.0 - np.abs(c.y) / 130) * 16 + (c.noise(110, 2, stretch=0.45) - 0.5) * 22)
    u, v = turned(c.x + 110, c.y - 40, 9)
    patch = box(u, v, 0, 0, 80, 62, 2)
    c.paint(patch, p.CLOTH_BROWN, lift=2, bevel=2, grain=0.3)
    c.tint(np.clip(1.2 - np.abs(np.abs(patch + 5) - 0.5), 0, 1) * (np.floor((u + v) / 5) % 2), p.LINEN, 0.7)
    pool = c.rough(ellipse(c.x, c.y, 120, 26, 46, 26), 7, 22)
    c.shade(1.0 - np.clip(0.5 - pool, 0, 1) * 0.3)
    c.shine = np.maximum(c.shine, np.clip(0.5 - pool, 0, 1) * 0.9)
    c.grime(0.4, 90, p.DIRT)
    c.finish(shadow=0.85, reach=12)


@sprite("stacks.fish_crate", 128, 104)
def fish_crate(c):
    c.paint(box(c.x, c.y, 0, 0, 112, 84, 3), p.CLOTH_BLUE, lift=13, bevel=4, grain=0.2, shine=0.3)
    c.paint(box(c.x, c.y, 0, 0, 98, 70, 2), p.INK, lift=-9, bevel=3)
    for index, (x, y, angle) in enumerate(((-22, -18, 12), (18, -14, -168), (-14, 6, -9), (24, 12, 160), (-20, 24, 172),
                                           (14, -26, 4))):
        u, v = turned(c.x - x, c.y - y, angle)
        fish = np.minimum(ellipse(u, v, 0, 0, 24, 7.5), polygon(u, v, [(-20, 0), (-34, -8), (-30, 0), (-34, 8)]))
        c.paint(np.maximum(fish, box(c.x, c.y, 0, 0, 98, 70)), np.array(FISH) * (0.8 + index * 0.06), lift=6, bevel=6,
                grain=0.25, shine=0.9)
        c.paint(circle(u, v, 16, -2, 1.7), p.INK)
    for x in (-52, 52):
        c.carve(box(c.x, c.y, x, 0, 5, 26, 2), 3, 0.6, 2)
    c.grime(0.3, 24)
    c.finish(shadow=0.7, reach=5)


@sprite("stacks.fuel_hose", 384, 128)
def fuel_hose(c):
    """It snakes from a flange on the left to a nozzle on the right."""
    path = [(-172, 0), (-140, -4), (-108, -30), (-72, -40), (-40, -18), (-18, 16), (14, 38), (52, 30), (84, 4), (122, -8)]
    line = np.full(c.x.shape, 1e9)
    for (ax, ay), (bx, by) in zip(path, path[1:]):
        line = np.minimum(line, segment(c.x, c.y, ax, ay, bx, by, 11))
    c.paint(line, p.RUBBER, lift=17, bevel=11, grain=0.2, shine=0.5)
    rib = np.abs((c.x * 0.8 + c.y * 0.6 + 400) % 9 - 4.5) - 1.2
    c.shade(1.0 + np.clip(-rib, 0, 1) * np.clip(-line / 3, 0, 1) * 0.5)
    c.paint(box(c.x, c.y, -174, 0, 16, 46, 3), p.STEEL, lift=19, bevel=4, shine=0.7)
    c.paint(box(c.x, c.y, 128, -8, 26, 30, 3), p.STEEL, lift=20, bevel=5, shine=0.8)
    c.paint(segment(c.x, c.y, 138, -8, 180, -10, 8, 6), p.HAZARD, lift=16, bevel=6, grain=0.2, shine=0.5)
    c.paint(segment(c.x, c.y, 144, -2, 160, 16, 3), p.STEEL_DARK, lift=12, bevel=3, shine=0.6)
    spill = c.rough(ellipse(c.x, c.y, 172, 14, 14, 11), 4, 10)
    c.paint(np.maximum(spill, -line), p.INK, shine=0.9, cover=0.6)
    c.grime(0.35, 40)
    c.finish(shadow=0.65, reach=6)


@sprite("stacks.control_desk", 384, 128)
def control_desk(c):
    c.paint(box(c.x, c.y, 0, 0, 364, 108, 5), p.STEEL_DARK, lift=17, bevel=5, grain=0.15, shine=0.3)
    c.paint(box(c.x, c.y, 0, -30, 352, 38, 3), p.STEEL, lift=11, bevel=4, grain=0.15, shine=0.3)
    c.paint(box(c.x, c.y, 0, 18, 346, 48, 2), p.CLOTH_GREEN, lift=2, bevel=2, grain=0.2)
    for x in range(-150, 151, 50):
        c.paint(circle(c.x, c.y, x, -30, 13), p.INK, lift=3, bevel=2)
        c.paint(circle(c.x, c.y, x, -30, 10), p.PAINT, lift=-2, grain=0.12, shine=0.7)
        u, v = turned(c.x - x, c.y + 30, (x * 13) % 270)
        c.paint(segment(u, v, 0, 0, 7.5, 0, 1.1, 0.5), p.INK, lift=1)
    random = c.random()
    for x in range(-162, 163, 18):
        for y in (4, 20):
            kind = random.random_sample()
            if kind < 0.5:
                c.paint(circle(c.x, c.y, x, y, 4.4), (p.HAZARD, p.PAINT, p.STEEL)[int(kind * 6)], lift=4, bevel=3, shine=0.6)
            elif kind < 0.85:
                c.paint(segment(c.x, c.y, x, y + 4, x, y - 5, 1.9), p.STEEL, lift=6, bevel=2, shine=0.8)
    for x in (-60, 60):
        c.paint(box(c.x, c.y, x, 37, 60, 7, 2), p.INK, lift=1)
        c.paint(box(c.x, c.y, x + 14, 37, 9, 14, 2), p.STEEL, lift=6, bevel=2, shine=0.6)
    c.paint(np.abs(circle(c.x, c.y, 128, 24, 10)) - 3, p.LINO_DARK, lift=1, cover=0.6)
    c.grime(0.4, 50)
    c.finish(shadow=0.75, reach=7)


@sprite("stacks.rail_switch", 192, 128)
def rail_switch(c):
    """The lever that sets the points, with its lamp and its weight."""
    for y in (-34, 34):
        c.paint(c.rough(box(c.x, c.y, 0, y, 176, 28, 2), 1.4, 14), p.WOOD_DARK, lift=5, bevel=3, grain=0.4)
    c.paint(box(c.x, c.y, -20, 0, 84, 52, 4), p.STEEL_DARK, lift=13, bevel=5, grain=0.2, shine=0.3)
    c.paint(segment(c.x, c.y, -20, 0, 66, -18, 5, 4), p.STEEL, lift=15, bevel=4, grain=0.2, shine=0.6)
    c.paint(circle(c.x, c.y, 34, -11, 14), p.STEEL_DARK, lift=13, bevel=7, shine=0.4)
    c.paint(segment(c.x, c.y, 62, -17, 80, -21, 5.5), p.PAINT, lift=6, bevel=4, grain=0.25)
    c.paint(circle(c.x, c.y, -44, 0, 16), p.STEEL_DARK, lift=20, bevel=6, shine=0.4)
    for x, y, colour in ((-44, -13, p.HAZARD), (-44, 13, p.CAR_TEAL)):
        c.paint(circle(c.x, c.y, x, y, 5), colour, lift=4, bevel=4, shine=1.0)
    c.paint(segment(c.x, c.y, -20, 24, -20, 60, 4), p.RUST, lift=8, bevel=3, grain=0.2)
    _rust(c, 0.75, 0.55, 22)
    c.grime(0.4, 30)
    c.finish(shadow=0.7, reach=6)


@sprite("stacks.net_pile", 256, 256)
def net_pile(c):
    heap = c.rough(ellipse(c.x, c.y, 0, 4, 102, 92), 13, 46)
    c.paint(heap, np.array(NET) * 0.55, lift=26, bevel=60, grain=0.3)
    inside = np.clip(-heap / 3, 0, 1)
    fold = c.noise(54, 4)
    c.relief += fold * 26 * inside
    bend_x, bend_y = (c.noise(48, 3) - 0.5) * 70, (c.noise(44, 3) - 0.5) * 70
    for value in (c.x + c.y + bend_x, c.x - c.y + bend_y):
        cord = np.clip(1.9 - np.abs(value % 13 - 6.5), 0, 1) * inside
        c.tint(cord, NET, 0.95)
        c.relief += cord * 3
    c.shade(0.62 + fold * 0.8)
    rope = np.full(c.x.shape, 1e9)
    path = [(-92, 40), (-50, 70), (-4, 52), (30, 74), (78, 52), (98, 10)]
    for (ax, ay), (bx, by) in zip(path, path[1:]):
        rope = np.minimum(rope, segment(c.x, c.y, ax, ay, bx, by, 4.5))
    c.paint(rope, p.LINEN, lift=9, bevel=4, grain=0.3)
    for x, y in ((-92, 40), (-26, 62), (54, 64), (96, 14), (-34, -44), (36, -28), (4, -72)):
        c.paint(ellipse(c.x, c.y, x, y, 13, 10), p.HAZARD, lift=13, bevel=9, grain=0.25, shine=0.4)
        c.paint(circle(c.x, c.y, x, y, 2.4), p.INK, lift=-3)
    c.grime(0.35, 50, p.DIRT)
    c.finish(shadow=0.8, reach=9)
