"""Body parts of the special infected and the Nightjar. Each type has an outline of its own.

As in rigs.py, every part points right and its pivot is its joint in content/rigs.
"""

import numpy as np

from .. import palette as p
from ..bodies import leg, pale_arm, skin, spine, torn
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import box, circle, ellipse, polygon, segment

BLOATED = rgb("b0a67e")
SAC = rgb("646733")
SAC_BRIGHT = rgb("979a52")
BOIL = rgb("7f6f4c")
BOIL_BRIGHT = rgb("bcae7c")
CAVE = rgb("85887a")
HIDE = rgb("9b8f80")
NIGHT = rgb("50545f")
NIGHT_DARK = rgb("2b2d36")
FLESH = rgb("7a3a34")


def _sac(c, x, y, radius, colour=SAC, bright=SAC_BRIGHT):
    """A tight blister, wet and lit from inside."""
    blob = c.rough(ellipse(c.x, c.y, x, y, radius, radius * 0.92), 0.9, 9)
    c.paint(blob, colour, lift=radius * 0.8, bevel=radius, grain=0.12, shine=0.9)
    near = np.clip(1.0 - circle(c.x, c.y, x - radius * 0.15, y - radius * 0.15, 0) / radius, 0.0, 1.0)
    c.tint(near, bright, 0.9)
    c.tint(smooth(near * 3.0 - 1.9), p.LINEN, 0.4)
    vein = np.clip(1.0 - np.abs(c.noise(9, 3) - 0.5) * 22, 0.0, 1.0)
    c.tint(vein * np.clip(-blob / 2, 0, 1), FLESH, 0.45)


def _wound(c, x, y, rx, ry, depth=5):
    c.paint(c.rough(ellipse(c.x, c.y, x, y, rx, ry), 1.6, 7), p.BLOOD_DARK, lift=-depth, shine=0.6)


def _claws(c, x, length, reach, spread, colour, thick=2.5):
    """Fingers that fan out from the wrist at `length`."""
    for side in (-0.75, -0.25, 0.25, 0.75):
        tip = length + reach * (1.0 - abs(side) * 0.35)
        finger = segment(x, c.y, length - 1, side * spread * 0.5, tip, side * spread, thick, 0.8)
        c.paint(finger, colour, lift=3, bevel=2)


# --- Limbs


@sprite("infected.crawler_arm_upper", 56, 36, pivot=(14, 18), length=26, thick=9.0, cloth=p.WOOD_DARK)
@sprite("infected.shrieker_arm_upper", 56, 28, pivot=(14, 14), length=27, thick=5.4, cloth=None)
@sprite("infected.spitter_arm_upper", 56, 32, pivot=(14, 16), length=26, thick=7.2, cloth=p.GRASS)
def upper(c, length, thick, cloth):
    pale_arm(c, length, thick, thick * 0.8, cloth, False)
    c.finish(outline=0.7)


@sprite("infected.crawler_arm_lower", 76, 44, pivot=(14, 22), length=28, thick=7.6, claw=14, spread=17)
@sprite("infected.shrieker_arm_lower", 76, 36, pivot=(14, 18), length=30, thick=4.4, claw=15, spread=10)
@sprite("infected.spitter_arm_lower", 72, 40, pivot=(14, 20), length=28, thick=5.6, claw=10, spread=12)
def lower(c, length, thick, claw, spread):
    x = pale_arm(c, length, thick, thick * 0.8, None, True)
    _claws(c, x, length + 1, claw, spread, p.BONE_SHADE)
    c.tint(smooth((x - length * 0.8) / 16 + (c.noise(7, 3) - 0.5)), p.BLOOD_DARK, 0.8)
    c.finish(outline=0.7)


@sprite("infected.bloater_arm_upper", 72, 52, pivot=(16, 26), length=32, start=15, end=12, colour=BLOATED)
@sprite("infected.bloater_arm_lower", 84, 52, pivot=(16, 26), length=36, start=13, end=8, colour=BLOATED,
        hand=12, reach=1.7)
@sprite("infected.brute_arm_upper", 92, 72, pivot=(20, 36), length=42, start=20, end=22, colour=HIDE,
        plates=True)
@sprite("infected.brute_arm_lower", 124, 88, pivot=(20, 44), length=56, start=20, end=17, colour=HIDE,
        hand=23, plates=True)
