"""Body parts of the cut-out rigs. Every part points right, and its pivot is its joint.

The joints here belong to the rig definitions in content/rigs. Move both together.
"""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..registry import sprite
from ..shapes import box, circle, ellipse, polygon, segment


# --- The player: a utility lineworker in a hard hat, the only warm figure in the game


@sprite("player.torso", 80, 112)
def player_torso(c):
    body = polygon(
        c.x, c.y, [(-12, -26), (0, -36), (8, -34), (12, -16), (13, 16), (8, 34), (0, 36), (-12, 26)]
    )
    body = body - 12
    c.paint(body, p.JACKET, lift=18, bevel=24, grain=0.22)
    c.relief += (c.noise(14, 3) - 0.5) * 5 * np.clip(-body / 6, 0, 1)
    # Harness straps with reflective tape.
    for y in (-23, 23):
        strap = np.maximum(np.abs(c.y - y) - 5, body - 1)
        c.paint(strap, p.JACKET_DARK, lift=2, bevel=2)
        c.paint(np.maximum(np.abs(c.y - y) - 1.8, body - 1), p.REFLECTOR, shine=1.0)
    c.paint(ellipse(c.x, c.y, 2, 0, 15, 14), p.JACKET_DARK, lift=4, bevel=7, grain=0.2)
    c.grime(0.35, 20)
    c.finish(outline=0.7)


@sprite("player.head", 64, 64)
def player_head(c):
    c.paint(ellipse(c.x, c.y, 9, 0, 16, 15), p.HELMET, lift=3, bevel=4, grain=0.15, shine=0.4)
    c.paint(circle(c.x, c.y, -2, 0, 18.5), p.HELMET, lift=15, bevel=18, grain=0.12, shine=0.5)
    c.paint(segment(c.x, c.y, -17, 0, 11, 0, 3.4), np.array(p.HELMET) * 1.12, lift=3, bevel=3, shine=0.5)
    for y in (-9, 9):
        c.carve(segment(c.x, c.y, -13, y, 8, y * 0.9, 0.4), 1.5, 0.3, 2)
    c.paint(box(c.x, c.y, 18, 0, 8, 9, 2), p.STEEL_DARK, lift=5, bevel=3, shine=0.8)
    c.scratches(9, p.STEEL_DARK, 0.5, 9, within=c.alpha)
    c.grime(0.3, 14)
    c.finish(outline=0.7)


@sprite("player.pack", 48, 80, pivot=(40, 40))
def player_pack(c):
    c.paint(box(c.x, c.y, 0, 0, 34, 58, 9), p.CLOTH_GREEN, lift=20, bevel=13, grain=0.25)
    c.paint(box(c.x, c.y, -9, 0, 15, 40, 5), np.array(p.CLOTH_GREEN) * 0.86, lift=5, bevel=5, grain=0.2)
    coil = np.abs(np.sqrt((c.x - 2) ** 2 + (c.y - 14) ** 2) - 9) - 3
    c.paint(coil, p.WOOD_PALE, lift=5, bevel=3, grain=0.3)
    c.grime(0.35, 18)
    c.finish(outline=0.65)


def _arm(c, length, start, end, colour, **options):
    """A limb from the pivot at x = 10 to the right."""
    x = c.x + c.width / 2 - 14
    limb = c.rough(segment(x, c.y, 0, 0, length, 0, start, end), options.get("rough", 0.8), 8)
    c.paint(limb, colour, lift=9, bevel=start, grain=0.25)
    return x


@sprite("player.arm_upper", 56, 32, pivot=(14, 16))
def player_arm_upper(c):
    _arm(c, 26, 10.5, 9, p.JACKET)
    c.grime(0.3, 14)
    c.finish(outline=0.65)


@sprite("player.arm_lower", 60, 32, pivot=(14, 16))
def player_arm_lower(c):
    x = _arm(c, 21, 9, 7.5, p.JACKET)
    c.paint(np.abs(x - 15) - 2.4 + np.where(c.alpha > 0.9, 0, 99), p.REFLECTOR, shine=1.0)
    c.paint(ellipse(x, c.y, 28, 0, 9.5, 8), p.LEATHER, lift=4, bevel=7, grain=0.25)
    c.paint(segment(x, c.y, 27, -5, 34, -7, 3), p.LEATHER, lift=2, bevel=3)
    c.finish(outline=0.65)


