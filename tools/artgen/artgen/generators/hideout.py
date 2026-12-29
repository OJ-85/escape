"""What the player builds and uses at home: traps, claim board, stove. Traps are 1 metre square."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import icon, sprite
from ..shapes import box, circle, ellipse, polygon, segment, turned

CORK = rgb("8a6a48")
SAC = rgb("979a52")


@icon("hideout.trap_spikes", spent=False)
@sprite("hideout.trap_spikes", 128, 128, spent=False)
@sprite("hideout.trap_spikes_spent", 128, 128, spent=True)
def trap_spikes(c, spent):
    """Boards with nails. Once spent, they are bent, broken and bloody."""
    for index, y in enumerate((-34, 0, 34)):
        x, along = turned(c.x, c.y - y, (4, -5, 6)[index] if spent else 0)
        board = c.rough(box(x, along, 0, 0, 108, 25, 2), 1.0, 8)
        c.paint(board, p.WOOD if index % 2 else p.WOOD_DARK, lift=7, bevel=3, grain=0.35)
        if spent:
            crack = np.abs(x - (18, -24, 6)[index] + (c.noise(9, 2) - 0.5) * 14) - 1.5
            c.paint(np.maximum(crack, board), p.INK, lift=-6)
        for at in range(-42, 43, 14):
            lean = (at * 7 + y) % 5 - 2 if spent else 0
            c.paint(circle(x, along, at, 0, 3.4), p.STEEL_DARK, lift=3, bevel=3)
            tip = segment(x, along, at, 0, at + (6 if spent else 3), lean * 3 - 7, 2.6, 0.5)
            c.paint(tip, p.STEEL, lift=12, bevel=2, shine=0.9)
    c.tint(smooth((c.noise(22, 4) - (0.44 if spent else 0.66)) * 6), p.BLOOD_DARK, 0.85)
    c.finish(outline=0.6, shadow=0.6, reach=4)


@icon("hideout.trap_jaws", spent=False)
@sprite("hideout.trap_jaws", 128, 128, spent=False)
@sprite("hideout.trap_jaws_spent", 128, 128, spent=True)
def trap_jaws(c, spent):
    for side in (-1, 1):
        c.paint(box(c.x, c.y, side * 48, 0, 26, 15, 3), p.STEEL_DARK, lift=6, bevel=3, grain=0.2, shine=0.4)
    if spent:
        for y in (-5, 5):
            c.paint(segment(c.x, c.y, -40, y, 40, y, 4.4), p.STEEL, lift=11, bevel=4, grain=0.25, shine=0.7)
            for x in range(-34, 35, 9):
                tooth = [(x - 4, y), (x + 4, y), (x, -y * 1.9)]
                c.paint(polygon(c.x, c.y, tooth if y < 0 else tooth[::-1]), p.STEEL, lift=11, bevel=3, shine=0.8)
        c.tint(smooth((c.noise(15, 4) - 0.42) * 6) * smooth(1.6 - np.abs(c.y) / 14), p.BLOOD_DARK, 0.9)
    else:
        ring = circle(c.x, c.y, 0, 0, 42)
        c.paint(circle(c.x, c.y, 0, 0, 17), p.RUST, lift=5, bevel=3, grain=0.3, shine=0.3)
        c.carve(circle(c.x, c.y, 0, 0, 11), 1.6, 0.35, 1.6)
        c.paint(box(c.x, c.y, 30, 0, 28, 6, 1), p.STEEL_DARK, lift=5, bevel=2, shine=0.5)
        c.paint(np.abs(ring) - 5, p.STEEL, lift=9, bevel=4.5, grain=0.25, shine=0.7)
        for index in range(18):
            x, y = turned(c.x, c.y, index * 20 + 10)
            c.paint(polygon(x, y, [(42, -5), (42, 5), (25, 0)]), p.STEEL, lift=11, bevel=3, shine=0.9)
    c.tint(smooth((c.noise(18, 4) - 0.55) * 6), p.RUST, 0.6)
    c.finish(outline=0.6, shadow=0.6, reach=4)


@icon("hideout.trap_shock")
@sprite("hideout.trap_shock", 128, 128)
def trap_shock(c):
    """A rubber mat with bare copper across it, on a car battery."""
    c.paint(box(c.x, c.y, -8, 0, 96, 104, 6), p.RUBBER, lift=4, bevel=3, grain=0.25)
    for y in range(-42, 43, 12):
        wire = c.rough(segment(c.x, c.y, -48, y, 32, y, 1.9), 0.8, 12)
        c.paint(wire, p.HAZARD, lift=4, bevel=1.9, shine=0.9)
    for x in (-50, 34):
        c.paint(box(c.x, c.y, x, 0, 6, 98, 1), p.STEEL, lift=6, bevel=2, shine=0.7)
    c.paint(box(c.x, c.y, 45, 22, 28, 44, 3), p.STEEL_DARK, lift=15, bevel=4, grain=0.15)
    c.paint(box(c.x, c.y, 45, 28, 20, 20, 1), p.PAINT_YELLOW, lift=1, grain=0.2)
    for y, colour in ((8, p.BRICK), (40, p.STEEL)):
        c.paint(circle(c.x, c.y, 45, y, 4), colour, lift=6, bevel=3, shine=0.8)
    c.paint(segment(c.x, c.y, 45, 8, 35, -20, 2.2), p.BRICK, lift=7, bevel=2)
    c.grime(0.3, 24)
    c.finish(outline=0.6, shadow=0.5, reach=4)


@icon("hideout.trap_fire", spent=False)
@sprite("hideout.trap_fire", 128, 128, spent=False)
@sprite("hideout.trap_fire_spent", 128, 128, spent=True)
def trap_fire(c, spent):
    """A petrol can on a tripwire between two stakes."""
    if spent:
        soot = smooth(1.25 - circle(c.x, c.y, 0, 0, 0) / 48 + (c.noise(18, 4) - 0.5) * 1.1)
        c.paint(50 - 100 * soot, p.INK, cover=0.8)
    for x, y in ((-50, 40), (50, -40)):
        c.paint(circle(c.x, c.y, x, y, 6), p.WOOD_DARK if spent else p.WOOD, lift=12, bevel=4, grain=0.3)
    if not spent:
        for ax, ay, bx, by in ((-50, 40, -10, 8), (10, -8, 50, -40)):
            c.paint(segment(c.x, c.y, ax, ay, bx, by, 1.1), p.STEEL, lift=6, bevel=1, shine=0.9)
        can = box(c.x, c.y, 0, 0, 40, 50, 6)
        c.paint(can, rgb("8f3b2a"), lift=16, bevel=7, grain=0.25, shine=0.4)
        for start, end in (((-12, -16), (12, 16)), ((12, -16), (-12, 16))):
            c.carve(segment(c.x, c.y, *start, *end, 0.8), 2.4, 0.3, 2.2)
        c.paint(circle(c.x, c.y, 12, -18, 5.4), p.INK, lift=7, bevel=4, shine=0.5)
        c.scratches(8, p.STEEL, 0.5, 10, within=np.clip(-can, 0, 1))
        c.grime(0.35, 20)
    else:
        for index in range(6):
            x, y = turned(c.x, c.y, index * 60 + 12)
            shard = polygon(x, y, [(10, -7), (27, -5), (32, 3), (16, 8)])
            c.paint(c.rough(shard, 1.4, 6), p.RUST, lift=5, bevel=2, grain=0.4, shine=0.3)
    c.finish(outline=0.55, shadow=0.4, reach=4)


@icon("hideout.uv_lamp")
def uv_lamp(c):
    c.paint(segment(c.x, c.y, 0, 46, 0, 8, 4), p.STEEL_DARK, lift=7, bevel=4, shine=0.5)
    for end in (-30, 30):
        c.paint(segment(c.x, c.y, 0, 34, end, 52, 3.4), p.STEEL_DARK, lift=6, bevel=3, shine=0.5)
    c.paint(box(c.x, c.y, 0, -16, 92, 46, 6), p.STEEL_DARK, lift=12, bevel=5, grain=0.12, shine=0.5)
    for y in (-27, -16, -5):
        c.paint(segment(c.x, c.y, -34, y, 34, y, 4), p.UV, lift=6, bevel=4, shine=1.0)
        c.tint(np.clip(1.6 - segment(c.x, c.y, -32, y, 32, y, 0) / 2, 0, 1), (0.94, 0.9, 1.0), 0.95)
    for x in (-20, 0, 20):
        c.paint(segment(c.x, c.y, x, -38, x, 6, 1.1), p.STEEL, lift=5, bevel=1, shine=0.7)
    c.finish(outline=0.5)


@sprite("hideout.board_free", 128, 128, claimed=False)
@sprite("hideout.board_claimed", 128, 128, claimed=True)
def claim_board(c, claimed):
    """A notice board. Whoever lives here pins up a map, notes and a lamp's worth of hope."""
    c.paint(box(c.x, c.y, 0, 0, 104, 78, 3), p.WOOD_DARK, lift=9, bevel=4, grain=0.35)
    c.paint(box(c.x, c.y, 0, 0, 90, 64, 1), CORK, lift=-3, grain=0.3)
    papers = [(-24, -8, 34, 40, -4), (18, 12, 26, 22, 7)] if claimed else [(-6, 6, 22, 18, 12)]
    if claimed:
        papers += [(22, -18, 22, 16, -8), (-22, 22, 20, 10, 3)]
    for x, y, w, h, angle in papers:
        u, v = turned(c.x - x, c.y - y, angle)
        sheet = c.rough(box(u, v, 0, 0, w, h), 0.4, 6)
        c.paint(sheet, p.PAINT, lift=2, bevel=1, grain=0.12)
        for line in range(-int(h / 2) + 5, int(h / 2) - 3, 4):
            c.tint(np.clip(1 - np.maximum(np.abs(v - line), np.abs(u) - w / 2 + 4), 0, 1), p.INK, 0.35)
        c.paint(circle(u, v, 0, -h / 2 + 3, 2.4), p.HAZARD, lift=4, bevel=2, shine=0.7)
    if claimed:
        for ax, ay, bx, by in ((-24, -24, 22, -23), (22, -23, 18, 4)):
            c.paint(segment(c.x, c.y, ax, ay, bx, by, 0.8), p.JACKET, lift=5, bevel=0.8)
    c.grime(0.3, 24)
    c.finish(outline=0.6, shadow=0.7, reach=4)