def heavy_limb(c, length, start, end, colour, hand=0, reach=1.15, plates=False):
    x = c.x + c.width / 2 - (20 if plates else 16)
    if hand:
        c.paint(ellipse(x, c.y, length + 3, 0, hand, hand * 0.86), colour, lift=9, bevel=hand, grain=0.2)
        for y in (-0.7, -0.25, 0.2, 0.65):
            knuckle = segment(x, c.y, length + hand * 0.45, y * hand, length + hand * reach, y * hand * reach * 0.8,
                              hand * 0.2, hand * 0.12)
            c.paint(knuckle, np.array(colour) * 0.8, lift=4, bevel=3)
    limb = c.rough(segment(x, c.y, 0, 0, length, 0, start, end), 1.6, 12)
    skin(c, limb, start * 0.8, start, colour)
    if plates:
        for at in range(6, length - 6, 15):
            _plate(c, at - c.width / 2 + 20, 0, 9, start * 0.72)
    if hand:
        c.tint(smooth((x - length) / 16 + (c.noise(9, 3) - 0.5)), p.BLOOD_DARK, 0.7)
    c.finish(outline=0.75)


@sprite("infected.lurker_arm_upper", 72, 28, pivot=(14, 14), length=42, thick=5.6, colour=CAVE)
@sprite("infected.nightjar_arm_upper", 68, 32, pivot=(14, 16), length=38, thick=7.4, colour=NIGHT)
@sprite("infected.lurker_leg_upper", 60, 28, pivot=(14, 14), length=32, thick=6.0, colour=CAVE)
@sprite("infected.nightjar_leg_upper", 60, 36, pivot=(14, 18), length=30, thick=9.0, colour=NIGHT)
def lean_upper(c, length, thick, colour):
    x = c.x + c.width / 2 - 14
    limb = c.rough(segment(x, c.y, 0, 0, length, 0, thick, thick * 0.62), 0.7, 9)
    skin(c, limb, 6, thick, colour)
    c.paint(ellipse(x, c.y, length, 0, thick * 0.8, thick * 0.7), np.array(colour) * 1.15, lift=3, bevel=3)
    c.finish(outline=0.75)


@sprite("infected.lurker_arm_lower", 92, 40, pivot=(14, 20), length=44, thick=4.2, claw=21, colour=CAVE)
@sprite("infected.nightjar_arm_lower", 104, 48, pivot=(14, 24), length=42, thick=5.4, claw=34, colour=NIGHT)
@sprite("infected.lurker_leg_lower", 76, 36, pivot=(14, 18), length=34, thick=4.4, claw=15, colour=CAVE)
@sprite("infected.nightjar_leg_lower", 76, 40, pivot=(14, 20), length=32, thick=5.6, claw=16, colour=NIGHT)
def lean_lower(c, length, thick, claw, colour):
    x = c.x + c.width / 2 - 14
    limb = c.rough(segment(x, c.y, 0, 0, length, 0, thick, thick * 0.7), 0.6, 9)
    skin(c, limb, 5, thick, colour)
    _claws(c, x, length, claw, claw * 0.62, p.INK if colour is NIGHT else p.BONE_SHADE, thick * 0.55)
    c.tint(smooth((x - length - claw * 0.5) / 10), p.BLOOD_DARK, 0.6)
    c.finish(outline=0.75)


@sprite("infected.crawler_leg", 72, 36, pivot=(14, 18))
def crawler_leg(c):
    """Only one is left, and it is dragged. The bone shows below the knee."""
    x = c.x + c.width / 2 - 14
    c.paint(segment(x, c.y, 22, 1, 46, 3, 2.6), p.BONE, lift=4, bevel=2)
    c.paint(ellipse(x, c.y, 50, 4, 6, 4.5), p.BONE_SHADE, lift=4, bevel=4)
    torn(c, c.rough(segment(x, c.y, 0, 0, 24, 0, 11, 8), 2.4, 8), p.DENIM, 0.1)
    _wound(c, 24 + 14 - 36, 1, 6, 5, 2)
    c.finish(outline=0.7)


