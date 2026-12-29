"""Clothes for the human rig, and the machines of the Containment Authority.

A look is a set of parts named people.<look>_<part>, with the sizes and joints of the player's
parts. ArtRig.wear puts it on. A look without a pack has none.
"""

import numpy as np

from .. import palette as p
from ..bodies import arm, leg, torn
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import box, circle, ellipse, polygon, segment

RAG = rgb("5e4438")
RAG_DARK = rgb("3d2f29")
COAT = rgb("555a42")
ARMOUR = rgb("4c5866")
ARMOUR_DARK = rgb("2f3740")
PLATE = rgb("66727f")
ROBE = rgb("4d4a48")
ROBE_DARK = rgb("302e2e")
PARKA = rgb("5d6b75")
OILSKIN = rgb("4b5148")
HAIR = rgb("4f3a2a")
VISOR = rgb("8fa6ad")

BODY = [(-12, -26), (0, -36), (8, -34), (12, -16), (13, 16), (8, 34), (0, 36), (-12, 26)]


def _coat(c, colour, wide=12.0, rough=1.0):
    body = c.rough(polygon(c.x, c.y, BODY) - wide, rough, 9)
    c.paint(body, colour, lift=18, bevel=24, grain=0.24)
    c.relief += (c.noise(14, 3) - 0.5) * 6 * np.clip(-body / 6, 0, 1)
    return body


def _strap(c, body, ax, ay, bx, by, width, colour):
    line = np.maximum(segment(c.x, c.y, ax, ay, bx, by, width), body - 1)
    c.paint(line, colour, lift=3, bevel=2, grain=0.2)


# --- Bodies


@sprite("people.scavenger_torso", 80, 112)
def scavenger_torso(c):
    """Layers of rags, a scarf, and half a tyre for a shoulder guard."""
    body = _coat(c, RAG_DARK, 12, 2.4)
    torn(c, body - 1, RAG, 0.34, 15)
    guard = c.rough(ellipse(c.x, c.y, 0, 33, 14, 11), 0.8, 7)
    c.paint(guard, p.RUBBER, lift=8, bevel=7, grain=0.2)
    for x in range(-12, 14, 5):
        c.carve(np.maximum(segment(c.x, c.y, x, 22, x + 2, 46, 0.4), guard), 2, 0.5, 1.6)
    c.paint(c.rough(ellipse(c.x, c.y, 2, 0, 18, 17), 1.8, 8), p.BRICK, lift=6, bevel=7, grain=0.3)
    c.grime(0.5, 18)
    c.finish(outline=0.7)


@sprite("people.gunman_torso", 80, 112)
def gunman_torso(c):
    body = _coat(c, COAT)
    _strap(c, body, -18, -36, 16, 36, 4.2, p.LEATHER)
    for at in np.arange(0.12, 0.95, 0.12):
        x, y = -18 + 34 * at, -36 + 72 * at
        c.paint(segment(c.x, c.y, x - 3, y + 1.4, x + 3, y - 1.4, 1.7), p.PAINT_YELLOW, lift=3, bevel=1.5,
                shine=0.8)
    c.paint(c.rough(ellipse(c.x, c.y, 0, 0, 16, 16), 1.2, 8), np.array(COAT) * 0.72, lift=6, bevel=6,
            grain=0.25)
    c.grime(0.4, 20)
    c.finish(outline=0.7)


@sprite("people.trooper_torso", 80, 112)
def trooper_torso(c):
    """Hard plates over a dark suit, with a pale stripe across the back."""
    body = _coat(c, ARMOUR_DARK, 12.5, 0.5)
    for y in (-33, 33):
        guard = box(c.x, c.y, 1, y, 28, 20, 7)
        c.paint(guard, ARMOUR, lift=7, bevel=6, grain=0.12, shine=0.4)
        c.carve(guard + 3.5, 1.5, 0.3, 1.4)
    back = box(c.x, c.y, -8, 0, 26, 42, 5)
    c.paint(back, ARMOUR, lift=8, bevel=5, grain=0.12, shine=0.4)
    c.carve(back + 4, 1.5, 0.3, 1.4)
    c.paint(np.maximum(np.abs(c.x + 15) - 2.4, back + 5), p.PAINT, cover=0.9)
    for y in (-13, 13):
        c.paint(box(c.x, c.y, 17, y, 9, 12, 2), ARMOUR_DARK, lift=5, bevel=3)
    c.scratches(14, p.STEEL, 0.5, 12, within=np.clip(-body, 0, 1))
    c.grime(0.3, 22)
    c.finish(outline=0.7)