@sprite("escape.board", 192, 128)
def escape_board(c):
    """The plan of the whole state on one wall: the Line around it and five ways out."""
    c.paint(box(c.x, c.y, 0, 0, 172, 106, 4), p.WOOD_DARK, lift=10, bevel=4, grain=0.35)
    c.paint(box(c.x, c.y, 0, 0, 158, 92, 1), rgb("6e6a56"), lift=-3, grain=0.2)
    land = c.rough(ellipse(c.x, c.y, -4, 2, 58, 36), 6, 26)
    c.paint(land, p.PAINT, lift=1.5, bevel=1, grain=0.15)
    c.tint(np.clip(1.6 - np.abs(land + 5), 0, 1), p.BRICK, 0.9)
    river = np.abs(c.y - 6 + c.x * 0.22 + (c.noise(34, 2) - 0.5) * 22) - 1.6
    c.tint(np.clip(1 - np.maximum(river, land + 6), 0, 1), p.CLOTH_BLUE, 0.8)
    for x, y in ((-66, -30), (-62, 32), (4, -38), (66, -24), (64, 30)):
        thread = segment(c.x, c.y, -8, 4, x, y, 0.8)
        c.paint(thread, p.HAZARD, lift=5, bevel=0.8)
        u, v = turned(c.x - x, c.y - y, (x + y) % 17 - 8)
        c.paint(box(u, v, 0, 0, 24, 17), p.LINEN, lift=2.5, bevel=1, grain=0.15)
        for line in (-2, 2, 5):
            c.tint(np.clip(1 - np.maximum(np.abs(v - line), np.abs(u) - 8), 0, 1), p.INK, 0.4)
        c.paint(circle(u, v, 0, -6, 2.6), p.HAZARD, lift=4, bevel=2, shine=0.8)
    c.paint(circle(c.x, c.y, -8, 4, 3.6), p.JACKET, lift=6, bevel=3, shine=0.7)
    c.grime(0.3, 30)
    c.finish(outline=0.6, shadow=0.7, reach=4)