@sprite("infected.bloater_leg", 76, 44, pivot=(16, 22), trouser=p.DENIM, wide=15)
@sprite("infected.brute_leg", 104, 60, pivot=(20, 30), trouser=p.STEEL_DARK, wide=21)
def heavy_leg(c, trouser, wide):
    x = c.x + c.width / 2 - (16 if wide < 20 else 20)
    c.paint(ellipse(x, c.y, wide * 2.3, 0, wide * 0.95, wide * 0.7), p.BONE_SHADE, lift=5, bevel=8, grain=0.2)
    c.paint(c.rough(segment(x, c.y, 0, 0, wide * 1.6, 0, wide, wide * 0.82), 2, 9), trouser, lift=9,
            bevel=wide, grain=0.3)
    c.tint(smooth((c.noise(14, 4) - 0.58) * 6), p.BLOOD_DARK, 0.6)
    c.finish(outline=0.7)


@sprite("infected.shrieker_leg", 64, 28, pivot=(14, 14), trouser=p.LINEN)
@sprite("infected.spitter_leg", 64, 32, pivot=(14, 16), trouser=p.GRASS)
def thin_leg(c, trouser):
    leg(c, trouser, p.BONE_SHADE, 1.6)
    c.tint(smooth((c.noise(12, 4) - 0.6) * 6), p.BLOOD_DARK, 0.6)
    c.finish(outline=0.65)


# --- Crawler: half a body that pulls itself along


@sprite("infected.crawler_torso", 144, 104, pivot=(84, 52))
def crawler_torso(c):
    x = c.x - 12
    # What trails behind the torn waist.
    for y, end in ((-7, -66), (3, -76), (10, -58)):
        gut = c.rough(segment(x, c.y, -28, y * 0.6, end, y * 1.5, 4.2, 2.0), 1.6, 9)
        c.paint(gut, FLESH, lift=4, bevel=3, grain=0.2, shine=0.8)
    body = polygon(x, c.y, [(-34, -13), (-14, -26), (8, -39), (22, -30), (28, 0), (22, 30), (8, 39),
                            (-14, 25), (-32, 14)])
    body = c.rough(body - 2, 2.6, 11)
    skin(c, body, 14, 22)
    spine(c, -30 + 12, 24 + 12, 6)
    torn(c, np.maximum(body, -(x + 14)), p.WOOD_DARK, 0.42)
    waist = smooth((-16 - x) / 16 + (c.noise(9, 4) - 0.5) * 1.3)
    c.tint(waist, p.BLOOD_DARK, 0.95)
    c.tint(smooth((c.noise(16, 4) - 0.62) * 8), p.BLOOD, 0.8)
    c.finish(outline=0.75)


@sprite("infected.crawler_head", 60, 56)
def crawler_head(c):
    skull = c.rough(ellipse(c.x, c.y, -2, 0, 18, 16), 1.6, 11)
    skin(c, skull, 15, 16)
    c.paint(segment(c.x, c.y, 10, 0, 19, 2, 9, 6.5), p.BONE_SHADE, lift=3, bevel=4)
    c.paint(ellipse(c.x, c.y, 17, 2, 6.5, 6), p.BLOOD_DARK, lift=-6)
    for y in (-7, 7):
        c.paint(ellipse(c.x, c.y, 8, y, 4.2, 3.2), p.INK, lift=-5)
    _wound(c, -9, -6, 7, 5, 3)
    for y in (-10, 1, 7, 11):
        c.paint(segment(c.x, c.y, -6, y, -23, y * 1.3, 2.4, 0.6), p.WOOD_DARK, cover=0.85)
    c.finish(outline=0.75)


# --- Shrieker: starved, white, and all throat


@sprite("infected.shrieker_torso", 80, 84)
def shrieker_torso(c):
    body = polygon(c.x, c.y, [(-32, -8), (-16, -13), (2, -23), (18, -25), (27, -12), (30, 0), (27, 12),
                              (18, 25), (2, 23), (-16, 13), (-32, 8)])
    body = c.rough(body - 1, 1.4, 10)
    skin(c, body, 15, 18)
    for x in range(-20, 24, 8):
        for side in (-1, 1):
            rib = segment(c.x, c.y, x, side * 5, x - 5, side * 24, 1.6, 0.8)
            c.carve(np.maximum(rib, body + 3), 2.5, 0.45, 2.2)
    # Quills along the back.
    for x in range(-28, 18, 7):
        for side in (-1, 1):
            c.paint(segment(c.x, c.y, x + 5, side * 2, x - 9, side * 7, 1.9, 0.5), p.BONE, lift=6, bevel=2)
    torn(c, np.maximum(body, c.x + 14), p.LINEN, 0.35)
    c.tint(smooth((c.noise(14, 4) - 0.64) * 8), p.BLOOD, 0.8)
    c.finish(outline=0.7)