@sprite("people.trooper_pack", 48, 80, pivot=(40, 40))
def trooper_pack(c):
    c.paint(box(c.x, c.y, 2, 0, 26, 40, 5), ARMOUR_DARK, lift=16, bevel=7, grain=0.15)
    c.paint(box(c.x, c.y, 0, -8, 14, 12, 2), p.STEEL_DARK, lift=4, bevel=3, shine=0.5)
    c.paint(segment(c.x, c.y, -4, 14, -20, 30, 1.2, 0.7), p.STEEL, lift=4, bevel=1, shine=0.7)
    c.finish(outline=0.65)


@sprite("people.scavenger_pack", 48, 80, pivot=(40, 40))
def scavenger_pack(c):
    c.paint(c.rough(box(c.x, c.y, 2, 0, 32, 46, 9), 1.8, 9), p.CLOTH_BROWN, lift=18, bevel=12, grain=0.3)
    c.paint(segment(c.x, c.y, -8, -25, -8, 25, 7.5), p.CLOTH_BLUE, lift=8, bevel=7, grain=0.3)
    for y in (-14, 14):
        c.paint(box(c.x, c.y, -2, y, 26, 3, 1), p.LEATHER, lift=3, bevel=1.5)
    c.grime(0.45, 18)
    c.finish(outline=0.65)


@sprite("people.acolyte_torso", 120, 124, pivot=(68, 62))
def acolyte_torso(c):
    """A robe that trails behind, hemmed with what they gather in the dens."""
    x = c.x + 8
    robe = polygon(x, c.y, [(-44, -14), (-24, -30), (2, -42), (14, -20), (15, 20), (2, 42), (-24, 32),
                            (-40, 18)])
    robe = c.rough(robe - 4, 2.6, 12)
    c.paint(robe, ROBE, lift=18, bevel=22, grain=0.26)
    for ay, by in ((-20, -34), (-9, -14), (6, 9), (19, 32)):
        fold = np.maximum(segment(x, c.y, 4, ay * 0.7, -40, by * 0.8, 1.0, 2.0), robe + 2)
        c.carve(fold, 4, 0.45, 3.5)
    hem = np.clip(1.0 - np.abs(robe + 5) / 2.2, 0, 1) * smooth((c.noise(8, 3) - 0.3) * 4)
    c.tint(hem, p.BONE_SHADE, 0.75)
    c.grime(0.4, 24)
    c.finish(outline=0.7)


@sprite("people.survivor_torso", 80, 112, colour=PARKA, collar=p.LINEN)
@sprite("people.ferryman_torso", 80, 112, colour=OILSKIN, collar=OILSKIN)
def survivor_torso(c, colour, collar):
    body = _coat(c, colour, 11.5)
    c.carve(np.maximum(np.abs(c.y) - 0.3, body + 3), 2, 0.3, 1.6)
    for y in (-18, 18):
        c.carve(np.maximum(np.abs(np.abs(c.y) - 18) - 0.3, body + 3), 1.5, 0.12, 1.6)
        c.paint(box(c.x, c.y, 13, y, 10, 13, 2), np.array(colour) * 0.85, lift=3, bevel=2, grain=0.2)
    c.paint(c.rough(ellipse(c.x, c.y, 0, 0, 17, 18), 1.6, 6), np.array(collar) * 0.9, lift=6, bevel=6,
            grain=0.35)
    c.grime(0.35, 20)
    c.finish(outline=0.7)


# --- Heads


def _face(c):
    """What shows of a face from above: a nose and a brow at the front."""
    c.paint(ellipse(c.x, c.y, 12, 0, 8, 10), p.SKIN, lift=6, bevel=7, grain=0.1)
    c.paint(segment(c.x, c.y, 17, 0, 21, 0, 2.6, 1.8), p.SKIN, lift=4, bevel=2)


