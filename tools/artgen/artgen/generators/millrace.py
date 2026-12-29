"""What only Millrace has: pews, headstones, petrol pumps, tall hedges and the river."""

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite, tile
from ..shapes import box, circle, segment
from .ground import _base

LEAF = rgb("454b30")
WATER = rgb("2c3a3a")


@sprite("millrace.pew", 272, 72)
def pew(c):
    """A church pew seen from above, facing up."""
    c.paint(box(c.x, c.y, 0, -6, 252, 34, 3), p.WOOD, lift=10, bevel=3, grain=0.35, shine=0.2)
    c.carve(box(c.x, c.y, 0, -6, 248, 1, 0), 1.5, 0.6, 1)
    c.paint(box(c.x, c.y, 0, 19, 256, 12, 3), p.WOOD_DARK, lift=22, bevel=4, grain=0.35, shine=0.2)
    for x in (-128, 128):
        c.paint(box(c.x, c.y, x, 0, 11, 56, 4), p.WOOD_DARK, lift=24, bevel=4, grain=0.3)
    c.scratches(10, p.WOOD_PALE, 0.5, 20, within=c.alpha)
    c.grime(0.4, 40)
    c.finish(shadow=0.75, reach=6)


@sprite("millrace.gravestone", 112, 160)
def gravestone(c):
    """A headstone at the top and the sunken ground in front of it."""
    earth = c.rough(box(c.x, c.y, 0, 14, 74, 104, 14), 7, 18)
    c.paint(earth, p.DIRT, lift=3, bevel=16, grain=0.5)
    c.tint(smooth((c.noise(22, 4) - 0.52) * 8) * (earth < 0), p.GRASS, 0.7)
    c.paint(box(c.x, c.y, 0, -52, 84, 26, 3), p.CONCRETE, lift=8, bevel=4, grain=0.4)
    c.paint(box(c.x, c.y, 0, -54, 70, 13, 5), p.STEEL, lift=26, bevel=4, grain=0.5)
    c.scratches(5, p.INK, 0.5, 9, within=c.alpha)
    c.tint(smooth((c.noise(18, 4) - 0.6) * 9), p.GRASS, 0.5)
    c.grime(0.4, 30)
    c.finish(shadow=0.75, reach=6)


@sprite("millrace.pump", 432, 144)
def pump(c):
    """An island with two petrol pumps and a bin between them."""
    c.paint(box(c.x, c.y, 0, 0, 410, 100, 40), p.CONCRETE, lift=6, bevel=5, grain=0.35)
    c.paint(box(c.x, c.y, 0, 0, 396, 86, 34), p.PLASTER, lift=1, bevel=2, grain=0.4)
    for x in (-112, 112):
        c.paint(box(c.x, c.y, x, 0, 96, 62, 5), p.STEEL, lift=26, bevel=5, grain=0.2, shine=0.4)
        c.paint(box(c.x, c.y, x, 0, 60, 60, 3), p.PLASTER, lift=4, bevel=3, grain=0.2, shine=0.3)
        for side in (-1, 1):
            c.paint(box(c.x, c.y, x + side * 40, side * 24, 12, 16, 3), p.STEEL_DARK, lift=5, bevel=3)
            hose = segment(c.x, c.y, x + side * 40, side * 32, x + side * 66, side * 40, 4, 3)
            c.paint(hose, p.INK, lift=5, bevel=3, shine=0.3)
    c.paint(circle(c.x, c.y, 0, 0, 20), p.STEEL_DARK, lift=18, bevel=4, shine=0.3)
    c.paint(circle(c.x, c.y, 0, 0, 13), p.INK, lift=-10, bevel=3)
    c.tint(smooth((c.noise(28, 5) - 0.6) * 6), p.RUST, 0.6)
    c.grime(0.5, 40)
    c.finish(shadow=0.8, reach=7)


@tile("millrace.hedge")
def hedge(c):
    """Leaves from edge to edge, high enough to hide in."""
    _base(c, LEAF, 0.4)
    clumps = c.noise(46, 4)
    c.relief += c.noise(12, 3) * 14 + clumps * 20.0
    c.shade((0.45 + c.noise(9, 3) * 0.75) * (0.55 + clumps * 0.8))
    c.tint(smooth((c.noise(44, 4) - 0.6) * 8), p.GRASS_DRY, 0.35)
    c.tint(smooth((c.noise(70, 4) - 0.66) * 9), p.WOOD_DARK, 0.6)
    c.finish()


@tile("millrace.water")
def water(c):
    """Slow brown river water with weed and foam."""
    _base(c, WATER, 0.05)
    swell = c.noise(90, 4)
    c.relief += swell * 12.0 + c.noise(26, 3) * 4.0
    c.shade(0.72 + swell * 0.5)
    c.tint(smooth((c.noise(130, 4) - 0.58) * 6), p.GRASS, 0.35)
    ripple = c.noise(14, 3, 5.0)
    c.relief += ripple * 7.0
    c.shade(0.84 + ripple * 0.32)
    c.shine[:] = 0.75
    c.finish()