@sprite("infected.shrieker_head", 84, 72, pivot=(32, 36))
def shrieker_head(c):
    """The jaw has split in two and stands open around a swollen throat."""
    x = c.x + 10
    c.paint(c.rough(ellipse(x, c.y, 6, 0, 17, 17), 1, 9), FLESH, lift=9, bevel=13, grain=0.2, shine=0.8)
    for side in (-1, 1):
        half = polygon(x, c.y, [(-2, side * 9), (14, side * 19), (31, side * 17), (39, side * 9),
                                (28, side * 11), (14, side * 10)][::side])
        skin(c, c.rough(half - 2, 0.8, 8), 8, 6)
        for at in (18, 24, 30):
            c.paint(segment(x, c.y, at, side * 10.5, at + 1, side * 5, 1.5, 0.5), p.BONE, lift=3, bevel=1)
    c.paint(ellipse(x, c.y, 17, 0, 9, 6.5), p.BLOOD_DARK, lift=-8)
    c.paint(ellipse(x, c.y, 18, 0, 5, 3.4), p.INK, lift=-3)
    skin(c, c.rough(ellipse(x, c.y, -9, 0, 14, 12.5), 0.9, 9), 12, 13)
    for y in (-6, 6):
        c.paint(ellipse(x, c.y, 0, y, 3.4, 2.4), p.INK, lift=-4)
    c.finish(outline=0.75)


# --- Bloater: a skin full of gas


@sprite("infected.bloater_torso", 152, 160)
def bloater_torso(c):
    body = c.rough(ellipse(c.x, c.y, -2, 0, 56, 64), 3.5, 26)
    skin(c, body, 30, 52, BLOATED)
    torn(c, np.maximum(body, 26 - np.abs(c.y + c.x * 0.25)), p.CLOTH_BROWN, 0.40, 18)
    # The skin has split where it was stretched too far.
    for ax, ay, bx, by in ((-38, -18, -10, -30), (-30, 24, 4, 34), (6, -46, 26, -30)):
        split = c.rough(segment(c.x, c.y, ax, ay, bx, by, 1.4, 1.0), 1.6, 7)
        c.paint(split, FLESH, lift=-4, shine=0.7)
    for x, y, radius in ((-20, 4, 17), (6, -18, 14), (12, 18, 15), (-34, -22, 9), (-24, 34, 10),
                         (28, 2, 9), (-8, 42, 7), (2, -44, 8), (30, -26, 6)):
        _sac(c, x, y, radius, BOIL, BOIL_BRIGHT)
    c.grime(0.25, 30)
    c.finish(outline=0.75)


@sprite("infected.bloater_head", 64, 60)
def bloater_head(c):
    c.paint(c.rough(ellipse(c.x, c.y, -8, 0, 18, 21), 1.6, 12), BLOATED, lift=8, bevel=14, grain=0.2)
    skin(c, c.rough(ellipse(c.x, c.y, 2, 0, 18, 16.5), 1.4, 11), 13, 16, BLOATED)
    for y in (-7, 7):
        c.paint(ellipse(c.x, c.y, 13, y, 4, 2.6), p.INK, lift=-4)
    c.paint(ellipse(c.x, c.y, 19, 0, 3.6, 6.4), p.BLOOD_DARK, lift=-4)
    _sac(c, -4, -8, 6, BOIL, BOIL_BRIGHT)
    for y in (-3, 4, 9):
        c.paint(segment(c.x, c.y, -2, y, -17, y * 1.4, 2, 0.6), p.INK, cover=0.7)
    c.finish(outline=0.75)


# --- Lurker: a pale spider of a man, blind


@sprite("infected.lurker_torso", 120, 64)
def lurker_torso(c):
    body = polygon(c.x, c.y, [(-48, -9), (-34, -17), (-8, -13), (14, -22), (34, -16), (42, 0), (34, 16),
                              (14, 22), (-8, 13), (-34, 17), (-48, 9)])
    body = c.rough(body - 1, 1.2, 9)
    skin(c, body, 13, 15, CAVE)
    for x in range(-42, 38, 9):
        ridge = polygon(c.x, c.y, [(x - 8, 0), (x + 3, -5.5), (x + 6, 0), (x + 3, 5.5)])
        c.paint(ridge, p.BONE_SHADE, lift=7, bevel=4)
        for side in (-1, 1):
            c.carve(np.maximum(segment(c.x, c.y, x, side * 6, x - 6, side * 20, 0.8), body + 2), 2, 0.4, 2)
    c.finish(outline=0.75)


