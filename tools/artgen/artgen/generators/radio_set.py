"""The radio that reaches someone far away: a utility set on a crate, with its microphone."""

from .. import palette as p
from ..registry import sprite
from ..shapes import box, circle, segment


@sprite("world.radio_set", 128, 112)
def radio_set(c):
    c.paint(box(c.x, c.y, 0, 0, 104, 84, 3), p.WOOD, lift=11, bevel=3, grain=0.4)
    for x in (-26, 0, 26):
        c.paint(box(c.x, c.y, x, 0, 2, 80, 0), p.INK, lift=-2, cover=0.5)
    c.paint(box(c.x, c.y, -8, -10, 74, 46, 4), p.PAINT_YELLOW, lift=15, bevel=5, grain=0.2, shine=0.2)
    c.paint(box(c.x, c.y, -8, -4, 64, 26, 2), p.INK, lift=-2, grain=0.1)
    for step in range(5):
        c.paint(box(c.x, c.y, -32 + step * 5, -4, 2, 18, 0), p.STEEL, lift=1, shine=0.4)
    c.paint(box(c.x, c.y, 6, -9, 28, 10, 1), p.LINEN, lift=1, grain=0.1)
    for x in (-2, 14):
        c.paint(circle(c.x, c.y, x, 4, 4), p.STEEL, lift=5, bevel=2, shine=0.7)
    c.paint(segment(c.x, c.y, 24, -30, 46, -50, 1.5), p.STEEL, lift=8, bevel=1, shine=0.8)
    c.paint(segment(c.x, c.y, 12, 16, 30, 28, 1.6), p.INK, lift=2, bevel=1)
    c.paint(box(c.x, c.y, 36, 28, 18, 13, 4), p.INK, lift=7, bevel=3, shine=0.3)
    c.finish(shadow=0.7, reach=5)
