"""What bodies are painted from: limbs, bloodless skin, torn cloth and bones."""

import numpy as np

from . import palette as p
from .noise import smooth
from .shapes import ellipse, segment


def arm(c, length, start, end, colour, **options):
    """A limb from the pivot at x = 10 to the right."""
    x = c.x + c.width / 2 - 14
    limb = c.rough(segment(x, c.y, 0, 0, length, 0, start, end), options.get("rough", 0.8), 8)
    c.paint(limb, colour, lift=9, bevel=start, grain=0.25)
    return x


def leg(c, trouser, boot, rough=0.6):
    """Seen from above a leg is mostly a boot below a trouser."""
    x = c.x + c.width / 2 - 14
    c.paint(segment(x, c.y, 20, 0, 34, 0, 8.5, 7.5), boot, lift=5, bevel=7, grain=0.25)
    limb = c.rough(segment(x, c.y, 0, 0, 20, 0, 11.5, 10), rough, 7)
    c.paint(limb, trouser, lift=8, bevel=11, grain=0.25)
    return x


def skin(c, distance, lift, bevel, colour=p.BONE):
    """Bloodless skin with bruises and dark veins."""
    c.paint(distance, colour, lift=lift, bevel=bevel, grain=0.14, shine=0.25)
    inside = np.clip(-distance / 2, 0.0, 1.0)
    c.tint(smooth((c.noise(13, 4) - 0.56) * 6) * inside, p.BRUISE, 0.55)
    vein = np.clip(1.0 - np.abs(c.noise(17, 3) - 0.5) * 26, 0.0, 1.0)
    c.tint(vein * inside, p.BRUISE, 0.5)


def torn(c, distance, colour, holes: float, seed_cell: float = 13):
    """Cloth over what is already painted, with holes that show it."""
    hole = (c.noise(seed_cell, 4) - (1.0 - holes)) * 26
    cloth = np.maximum(distance, hole)
    c.paint(cloth, colour, lift=2.5, bevel=3, grain=0.3)
    c.relief += (c.noise(9, 3) - 0.5) * 3 * np.clip(-cloth / 3, 0, 1)
    c.tint(np.clip(1.0 - np.abs(hole) / 3, 0, 1) * np.clip(-distance, 0, 1), p.INK, 0.6)


def spine(c, start, end, step=7):
    for x in range(start, end, step):
        c.paint(ellipse(c.x, c.y, x, 0, 2.7, 4.2), p.BONE, lift=4, bevel=3)
        for y in (-1, 1):
            rib = segment(c.x, c.y, x, y * 6, x - 4, y * 21, 1.1, 0.5)
            c.tint(np.clip(1.4 - rib, 0, 1), p.BRUISE, 0.5)


def pale_arm(c, length, start, end, sleeve, bloody):
    x = c.x + c.width / 2 - 14
    limb = c.rough(segment(x, c.y, 0, 0, length, 0, start, end), 1.0, 8)
    skin(c, limb, 7, start)
    if sleeve is not None:
        torn(c, np.maximum(limb - 1.5, x - length * 0.62), sleeve, 0.42, 9)
    if bloody:
        c.tint(smooth((x - length * 0.55) / 12 + (c.noise(8, 3) - 0.5) * 1.6), p.BLOOD_DARK, 0.8)
    return x