@sprite("infected.lurker_head", 64, 48)
def lurker_head(c):
    skin(c, c.rough(ellipse(c.x, c.y, -4, 0, 21, 13), 0.9, 10), 13, 13, CAVE)
    # Skin has grown over the eyes. The mouth goes almost all the way round.
    for y in (-7, 7):
        c.carve(ellipse(c.x, c.y, 4, y, 4.5, 2.6), 2, 0.35, 2)
    for side in (-1, 1):
        c.paint(segment(c.x, c.y, 18, 0, 2, side * 13, 2.6, 1.0), p.BLOOD_DARK, lift=-4)
        for at in (0.15, 0.4, 0.65):
            tx, ty = 18 - 16 * at, side * 13 * at
            c.paint(segment(c.x, c.y, tx, ty, tx + 5, ty + side * 1.5, 1.2, 0.4), p.BONE, lift=3, bevel=1)
    c.carve(segment(c.x, c.y, -22, 0, 8, 0, 0.6), 2, 0.4, 2)
    c.finish(outline=0.75)


# --- Spitter: bent under the sacs on its neck


@sprite("infected.spitter_torso", 104, 120)
def spitter_torso(c):
    body = polygon(c.x, c.y, [(-34, -20), (-18, -38), (6, -40), (20, -22), (24, 0), (20, 22), (6, 40),
                              (-18, 36), (-34, 18)])
    body = c.rough(body - 2, 2.4, 12)
    skin(c, body, 16, 22, rgb("bcb894"))
    torn(c, body, p.GRASS, 0.42)
    for x, y, radius in ((-14, 2, 13), (8, -20, 12), (3, 22, 10), (-19, -21, 6), (18, 3, 8)):
        _sac(c, x, y, radius)
    c.tint(smooth((c.noise(16, 4) - 0.62) * 8), SAC_BRIGHT, 0.5)
    c.finish(outline=0.75)


@sprite("infected.spitter_head", 84, 52, pivot=(30, 26))
def spitter_head(c):
    """A long neck with a mouth like a funnel, burnt by its own spit."""
    x = c.x + 12
    skin(c, c.rough(ellipse(x, c.y, -2, 0, 19, 14), 1.2, 10), 14, 14, rgb("bcb894"))
    funnel = polygon(x, c.y, [(10, -8), (30, -11), (37, -7), (37, 7), (30, 11), (10, 8)])
    c.paint(c.rough(funnel, 1.2, 7), FLESH, lift=7, bevel=7, grain=0.2, shine=0.7)
    c.paint(ellipse(x, c.y, 33, 0, 6, 7.5), p.BLOOD_DARK, lift=-7)
    c.paint(ellipse(x, c.y, 34, 0, 3.4, 4.6), SAC_BRIGHT, shine=1.0)
    for y in (-7.5, 7.5):
        c.paint(ellipse(x, c.y, 6, y, 4, 2.6), p.INK, lift=-5)
    for y in (-12, 12):
        _sac(c, -8 - 12, y, 7)
    c.finish(outline=0.75)


# --- Brute: a wall of bone and meat


def _plate(c, x, y, rx, ry):
    plate = c.rough(ellipse(c.x, c.y, x, y, rx, ry), 1.6, 9)
    c.paint(plate, p.BONE_SHADE, lift=11, bevel=8, grain=0.3)
    c.carve(plate + 4, 2.0, 0.3, 1.6)
    crack = np.clip(1.0 - np.abs(c.noise(15, 3) - 0.5) * 40, 0, 1) * np.clip(-plate / 2, 0, 1)
    c.tint(crack, p.INK, 0.7)