def _leg(c, trouser, boot, rough=0.6):
    """Seen from above a leg is mostly a boot below a trouser."""
    x = c.x + c.width / 2 - 14
    c.paint(segment(x, c.y, 20, 0, 34, 0, 8.5, 7.5), boot, lift=5, bevel=7, grain=0.25)
    limb = c.rough(segment(x, c.y, 0, 0, 20, 0, 11.5, 10), rough, 7)
    c.paint(limb, trouser, lift=8, bevel=11, grain=0.25)
    return x


@sprite("player.leg", 64, 32, pivot=(14, 16))
def player_leg(c):
    _leg(c, p.DENIM, p.LEATHER)
    c.finish(outline=0.6)


# --- The Pale


def _skin(c, distance, lift, bevel, colour=p.BONE):
    """Bloodless skin with bruises and dark veins."""
    c.paint(distance, colour, lift=lift, bevel=bevel, grain=0.14, shine=0.25)
    inside = np.clip(-distance / 2, 0.0, 1.0)
    c.tint(smooth((c.noise(13, 4) - 0.56) * 6) * inside, p.BRUISE, 0.55)
    vein = np.clip(1.0 - np.abs(c.noise(17, 3) - 0.5) * 26, 0.0, 1.0)
    c.tint(vein * inside, p.BRUISE, 0.5)


def _torn(c, distance, colour, holes: float, seed_cell: float = 13):
    """Cloth over what is already painted, with holes that show it."""
    hole = (c.noise(seed_cell, 4) - (1.0 - holes)) * 26
    cloth = np.maximum(distance, hole)
    c.paint(cloth, colour, lift=2.5, bevel=3, grain=0.3)
    c.relief += (c.noise(9, 3) - 0.5) * 3 * np.clip(-cloth / 3, 0, 1)
    c.tint(np.clip(1.0 - np.abs(hole) / 3, 0, 1) * np.clip(-distance, 0, 1), p.INK, 0.6)


def _spine(c, start, end, step=7):
    for x in range(start, end, step):
        c.paint(ellipse(c.x, c.y, x, 0, 2.7, 4.2), p.BONE, lift=4, bevel=3)
        for y in (-1, 1):
            rib = segment(c.x, c.y, x, y * 6, x - 4, y * 21, 1.1, 0.5)
            c.tint(np.clip(1.4 - rib, 0, 1), p.BRUISE, 0.5)


@sprite("infected.husk_torso", 80, 112)
def husk_torso(c):
    body = polygon(
        c.x, c.y, [(-24, -26), (-12, -42), (8, -40), (18, -18), (20, 16), (9, 43), (-12, 38), (-24, 22)]
    )
    body = c.rough(body - 2, 2.5, 12)
    _skin(c, body, 16, 24)
    _spine(c, -24, 14)
    _torn(c, body, p.CLOTH_BLUE, 0.52)
    c.tint(smooth((c.noise(20, 4) - 0.58) * 7), p.BLOOD_DARK, 0.85)
    c.finish(outline=0.75)


@sprite("infected.husk_head", 56, 56)
def husk_head(c):
    skull = c.rough(ellipse(c.x, c.y, 0, 0, 18.5, 15.5), 1.3, 12)
    _skin(c, skull, 15, 17)
    hair = np.maximum(skull + 1, -(c.noise(9, 4) - 0.60) * 34 + (c.x - 2) * 0.35)
    c.paint(hair, p.INK, cover=0.85)
    for y in (-6.5, 6.5):
        c.paint(ellipse(c.x, c.y, 12, y, 4.6, 3.2), p.INK, lift=-5)
    c.paint(ellipse(c.x, c.y, 18, 0, 3.4, 5.5), p.BLOOD_DARK, lift=-3)
    c.finish(outline=0.75)


def _pale_arm(c, length, start, end, sleeve, bloody):
    x = c.x + c.width / 2 - 14
    limb = c.rough(segment(x, c.y, 0, 0, length, 0, start, end), 1.0, 8)
    _skin(c, limb, 7, start)
    if sleeve is not None:
        _torn(c, np.maximum(limb - 1.5, x - length * 0.62), sleeve, 0.42, 9)
    if bloody:
        c.tint(smooth((x - length * 0.55) / 12 + (c.noise(8, 3) - 0.5) * 1.6), p.BLOOD_DARK, 0.8)
    return x