@sprite("people.scavenger_head", 64, 64)
def scavenger_head(c):
    _face(c)
    cap = c.rough(circle(c.x, c.y, -1, 0, 18), 0.8, 8)
    c.paint(cap, p.BRICK, lift=13, bevel=17, grain=0.25)
    for x in range(-15, 16, 5):
        c.carve(np.maximum(np.abs(c.x - x) - 0.2, cap + 2), 1.8, 0.25, 1.6)
    c.paint(np.abs(cap + 3.2) - 2.4, np.array(p.BRICK) * 0.75, lift=3, bevel=2, grain=0.2)
    # Welding goggles pushed up.
    for y in (-6.5, 6.5):
        c.paint(circle(c.x, c.y, 9, y, 5.2), p.STEEL_DARK, lift=5, bevel=2, shine=0.6)
        c.paint(circle(c.x, c.y, 9.5, y, 3.2), p.GLASS, shine=1.0)
    c.grime(0.35, 12)
    c.finish(outline=0.7)


@sprite("people.gunman_head", 64, 64)
def gunman_head(c):
    peak = polygon(c.x, c.y, [(8, -14), (24, -10), (28, 0), (24, 10), (8, 14)])
    c.paint(peak, np.array(COAT) * 0.7, lift=4, bevel=3, grain=0.2)
    cap = circle(c.x, c.y, -2, 0, 17.5)
    c.paint(cap, COAT, lift=13, bevel=17, grain=0.2)
    for ax, ay in ((16, 9), (16, -9), (-18, 6), (-18, -6), (0, 18), (0, -18)):
        c.carve(np.maximum(segment(c.x, c.y, -2, 0, ax, ay, 0.3), cap + 1), 1.4, 0.25, 1.4)
    c.paint(circle(c.x, c.y, -2, 0, 2.2), np.array(COAT) * 1.2, lift=3, bevel=2)
    c.paint(np.maximum(np.abs(cap + 2.6) - 1.8, -(c.x + 6) * -1.0), p.BRICK, lift=1, bevel=1)
    c.grime(0.35, 12)
    c.finish(outline=0.7)


@sprite("people.trooper_head", 64, 64)
def trooper_head(c):
    for y in (-17, 17):
        c.paint(box(c.x, c.y, 0, y, 15, 8, 3), ARMOUR_DARK, lift=8, bevel=4, shine=0.3)
    shell = ellipse(c.x, c.y, -1, 0, 20, 17.5)
    c.paint(shell, ARMOUR, lift=14, bevel=17, grain=0.1, shine=0.5)
    visor = np.maximum(ellipse(c.x, c.y, 2, 0, 20, 16), 10 - c.x)
    c.paint(visor, VISOR, lift=2, bevel=4, shine=1.0)
    c.tint(smooth((c.x - 16) / 6), p.GLASS, 0.6)
    c.paint(np.maximum(np.abs(c.y) - 2.2, shell + 3), PLATE, lift=4, bevel=2, shine=0.5)
    c.paint(np.maximum(np.abs(c.x + 10) - 1.6, shell + 2), p.PAINT, cover=0.85)
    c.scratches(8, p.STEEL, 0.5, 8, within=c.alpha)
    c.finish(outline=0.7)


@sprite("people.acolyte_head", 108, 64, pivot=(64, 32))
def acolyte_head(c):
    """A pointed hood. A pale line of bloom runs along it, so that it is known in the dark."""
    x = c.x + 10
    hood = polygon(x, c.y, [(16, -10), (21, 0), (16, 10), (2, 18), (-20, 11), (-42, 0), (-20, -11), (2, -18)])
    c.paint(c.rough(hood - 1, 0.9, 9), ROBE, lift=14, bevel=16, grain=0.24)
    c.paint(ellipse(x, c.y, 17, 0, 4.5, 8), p.INK, lift=-5)
    c.carve(segment(x, c.y, -34, 0, 14, 0, 0.6), 2.5, 0.4, 2)
    seam = c.rough(segment(x, c.y, -34, 0, 13, 0, 1.2, 2.4), 1.2, 5)
    c.paint(seam, p.BONE, lift=3, bevel=2, grain=0.2)
    for at in (-24, -12, 0):
        for side in (-1, 1):
            c.paint(segment(x, c.y, at, 0, at - 5, side * 7, 1.2, 0.4), p.BONE_SHADE, lift=2, bevel=1)
    c.finish(outline=0.75)


@sprite("people.survivor_head", 64, 64)
def survivor_head(c):
    _face(c)
    hair = c.rough(ellipse(c.x, c.y, -3, 0, 17.5, 16), 1.8, 7)
    c.paint(hair, HAIR, lift=12, bevel=16, grain=0.3, shine=0.2)
    for y in range(-13, 14, 3):
        strand = segment(c.x, c.y, 8, y * 0.7, -19, y * 1.1, 0.5)
        c.carve(np.maximum(strand, hair + 1), 1.4, 0.28, 1.4)
    c.finish(outline=0.7)