@sprite("crafting.stove", 128, 128)
def stove(c):
    """A camping stove on a crate, with a pot that has seen worse."""
    c.paint(box(c.x, c.y, 0, 0, 108, 100, 5), p.STEEL_DARK, lift=12, bevel=5, grain=0.2, shine=0.4)
    c.carve(box(c.x, c.y, 0, 0, 96, 88, 4), 1.6, 0.35, 1.6)
    c.paint(circle(c.x, c.y, -18, -8, 29), p.INK, lift=2, bevel=3)
    for index in range(3):
        x, y = turned(c.x + 18, c.y + 8, index * 60)
        c.paint(box(x, y, 0, 0, 62, 4, 1), p.STEEL, lift=6, bevel=2, shine=0.5)
    c.paint(circle(c.x, c.y, -18, -8, 23), p.STEEL, lift=10, bevel=4, grain=0.2, shine=0.7)
    c.paint(circle(c.x, c.y, -18, -8, 18.5), rgb("5a4028"), lift=-5, bevel=2, grain=0.2, shine=0.8)
    c.paint(segment(c.x, c.y, 4, -2, 34, 10, 3.4), p.STEEL_DARK, lift=8, bevel=3)
    c.paint(circle(c.x, c.y, 34, -30, 11), p.CLOTH_BLUE, lift=14, bevel=5, grain=0.15, shine=0.5)
    c.paint(circle(c.x, c.y, 34, -30, 4), p.STEEL, lift=4, bevel=2, shine=0.9)
    for x in (18, 36):
        c.paint(circle(c.x, c.y, x, 38, 5.4), p.INK, lift=5, bevel=3, shine=0.4)
    c.tint(smooth((c.noise(22, 4) - 0.56) * 6), p.RUST, 0.6)
    c.grime(0.35, 26)
    c.finish(outline=0.6, shadow=0.7, reach=4)


