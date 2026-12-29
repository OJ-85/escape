"""Body parts of the Roost alpha: a Nightjar half as large again, burnt pale by ultraviolet light.

Its pack is slate blue. It is the colour of ash, with one ear gone and old burns that never closed.
"""

import numpy as np

from .. import palette as p
from ..bodies import skin
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import ellipse, polygon, segment
from .rigs_infected import FLESH, _claws

ASHEN = rgb("a39d96")
ASHEN_DARK = rgb("4a4549")
SCAR = rgb("8a5a52")


def _burns(c, inside, more: float = 0.56, cell: float = 24):
    """Shiny, puckered patches with a raw rim."""
    field = c.noise(cell, 4)
    patch = smooth((field - more) * 14) * inside
    rim = np.clip(1.0 - np.abs(field - more) * 34, 0.0, 1.0) * inside
    c.tint(patch, SCAR, 0.7)
    c.relief -= patch * 2.5
    c.relief += patch * (c.noise(6, 2) - 0.5) * 5
    c.shine = c.shine + (0.8 - c.shine) * patch
    c.tint(rim, p.BLOOD_DARK, 0.75)


@sprite("infected.roost_alpha_arm_upper", 104, 56, pivot=(22, 28), length=57, thick=13.0)
@sprite("infected.roost_alpha_leg_upper", 88, 60, pivot=(22, 30), length=45, thick=15.5)
def upper(c, length, thick):
    x = c.x + c.width / 2 - 22
    limb = c.rough(segment(x, c.y, 0, 0, length, 0, thick, thick * 0.6), 1.2, 12)
    skin(c, limb, 10, thick, ASHEN)
    for side in (-0.4, 0.35):
        c.carve(np.maximum(segment(x, c.y, 4, side * thick, length - 4, side * thick * 0.5, 0.6), limb + 2), 2, 0.4, 2)
    _burns(c, np.clip(-limb / 2, 0, 1))
    c.paint(ellipse(x, c.y, length, 0, thick * 0.74, thick * 0.66), np.array(ASHEN) * 1.08, lift=4, bevel=5)
    c.finish(outline=0.8)


@sprite("infected.roost_alpha_arm_lower", 164, 84, pivot=(22, 42), length=64, thick=9.5, claw=56)
@sprite("infected.roost_alpha_leg_lower", 116, 64, pivot=(22, 32), length=48, thick=9.5, claw=25)
def lower(c, length, thick, claw):
    x = c.x + c.width / 2 - 22
    limb = c.rough(segment(x, c.y, 0, 0, length, 0, thick, thick * 0.72), 1.0, 11)
    skin(c, limb, 8, thick, ASHEN)
    _burns(c, np.clip(-limb / 2, 0, 1), 0.6, 18)
    c.paint(ellipse(x, c.y, length, 0, thick * 1.1, thick * 1.05), ASHEN, lift=4, bevel=6, grain=0.2)
    _claws(c, x, length + 2, claw, claw * 0.62, ASHEN_DARK, thick * 0.6)
    _claws(c, x, length + claw * 0.52, claw * 0.5, claw * 0.62, p.INK, thick * 0.36)
    c.tint(smooth((x - length - claw * 0.35) / 14 + (c.noise(9, 3) - 0.5)), p.BLOOD_DARK, 0.65)
    c.finish(outline=0.8)


