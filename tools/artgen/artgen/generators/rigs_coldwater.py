"""Body parts of the infected of Coldwater Valley: the Caller and the Cantor."""

import numpy as np

from .. import palette as p
from ..bodies import skin, torn
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import ellipse, polygon, segment
from .rigs_infected import FLESH, lower, thin_leg, upper

COAT = rgb("4d5a4a")
ROBE = rgb("6a5f4c")
THROAT = rgb("a8705f")

sprite("infected.caller_arm_upper", 56, 36, pivot=(14, 18), length=27, thick=8.4, cloth=COAT)(upper)
sprite("infected.caller_arm_lower", 76, 40, pivot=(14, 20), length=30, thick=6.0, claw=11, spread=11)(lower)
sprite("infected.caller_leg", 64, 32, pivot=(14, 16), trouser=p.DENIM)(thin_leg)
sprite("infected.cantor_arm_upper", 56, 32, pivot=(14, 16), length=27, thick=7.0, cloth=ROBE)(upper)
sprite("infected.cantor_arm_lower", 76, 40, pivot=(14, 20), length=31, thick=5.0, claw=17, spread=15)(lower)
sprite("infected.cantor_leg", 64, 32, pivot=(14, 16), trouser=ROBE)(thin_leg)


# --- Caller: from behind, somebody in a coat


@sprite("infected.caller_torso", 88, 104)
def caller_torso(c):
    body = polygon(c.x, c.y, [(-24, -22), (-12, -40), (10, -42), (22, -28), (27, 0), (22, 28), (10, 42),
                              (-12, 40), (-24, 22)])
    body = c.rough(body - 2, 1.4, 12)
    skin(c, body, 14, 20)
    torn(c, body, COAT, 0.2, 20)
    # The seam down the back and a hood that hangs from the collar.
    c.carve(np.maximum(segment(c.x, c.y, -20, 0, 6, 0, 0.8), body + 2), 2, 0.4, 2)
    c.paint(c.rough(ellipse(c.x, c.y, -15, 0, 10, 17), 1.2, 9), np.array(COAT) * 0.78, lift=6, bevel=8, grain=0.3)
    c.tint(smooth((c.noise(15, 4) - 0.63) * 8), p.BLOOD_DARK, 0.8)
    c.finish(outline=0.7)


@sprite("infected.caller_head", 76, 64, pivot=(30, 32))
def caller_head(c):
    """Hair and an ear like anybody. In front hangs a throat as large as the skull."""
    x = c.x + 8
    sac = c.rough(ellipse(x, c.y, 18, 0, 15, 18), 1.0, 9)
    c.paint(sac, THROAT, lift=9, bevel=14, grain=0.15, shine=0.9)
    vein = np.clip(1.0 - np.abs(c.noise(10, 3) - 0.5) * 20, 0.0, 1.0)
    c.tint(vein * np.clip(-sac / 2, 0, 1), FLESH, 0.7)
    skin(c, c.rough(ellipse(x, c.y, -4, 0, 19, 16.5), 1.0, 10), 15, 16)
    c.paint(ellipse(x, c.y, 13, 0, 4.5, 8), p.BLOOD_DARK, lift=-5)
    for y in (-7, 7):
        c.paint(ellipse(x, c.y, 6, y, 3.2, 2.4), p.INK, lift=-4)
    for y in (-12, -7, -2, 3, 8, 12):
        c.paint(segment(x, c.y, 0, y * 0.9, -21, y * 1.05, 3.4, 1.4), p.WOOD_DARK, lift=2, bevel=2)
    c.finish(outline=0.75)


# --- Cantor: the ribs have opened into pipes


@sprite("infected.cantor_torso", 128, 116)
def cantor_torso(c):
    tail = polygon(c.x, c.y, [(-56, -26), (-46, -34), (-8, -30), (-8, 30), (-46, 34), (-58, 18), (-50, 2)])
    c.paint(c.rough(tail, 3.0, 11), np.array(ROBE) * 0.75, lift=5, bevel=8, grain=0.35)
    body = polygon(c.x, c.y, [(-26, -20), (-10, -34), (14, -35), (26, -20), (30, 0), (26, 20), (14, 35),
                              (-10, 34), (-26, 20)])
    body = c.rough(body - 2, 1.6, 11)
    skin(c, body, 15, 20)
    torn(c, np.maximum(body, c.x + 2), ROBE, 0.3, 16)
    c.paint(c.rough(ellipse(c.x, c.y, 12, 0, 13, 9), 1, 7), p.BLOOD_DARK, lift=-6, shine=0.7)
    # Longest at the spine, shorter to the sides, like the front of an organ.
    for side in (-1, 1):
        for index, x in enumerate((-16, -6, 4, 14)):
            length = 47 - index * 6
            pipe = segment(c.x, c.y, x + 4, side * 10, x - 12, side * length, 4.0, 3.2)
            c.paint(pipe, p.BONE, lift=11, bevel=4, grain=0.2, shine=0.2)
            c.paint(ellipse(c.x, c.y, x - 12, side * length, 2.0, 2.0), p.INK, lift=-5)
    c.tint(smooth((c.noise(16, 4) - 0.64) * 8), p.BLOOD, 0.7)
    c.finish(outline=0.75)


@sprite("infected.cantor_head", 68, 60, pivot=(26, 30))
def cantor_head(c):
    """Bent back so far that the open mouth points at the sky."""
    x = c.x + 8
    skin(c, c.rough(ellipse(x, c.y, -2, 0, 20, 15.5), 1.0, 10), 15, 15)
    c.paint(c.rough(ellipse(x, c.y, -3, 0, 11.5, 9.0), 0.8, 7), FLESH, lift=-3, bevel=5, shine=0.7)
    c.paint(ellipse(x, c.y, -3, 0, 8.5, 6.2), p.INK, lift=-8)
    for step in range(10):
        angle = 2 * np.pi * step / 10
        tooth = segment(x, c.y, -3 + 11 * np.cos(angle), 8.6 * np.sin(angle), -3 + 7.5 * np.cos(angle),
                        5.6 * np.sin(angle), 1.4, 0.5)
        c.paint(tooth, p.BONE, lift=3, bevel=1)
    for y in (-6, 6):
        c.paint(ellipse(x, c.y, 13, y, 3.4, 2.2), p.BLOOD_DARK, lift=-3)
    c.finish(outline=0.75)