@sprite("people.ferryman_head", 64, 64)
def ferryman_head(c):
    """An oilskin hat with a brim that is longer behind."""
    c.paint(c.rough(ellipse(c.x, c.y, -2, 0, 26, 22), 0.8, 12), np.array(OILSKIN) * 0.85, lift=5, bevel=5,
            grain=0.2, shine=0.5)
    c.paint(ellipse(c.x, c.y, 0, 0, 15.5, 14.5), OILSKIN, lift=12, bevel=11, grain=0.2, shine=0.5)
    c.paint(np.abs(ellipse(c.x, c.y, 0, 0, 15.5, 14.5) + 1.5) - 1.3, p.LEATHER, lift=1, bevel=1)
    c.grime(0.3, 14)
    c.finish(outline=0.7)


# --- Limbs


@sprite("people.scavenger_arm_upper", 56, 32, pivot=(14, 16), colour=RAG)
@sprite("people.gunman_arm_upper", 56, 32, pivot=(14, 16), colour=COAT)
@sprite("people.trooper_arm_upper", 56, 32, pivot=(14, 16), colour=ARMOUR_DARK)
@sprite("people.acolyte_arm_upper", 56, 32, pivot=(14, 16), colour=ROBE)
@sprite("people.survivor_arm_upper", 56, 32, pivot=(14, 16), colour=PARKA)
@sprite("people.ferryman_arm_upper", 56, 32, pivot=(14, 16), colour=OILSKIN)
def arm_upper(c, colour):
    arm(c, 26, 10.5, 9, colour, rough=1.0)
    c.grime(0.3, 14)
    c.finish(outline=0.65)


@sprite("people.scavenger_arm_lower", 60, 32, pivot=(14, 16), sleeve=RAG_DARK, hand=p.LINEN)
@sprite("people.gunman_arm_lower", 60, 32, pivot=(14, 16), sleeve=COAT, hand=p.SKIN)
@sprite("people.trooper_arm_lower", 60, 32, pivot=(14, 16), sleeve=ARMOUR_DARK, hand=p.RUBBER, guard=ARMOUR)
@sprite("people.acolyte_arm_lower", 60, 32, pivot=(14, 16), sleeve=ROBE, hand=p.BONE_SHADE, wide=3)
@sprite("people.survivor_arm_lower", 60, 32, pivot=(14, 16), sleeve=PARKA, hand=p.SKIN)
@sprite("people.ferryman_arm_lower", 60, 32, pivot=(14, 16), sleeve=OILSKIN, hand=p.LEATHER)
def arm_lower(c, sleeve, hand, guard=None, wide=0):
    x = c.x + c.width / 2 - 14
    c.paint(ellipse(x, c.y, 27, 0, 9, 7.5), hand, lift=7, bevel=7, grain=0.15)
    c.paint(segment(x, c.y, 26, -5, 33, -7, 2.8), hand, lift=3, bevel=2.5)
    for y in (-2.5, 1.2):
        c.carve(segment(x, c.y, 30, y, 36, y, 0.4), 1.5, 0.3, 1.4)
    arm(c, 19, 9, 7.8 + wide, sleeve, rough=1.0)
    if guard:
        c.paint(box(x, c.y, 11, 0, 18, 12, 4), guard, lift=4, bevel=3, grain=0.1, shine=0.4)
    c.finish(outline=0.65)


@sprite("people.scavenger_leg", 64, 32, pivot=(14, 16), trouser=p.WOOD_DARK, boot=p.LEATHER)
@sprite("people.gunman_leg", 64, 32, pivot=(14, 16), trouser=p.DENIM, boot=p.LEATHER)
@sprite("people.trooper_leg", 64, 32, pivot=(14, 16), trouser=ARMOUR_DARK, boot=p.RUBBER)
@sprite("people.acolyte_leg", 64, 32, pivot=(14, 16), trouser=ROBE_DARK, boot=p.BONE_SHADE)
@sprite("people.survivor_leg", 64, 32, pivot=(14, 16), trouser=p.DENIM, boot=p.WOOD_DARK)
@sprite("people.ferryman_leg", 64, 32, pivot=(14, 16), trouser=p.CLOTH_GREEN, boot=p.RUBBER)
def person_leg(c, trouser, boot):
    leg(c, trouser, boot)
    c.finish(outline=0.6)