@sprite("infected.roost_alpha_torso", 204, 188)
def torso(c):
    # The membrane is burnt through, so that the ribs of the wing stand bare.
    for side in (-1, 1):
        sail = polygon(c.x, c.y, [(40, side * 34), (14, side * 84), (-10, side * 60), (-36, side * 72),
                                  (-52, side * 40), (-84, side * 34), (-72, 0)][::side])
        hole = (c.noise(20, 4) - 0.60) * 60
        c.paint(np.maximum(c.rough(sail, 4, 12), hole), ASHEN_DARK, lift=4, bevel=6, grain=0.35)
        for tip in ((14, 84), (-36, 72), (-84, 34)):
            rib = segment(c.x, c.y, 28, side * 22, tip[0], side * tip[1], 3.2, 1.2)
            c.paint(rib, ASHEN, lift=5, bevel=3, grain=0.2)
    body = polygon(c.x, c.y, [(-80, -10), (-48, -23), (8, -33), (44, -40), (64, -17), (64, 17), (44, 40),
                              (8, 33), (-48, 23), (-80, 10)])
    body = c.rough(body - 2, 2.2, 14)
    skin(c, body, 25, 30, ASHEN)
    inside = np.clip(-body / 3, 0, 1)
    for side in (-1, 1):
        for x in range(-52, 40, 15):
            c.carve(np.maximum(segment(c.x, c.y, x, side * 9, x - 9, side * 32, 1.0), body + 4), 3, 0.4, 3)
    _burns(c, inside, 0.52, 34)
    for x in range(-70, 56, 16):
        c.paint(polygon(c.x, c.y, [(x - 10, 0), (x + 5, -5.5), (x + 5, 5.5)]), p.BONE_SHADE, lift=13, bevel=6, grain=0.2)
    # Rebar and a flare that others put into it, long ago.
    for ax, ay, bx, by in ((-18, 18, -44, 46), (22, -20, 4, -52)):
        c.paint(segment(c.x, c.y, ax, ay, bx, by, 2.6), p.RUST, lift=16, bevel=2, grain=0.3)
        c.tint(np.clip(1.2 - ellipse(c.x, c.y, ax, ay, 7, 7) / 3, 0, 1), p.BLOOD_DARK, 0.8)
    c.finish(outline=0.78)


@sprite("infected.roost_alpha_head", 120, 112, pivot=(46, 56))
def head(c):
    """One ear is burnt to a stump. One eye is white, the other still throws light back."""
    x = c.x + 14
    ear = polygon(x, c.y, [(8, 20), (-10, 33), (-50, 42), (-30, 22), (-16, 10)])
    c.paint(c.rough(ear, 1.6, 9), ASHEN_DARK, lift=7, bevel=7, grain=0.25)
    c.paint(segment(x, c.y, -12, 20, -44, 38, 2.4, 0.8), ASHEN, lift=4, bevel=2)
    stump = c.rough(polygon(x, c.y, [(8, -20), (-8, -31), (-22, -30), (-16, -10)][::-1]), 2.4, 7)
    c.paint(stump, SCAR, lift=6, bevel=5, grain=0.2, shine=0.6)
    jaw = polygon(x, c.y, [(-22, -20), (8, -31), (34, -24), (49, 0), (34, 24), (8, 31), (-22, 20)])
    jaw = c.rough(jaw, 1.4, 12)
    skin(c, jaw, 20, 23, ASHEN)
    _burns(c, np.clip(-jaw / 3, 0, 1) * np.clip(-c.y / 6, 0, 1), 0.42, 22)
    for side in (-1, 1):
        c.paint(segment(x, c.y, 46, 0, 10, side * 28, 3.6, 1.8), p.BLOOD_DARK, lift=-6)
        for at in (0.08, 0.26, 0.44, 0.62, 0.8):
            tx, ty = 46 - 36 * at, side * 28 * at
            c.paint(segment(x, c.y, tx, ty, tx + 8, ty + side * 3.5, 2.2, 0.6), p.BONE, lift=5, bevel=2)
        c.paint(ellipse(x, c.y, 17, side * 14, 7.4, 5.6), p.INK, lift=-3)
    c.paint(ellipse(x, c.y, 18, 14, 4.8, 3.9), rgb("dfe3c4"), lift=6, bevel=4, shine=1.0)
    c.paint(ellipse(x, c.y, 19.5, 14, 3.0, 1.1), p.INK)
    c.paint(ellipse(x, c.y, 18, -14, 4.6, 3.6), p.BONE_SHADE, lift=4, bevel=4, shine=0.5)
    ridge = polygon(x, c.y, [(-28, 0), (6, -6), (16, 0), (6, 6)])
    c.paint(ridge, p.BONE, lift=8, bevel=5, grain=0.2)
    c.finish(outline=0.78)
