"""Body parts of the Den Mother: a woman grown into her nest, with the Pale on her back."""

import numpy as np

from .. import palette as p
from ..bodies import skin, torn
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import ellipse, polygon, segment
from .rigs_infected import FLESH, heavy_limb, heavy_leg

HIDE = rgb("b3a596")
SWOLLEN = rgb("9c8676")
BLOOM = rgb("c9b47a")

sprite("infected.den_mother_arm_upper", 116, 72, pivot=(20, 36), length=58, start=18, end=15, colour=HIDE,
       plates=True)(heavy_limb)
sprite("infected.den_mother_arm_lower", 152, 92, pivot=(20, 46), length=74, start=17, end=13, colour=HIDE,
       hand=22, reach=1.6, plates=True)(heavy_limb)
sprite("infected.den_mother_leg", 128, 72, pivot=(20, 36), trouser=p.WOOD_DARK, wide=25)(heavy_leg)


def _egg(c, x, y, radius):
    blob = c.rough(ellipse(c.x, c.y, x, y, radius, radius * 0.88), 0.9, 9)
    c.paint(blob, SWOLLEN, lift=radius * 0.7, bevel=radius, grain=0.12, shine=0.9)
    near = np.clip(1.0 + ellipse(c.x, c.y, x, y, radius, radius) / -radius - 1.0, 0.0, 1.0)
    c.tint(near, BLOOM, 0.75)
    vein = np.clip(1.0 - np.abs(c.noise(9, 3) - 0.5) * 22, 0.0, 1.0)
    c.tint(vein * np.clip(-blob / 2, 0, 1), FLESH, 0.6)


@sprite("infected.den_mother_torso", 300, 276)
def den_mother_torso(c):
    # Roots that tore off when she got up.
    for y, end, bend in ((-62, -140, -96), (-24, -146, -40), (18, -144, 34), (60, -136, 102)):
        root = c.rough(segment(c.x, c.y, -70, y, end, bend, 9, 2.5), 2.2, 9)
        c.paint(root, FLESH, lift=6, bevel=6, grain=0.25, shine=0.4)
    sack = c.rough(ellipse(c.x, c.y, -52, 0, 76, 92), 4, 22)
    skin(c, sack, 34, 60, SWOLLEN)
    c.tint(np.clip(1.0 - np.abs(c.noise(24, 4) - 0.5) * 24, 0, 1) * np.clip(-sack / 3, 0, 1), FLESH, 0.7)
    body = polygon(c.x, c.y, [(-30, -62), (4, -108), (40, -104), (68, -52), (76, 0), (68, 52), (40, 104),
                              (4, 106), (-30, 60)])
    body = c.rough(body - 6, 4, 20)
    skin(c, body, 28, 40, HIDE)
    torn(c, np.maximum(body, np.abs(c.y) - 60), p.WOOD_DARK, 0.4, 20)
    for x, y, radius in ((-76, -34, 25), (-84, 24, 28), (-40, 2, 24), (-46, -60, 21), (-38, 58, 23),
                         (-110, -6, 17), (-12, -30, 13), (-8, 34, 15), (-74, 66, 15)):
        _egg(c, x, y, radius)
    # Ribs that opened like fingers around the brood.
    for side in (-1, 1):
        for x in (-2, 20, 42):
            rib = segment(c.x, c.y, x + 8, side * 20, x - 24, side * 72, 5.5, 1.6)
            c.paint(rib, p.BONE, lift=9, bevel=4, grain=0.2)
    c.tint(smooth((c.noise(26, 4) - 0.62) * 8), p.BLOOD_DARK, 0.75)
    c.finish(outline=0.75)


@sprite("infected.den_mother_head", 104, 112, pivot=(44, 56))
def den_mother_head(c):
    """No eyes left. Wet hair hangs over a jaw that split in two."""
    x = c.x + 8
    for y, end in ((-24, -46), (-14, -40), (12, -44), (25, -38)):
        c.paint(c.rough(segment(x, c.y, -6, y * 0.6, end, y * 1.8, 6, 1.4), 1.2, 7), p.INK, lift=4, bevel=4)
    for side in (-1, 1):
        jaw = polygon(x, c.y, [(6, side * 6), (30, side * 4), (44, side * 14), (34, side * 25), (8, side * 26)][::side])
        c.paint(c.rough(jaw, 1.2, 8), HIDE, lift=9, bevel=8, grain=0.2)
        for at in (24, 32, 39):
            c.paint(segment(x, c.y, at, side * 6, at + 1, side * 0.5, 2.2, 0.7), p.BONE, lift=4, bevel=2)
    c.paint(ellipse(x, c.y, 24, 0, 17, 6), p.BLOOD_DARK, lift=-6, shine=0.7)
    skull = c.rough(ellipse(x, c.y, -4, 0, 27, 26), 1.4, 12)
    skin(c, skull, 19, 24, HIDE)
    for y in (-11, 11):
        c.carve(ellipse(x, c.y, 9, y, 6.5, 4), 3, 0.5, 3)
    for y in (-18, -7, 6, 17):
        c.paint(segment(x, c.y, -2, y * 0.8, -30, y * 1.25, 3.4, 1.2), p.INK, lift=3, bevel=2)
    c.finish(outline=0.75)
