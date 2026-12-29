"""Inventory pictures of the Paper route: overalls, three sheets and a vial of blood."""

import numpy as np

from .. import palette as p
from ..palette import rgb
from ..registry import icon
from ..shapes import box, polygon, segment, turned

OVERALLS = rgb("5f7480")
SHEET = rgb("b3ab94")
STAMP = rgb("8a3a30")
BLOOD = rgb("6e1a18")
STOPPER = rgb("8c7a3a")


@icon("paper.uniform")
def uniform(c):
    for side in (-1, 1):
        sleeve = segment(c.x, c.y, side * 24, -30, side * 42, 8, 10, 8)
        c.paint(sleeve, OVERALLS, lift=8, bevel=8, grain=0.2)
        leg = polygon(c.x, c.y, [(side * 2, 4), (side * 25, 4), (side * 22, 52), (side * 6, 52)]) - 1
        c.paint(leg, OVERALLS, lift=10, bevel=8, grain=0.2)
    body = polygon(c.x, c.y, [(-20, -42), (20, -42), (26, -24), (25, 10), (-25, 10), (-26, -24)]) - 2
    c.paint(body, OVERALLS, lift=13, bevel=9, grain=0.2)
    c.paint(np.maximum(np.abs(c.x) - 1.3, body + 1), p.STEEL, lift=2, bevel=1.2, shine=0.8)
    c.paint(np.maximum(np.abs(c.y - 6) - 3.5, body + 1), p.HAZARD, lift=1.5, bevel=1)
    c.paint(box(c.x, c.y, 12, -22, 14, 8, 1), p.LINEN, lift=1.5, bevel=1)
    c.paint(box(c.x, c.y, 0, -42, 26, 9, 4), OVERALLS, lift=8, bevel=4, grain=0.2)
    c.grime(0.35, 24)
    c.finish(outline=0.5)


def _sheet(c, is_stamped, is_named):
    page = c.rough(box(c.x, c.y, 0, 0, 70, 94, 1), 0.7, 11)
    c.paint(page, SHEET, lift=3, bevel=1.5, grain=0.08)
    c.carve(np.maximum(np.abs(c.y + 2) - 0.3, page + 1), 2, 0.2, 1.5)
    c.paint(box(c.x, c.y, -12, -36, 36, 6), p.INK)
    for row in range(5):
        y = -20 + row * 11
        c.paint(box(c.x, c.y, 0, y + 4, 56, 1.2), p.INK, cover=0.7)
        if is_named and row < 3:
            wave = np.abs(c.x + 6) % 9 - 4.5
            line = np.abs(c.y - y + np.abs(wave) * 0.8 - 1) - 1.0
            c.paint(np.maximum(line, box(c.x, c.y, -8, y, 38 - row * 6, 9)), p.CLOTH_BLUE)
    if is_stamped:
        x, y = turned(c.x - 14, c.y - 26, -14)
        c.paint(np.abs(box(x, y, 0, 0, 34, 20, 2)) - 1.5, STAMP)
        c.paint(box(x, y, 0, 0, 22, 5), STAMP)
    c.grime(0.25, 20)
    c.finish(outline=0.5)


@icon("paper.blank", turn=-8)
def blank(c):
    _sheet(c, False, False)


@icon("paper.stamped", turn=-8)
def stamped(c):
    _sheet(c, True, False)


@icon("paper.orders", turn=-8)
def orders(c):
    _sheet(c, True, True)


@icon("paper.vial", turn=28)
def vial(c):
    tube = box(c.x, c.y, 0, 8, 26, 78, 12)
    c.paint(tube, p.GLASS, lift=11, bevel=11, shine=0.9)
    c.paint(np.maximum(box(c.x, c.y, 0, 16, 20, 58, 9), -(c.y + 6)), BLOOD, lift=11, bevel=9, shine=0.7)
    c.paint(box(c.x, c.y, 0, 14, 26, 24, 1), p.LINEN, lift=2, bevel=1, grain=0.1)
    c.paint(box(c.x, c.y, 0, 10, 16, 1.6), p.INK)
    c.paint(box(c.x, c.y, -2, 17, 12, 1.6), p.INK)
    c.paint(box(c.x, c.y, 0, -37, 30, 16, 4), STOPPER, lift=12, bevel=6, grain=0.1)
    c.finish(outline=0.5)