@sprite("infected.husk_arm_upper", 56, 32, pivot=(14, 16), length=26, thick=8.0, cloth=p.CLOTH_BLUE)
@sprite("infected.sprinter_arm_upper", 60, 32, pivot=(14, 16), length=30, thick=6.8, cloth=p.CLOTH_GREEN)
def pale_arm_upper(c, length, thick, cloth):
    _pale_arm(c, length, thick, thick * 0.78, cloth, False)
    c.finish(outline=0.7)


@sprite("infected.husk_arm_lower", 72, 40, pivot=(14, 20), length=28, thick=6.2, claw=9)
@sprite("infected.sprinter_arm_lower", 80, 40, pivot=(14, 20), length=33, thick=5.4, claw=13)
def pale_arm_lower(c, length, thick, claw):
    x = _pale_arm(c, length, thick, thick * 0.8, None, True)
    for spread in (-0.75, -0.25, 0.25, 0.75):
        tip = length + 5 + claw * (1.0 - abs(spread) * 0.35)
        finger = segment(x, c.y, length + 1, spread * 6, tip, spread * 13, 2.5, 0.9)
        c.paint(finger, p.BONE_SHADE, lift=3, bevel=2)
        c.tint(np.clip(1 - finger, 0, 1) * smooth((x - length) / 12), p.BLOOD_DARK, 0.85)
    c.finish(outline=0.7)


@sprite("infected.husk_leg", 64, 32, pivot=(14, 16), trouser=p.WOOD_DARK, boot=p.INK)
@sprite("infected.sprinter_leg", 64, 32, pivot=(14, 16), trouser=p.STEEL_DARK, boot=p.BONE_SHADE)
def pale_leg(c, trouser, boot):
    _leg(c, trouser, boot, 1.8)
    c.tint(smooth((c.noise(12, 4) - 0.6) * 6), p.BLOOD_DARK, 0.6)
    c.finish(outline=0.65)


@sprite("infected.sprinter_torso", 88, 96)
def sprinter_torso(c):
    """Narrow and stretched forward, in what is left of a running top."""
    body = polygon(
        c.x, c.y, [(-36, -9), (-18, -19), (10, -26), (26, -18), (32, 0), (26, 19), (10, 25), (-18, 18), (-36, 9)]
    )
    body = c.rough(body - 1, 1.8, 11)
    _skin(c, body, 16, 22)
    _spine(c, -32, 22, 6)
    _torn(c, np.maximum(body, np.abs(c.y) * -1.0 + 5), p.CLOTH_GREEN, 0.40)
    c.tint(smooth((c.noise(16, 4) - 0.60) * 8), p.BLOOD, 0.85)
    c.finish(outline=0.75)


@sprite("infected.sprinter_head", 60, 48)
def sprinter_head(c):
    skull = c.rough(ellipse(c.x, c.y, -1, 0, 18, 12.5), 1.0, 10)
    _skin(c, skull, 14, 14)
    # A jaw that has opened too far.
    c.paint(segment(c.x, c.y, 10, 0, 21, 0, 7.5, 5.5), p.BONE_SHADE, lift=3, bevel=4)
    c.paint(ellipse(c.x, c.y, 17, 0, 6.5, 4.6), p.BLOOD_DARK, lift=-6)
    for y in (-5.5, 5.5):
        c.paint(ellipse(c.x, c.y, 7.5, y, 4.4, 2.5), p.INK, lift=-5)
    for y in (-9, -4, 1, 6):
        c.paint(segment(c.x, c.y, -4, y * 0.8, -24, y * 1.5, 2.2, 0.5), p.INK, cover=0.8)
    c.finish(outline=0.75)


# --- Shared


@sprite("fx.shadow_body", 128, 128, lit=False)
def shadow_body(c):
    """The soft shadow under every character."""
    c.colour[:] = 0.0
    c.alpha = smooth(np.clip(1.0 - np.sqrt(c.x**2 + c.y**2) / 60, 0.0, 1.0)) * 0.75