@sprite("items.crate", 128, 128)
@sprite("world.container_crate", 128, 128)
def crate(c):
    c.paint(box(c.x, c.y, 0, 0, 106, 106, 3), p.WOOD, lift=10, bevel=4, grain=0.3)
    for x in range(-39, 40, 26):
        c.carve(np.maximum(np.abs(c.x - x - 0.0) - 0.5, box(c.x, c.y, 0, 0, 104, 104)), 3, 0.5, 2)
    brace = box(*turned(c.x, c.y, 45), 0, 0, 132, 17)
    c.paint(np.maximum(brace, box(c.x, c.y, 0, 0, 84, 84)), p.WOOD, lift=5, bevel=2, grain=0.35)
    frame = np.maximum(box(c.x, c.y, 0, 0, 106, 106, 3), -box(c.x, c.y, 0, 0, 78, 78))
    c.paint(frame, p.WOOD_PALE, lift=6, bevel=3, grain=0.3)
    for x in (-46, 46):
        for y in (-46, 46):
            c.paint(circle(c.x, c.y, x, y, 3), p.STEEL_DARK, lift=3, bevel=2, shine=0.7)
    c.grime(0.45, 30)
    c.finish(outline=0.6, shadow=0.7, reach=4)


@sprite("infected.acid_glob", 64, 64)
def acid_glob(c):
    for x, y, radius in ((4, 0, 17), (-13, 5, 10), (-22, -3, 6), (11, -12, 6)):
        c.paint(c.rough(circle(c.x, c.y, x, y, radius), 1.4, 8), SAC, lift=radius * 0.8, bevel=radius, shine=1.0)
    c.tint(smooth(1.2 - circle(c.x, c.y, 6, -2, 0) / 13), rgb("d3d98a"), 0.8)
    c.finish(outline=0.4)