@sprite("infected.brute_torso", 164, 216)
def brute_torso(c):
    body = polygon(c.x, c.y, [(-50, -44), (-24, -84), (16, -86), (38, -44), (44, 0), (38, 44), (16, 86),
                              (-24, 82), (-50, 40)])
    body = c.rough(body - 6, 4, 20)
    skin(c, body, 28, 42, HIDE)
    torn(c, np.maximum(body, np.abs(c.y) - 46), p.STEEL_DARK, 0.45, 20)
    for x, y, rx, ry in ((-34, 0, 18, 26), (-6, 0, 20, 21), (-26, -42, 20, 19), (-26, 42, 20, 19),
                         (2, -64, 25, 20), (2, 64, 25, 20), (12, -36, 17, 16), (12, 36, 17, 16)):
        _plate(c, x, y, rx, ry)
    c.tint(smooth((c.noise(26, 4) - 0.60) * 8), p.BLOOD_DARK, 0.8)
    c.finish(outline=0.75)


@sprite("infected.brute_head", 76, 72)
def brute_head(c):
    skin(c, c.rough(ellipse(c.x, c.y, 0, 0, 26, 24), 1.6, 12), 18, 22, HIDE)
    _plate(c, -8, 0, 20, 22)
    # A jaw like a shovel with two broken tusks.
    c.paint(box(c.x, c.y, 23, 0, 13, 30, 5), p.BONE_SHADE, lift=6, bevel=5, grain=0.25)
    for side in (-1, 1):
        c.paint(ellipse(c.x, c.y, 13, side * 9, 4.4, 3.2), p.INK, lift=-6)
        c.paint(segment(c.x, c.y, 24, side * 11, 34, side * 8, 3, 1), p.BONE, lift=5, bevel=2)
    c.paint(ellipse(c.x, c.y, 25, 0, 3, 8), p.BLOOD_DARK, lift=-4)
    c.finish(outline=0.75)


# --- Nightjar: built for roofs and darkness


@sprite("infected.nightjar_torso", 128, 112)
def nightjar_torso(c):
    # A torn membrane between arm and flank, which folds like a wing.
    for side in (-1, 1):
        sail = polygon(c.x, c.y, [(26, side * 20), (4, side * 47), (-10, side * 34), (-26, side * 40),
                                  (-32, side * 22), (-48, side * 18), (-44, 0)][::side])
        c.paint(c.rough(sail, 2.4, 9), NIGHT_DARK, lift=3, bevel=5, grain=0.35)
        for tip in ((4, 47), (-26, 40), (-48, 18)):
            rib = segment(c.x, c.y, 18, side * 14, tip[0], side * tip[1], 1.6, 0.7)
            c.paint(np.maximum(rib, sail), NIGHT, lift=3, bevel=2)
    body = polygon(c.x, c.y, [(-50, -7), (-30, -14), (6, -20), (28, -23), (40, -10), (40, 10), (28, 23),
                              (6, 20), (-30, 14), (-50, 7)])
    body = c.rough(body - 1, 1.4, 10)
    skin(c, body, 16, 18, NIGHT)
    for x in range(-42, 34, 11):
        c.paint(polygon(c.x, c.y, [(x - 9, 0), (x + 4, -4.5), (x + 4, 4.5)]), p.BONE_SHADE, lift=8, bevel=4)
    c.finish(outline=0.7)


@sprite("infected.nightjar_head", 76, 72, pivot=(30, 36))
def nightjar_head(c):
    """Flat and wide, with a mouth from ear to ear and eyes that throw light back."""
    x = c.x + 8
    for side in (-1, 1):
        ear = polygon(x, c.y, [(6, side * 13), (-8, side * 21), (-34, side * 23), (-20, side * 14), (-10, side * 7)][::side])
        c.paint(ear, NIGHT_DARK, lift=5, bevel=5, grain=0.2)
    jaw = polygon(x, c.y, [(-14, -13), (6, -20), (22, -15), (31, 0), (22, 15), (6, 20), (-14, 13)])
    skin(c, c.rough(jaw, 1, 9), 13, 15, NIGHT)
    for side in (-1, 1):
        c.paint(segment(x, c.y, 29, 0, 8, side * 18, 2.0, 1.2), p.INK, lift=-4)
        c.paint(ellipse(x, c.y, 11, side * 9, 4.8, 3.6), p.INK, lift=-2)
        c.paint(ellipse(x, c.y, 12, side * 9, 2.9, 2.4), rgb("dfe3c4"), lift=4, bevel=3, shine=1.0)
        c.paint(ellipse(x, c.y, 13, side * 9, 1.9, 0.7), p.INK)
    c.finish(outline=0.7)