@sprite("weapons.pipe", 128, 24, pivot=(22, 12))
def pipe(c):
    c.paint(segment(c.x, c.y, -56, 0, 50, 0, 4.4), p.STEEL, lift=6, bevel=4, grain=0.3, shine=0.6)
    c.paint(box(c.x, c.y, 50, 0, 14, 15, 3), p.STEEL_DARK, lift=5, bevel=4, shine=0.5)
    c.paint(segment(c.x, c.y, -56, 0, -32, 0, 5.2), p.LEATHER, lift=2, bevel=4, grain=0.3)
    c.tint(smooth((c.noise(18, 4) - 0.5) * 5), p.RUST, 0.6)
    c.tint(smooth((c.x - 34) / 14 + (c.noise(9, 3) - 0.5)), p.BLOOD_DARK, 0.7)
    c.finish(outline=0.6)


@sprite("weapons.pipe_wrench", 128, 32, pivot=(22, 16))
def pipe_wrench(c):
    c.paint(segment(c.x, c.y, -56, 0, 36, 0, 4.8), p.STEEL, lift=6, bevel=4, grain=0.3, shine=0.6)
    c.paint(box(c.x, c.y, 46, -4, 24, 14, 3), p.STEEL_DARK, lift=6, bevel=4, shine=0.5)
    c.paint(box(c.x, c.y, 54, 7, 14, 6, 2), p.STEEL_DARK, lift=5, bevel=3, shine=0.5)
    c.paint(segment(c.x, c.y, -56, 0, -30, 0, 5.4), p.HAZARD, lift=2, bevel=4, grain=0.3)
    c.tint(smooth((c.noise(18, 4) - 0.5) * 5), p.RUST, 0.4)
    c.finish(outline=0.6)


@sprite("weapons.baseball_bat", 128, 24, pivot=(22, 12))
def baseball_bat(c):
    c.paint(segment(c.x, c.y, -50, 0, 50, 0, 3.2, 8.4), p.WOOD, lift=9, bevel=7, grain=0.3, shine=0.3)
    c.paint(segment(c.x, c.y, -54, 0, -30, 0, 4.0), p.LEATHER, lift=2, bevel=3, grain=0.3)
    c.paint(circle(c.x, c.y, -56, 0, 5.4), p.WOOD, lift=4, bevel=4)
    c.finish(outline=0.6)


@sprite("weapons.claw_hammer", 88, 48, pivot=(20, 24))
def claw_hammer(c):
    c.paint(segment(c.x, c.y, -38, 0, 26, 0, 4.2), p.WOOD, lift=5, bevel=4, grain=0.3)
    c.paint(box(c.x, c.y, 28, 4, 10, 26, 3), p.STEEL, lift=7, bevel=4, shine=0.6)
    c.paint(segment(c.x, c.y, 28, -8, 21, -19, 4.0, 2.0), p.STEEL_DARK, lift=5, bevel=3, shine=0.6)
    c.finish(outline=0.6)


@sprite("weapons.kitchen_knife", 80, 20, pivot=(18, 10))
def kitchen_knife(c):
    c.paint(polygon(c.x, c.y, [(-12, -4), (24, -5), (37, 3), (30, 5), (-12, 5)]), p.STEEL, lift=3,
            bevel=5, shine=0.9)
    c.paint(segment(c.x, c.y, -34, 0, -14, 0, 4.2), p.LEATHER, lift=4, bevel=4, grain=0.2)
    c.finish(outline=0.6)


@sprite("weapons.fire_axe", 136, 56, pivot=(26, 28))
def fire_axe(c):
    c.paint(segment(c.x, c.y, -62, 0, 60, 0, 4.4), p.WOOD, lift=6, bevel=4, grain=0.3)
    c.paint(polygon(c.x, c.y, [(38, -6), (32, 24), (64, 24), (58, -6), (54, -18), (44, -16)]),
            p.RUST, lift=6, bevel=5, shine=0.4)
    c.paint(polygon(c.x, c.y, [(33, 18), (31, 25), (65, 25), (63, 18)]), p.STEEL, lift=2, bevel=3,
            shine=0.9)
    c.finish(outline=0.6)


@sprite("weapons.torch", 64, 24, pivot=(18, 12))
def torch(c):
    c.paint(segment(c.x, c.y, -24, 0, 10, 0, 4.4), p.STEEL_DARK, lift=6, bevel=4, shine=0.6)
    c.paint(segment(c.x, c.y, 12, 0, 22, 0, 5.4, 7.4), p.HAZARD, lift=6, bevel=5, shine=0.4)
    c.paint(box(c.x, c.y, 26, 0, 4, 13, 2), (1.0, 0.96, 0.84), shine=1.0)
    c.finish(outline=0.6)