# --- Machines. Eye, laser and rotor blades are drawn by HumanMachineLook, because they change.


@sprite("machines.turret_base", 192, 176)
def turret_base(c):
    for ax, ay, bx, by in ((-70, 0, 0, 0), (35, -60, 0, 0), (35, 60, 0, 0)):
        c.paint(segment(c.x, c.y, ax, ay, bx, by, 6, 9), p.STEEL_DARK, lift=8, bevel=5, grain=0.2, shine=0.4)
        c.paint(circle(c.x, c.y, ax, ay, 5 if ax else 1), p.RUBBER, lift=3, bevel=3)
    c.paint(circle(c.x, c.y, 0, 0, 30), ARMOUR_DARK, lift=9, bevel=5, grain=0.15, shine=0.3)
    c.finish(outline=0.6, shadow=0.7)


@sprite("machines.turret_gun", 192, 112, pivot=(72, 56))
def turret_gun(c):
    x = c.x + 24
    for y in (-15, 15):
        c.paint(segment(x, c.y, 20, y, 92, y, 5.6, 4.6), p.STEEL_DARK, lift=9, bevel=4, shine=0.6)
        for at in range(38, 82, 9):
            c.carve(segment(x, c.y, at, y - 5, at, y + 5, 0.5), 2, 0.5, 1.6)
        c.paint(box(x, c.y, 94, y, 9, 13, 2), p.INK, lift=8, bevel=3)
    hull = polygon(x, c.y, [(-38, -24), (-26, -34), (18, -32), (40, -20), (40, 20), (18, 32), (-26, 34),
                            (-38, 24)])
    c.paint(hull, ARMOUR, lift=20, bevel=7, grain=0.12, shine=0.45)
    c.carve(hull + 7, 2, 0.35, 1.6)
    c.paint(box(x, c.y, -19, 0, 26, 34, 3), PLATE, lift=5, bevel=4, grain=0.1, shine=0.4)
    c.paint(np.maximum(np.abs(c.x + c.y * 0.6 + 7) - 3, hull + 9), p.PAINT, cover=0.8)
    c.scratches(16, p.STEEL, 0.6, 14, within=np.clip(-hull, 0, 1))
    c.grime(0.3, 24)
    c.finish(outline=0.6, shadow=0.5)


@sprite("machines.searchlight", 160, 136, pivot=(72, 68))
def searchlight(c):
    c.paint(box(c.x, c.y, -34, 0, 46, 66, 6), ARMOUR_DARK, lift=16, bevel=6, grain=0.15, shine=0.4)
    for y in range(-24, 25, 8):
        c.carve(segment(c.x, c.y, -50, y, -28, y, 0.6), 3, 0.5, 2)
    drum = circle(c.x, c.y, 8, 0, 46)
    c.paint(drum, ARMOUR, lift=22, bevel=10, grain=0.1, shine=0.45)
    c.carve(drum + 9, 2, 0.3, 1.6)
    c.paint(np.maximum(np.abs(drum + 15) - 5, 22 - c.x), p.GLASS, lift=3, bevel=3, shine=1.0)
    c.scratches(12, p.STEEL, 0.6, 14, within=np.clip(-drum, 0, 1))
    c.grime(0.3, 24)
    c.finish(outline=0.6, shadow=0.6)


@sprite("machines.drone", 112, 112)
def drone(c):
    for sx in (-1, 1):
        for sy in (-1, 1):
            c.paint(segment(c.x, c.y, 0, 0, sx * 32, sy * 32, 5, 3.4), ARMOUR_DARK, lift=6, bevel=3, shine=0.4)
            ring = np.abs(circle(c.x, c.y, sx * 32, sy * 32, 19)) - 1.6
            c.paint(ring, p.STEEL_DARK, lift=5, bevel=1.6, shine=0.5)
            c.paint(circle(c.x, c.y, sx * 32, sy * 32, 4.4), p.STEEL, lift=5, bevel=3, shine=0.7)
    hull = polygon(c.x, c.y, [(-24, -10), (-12, -19), (12, -17), (26, -8), (26, 8), (12, 17), (-12, 19),
                              (-24, 10)])
    c.paint(hull, ARMOUR, lift=14, bevel=9, grain=0.1, shine=0.5)
    c.carve(hull + 6, 1.6, 0.3, 1.4)
    c.paint(np.maximum(np.abs(c.x + 14) - 2.2, hull + 3), p.PAINT, cover=0.85)
    c.finish(outline=0.6)
