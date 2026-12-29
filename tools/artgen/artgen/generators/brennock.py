"""What only Brennock has: city buses, the wreck on Meridian Tower, the mast and the nests of the Roost."""

import math

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import box, circle, ellipse, polygon, segment

OLIVE = rgb("4a5040")
LIVERY = rgb("8f9a94")
STRIPE = rgb("56706e")


@sprite("brennock.bus", 1344, 384)
def bus(c):
    """A city bus, eleven metres long, parked with its nose to the right."""
    for x in (-420, 390):
        for y in (-150, 150):
            c.paint(box(c.x, c.y, x, y, 120, 26, 6), p.RUBBER, lift=4, bevel=6)
    c.paint(box(c.x, c.y, 0, 0, 1290, 316, 22), LIVERY, lift=28, bevel=16, grain=0.15, shine=0.35)
    c.paint(box(c.x, c.y, 612, 0, 44, 286, 8), p.GLASS, lift=-6, bevel=5, shine=1.0)
    c.paint(box(c.x, c.y, -20, 0, 1190, 270, 14), LIVERY, lift=10, bevel=10, grain=0.2, shine=0.3)
    for y in (-104, 104):
        c.paint(box(c.x, c.y, -20, y, 1180, 26, 2), STRIPE, lift=1)
    for x in (-420, 60):
        c.paint(box(c.x, c.y, x, 0, 210, 150, 10), p.PLASTER, lift=14, bevel=8, grain=0.25)
        for step in range(-3, 4):
            c.carve(box(c.x, c.y, x + step * 26, 0, 4, 110, 0), 2, 0.5, 2)
    c.paint(box(c.x, c.y, -190, 0, 96, 96, 8), p.STEEL, lift=6, bevel=5)
    c.paint(box(c.x, c.y, 340, 0, 96, 96, 8), p.STEEL, lift=6, bevel=5)
    c.scratches(50, p.STEEL_DARK, 0.4, 70, within=c.alpha)
    c.tint(smooth((c.noise(60, 4) - 0.62) * 8), p.RUST, 0.6)
    c.grime(0.5, 130, p.DIRT)
    c.finish(shadow=0.8, reach=10)


@sprite("brennock.helicopter", 1152, 640)
def helicopter(c):
    """An Authority transport on its belly, nose to the right, with its tail broken off."""
    scorch = smooth((0.75 - ((c.x / 540) ** 2 + (c.y / 280) ** 2)) * 1.6)
    c.paint(ellipse(c.x, c.y, -20, 10, 520, 270), p.INK, lift=0, bevel=60, grain=0.6)
    c.tint(1 - scorch, p.TAR, 0.4)
    for ax, ay, bx, by in ((90, 0, 470, -230), (90, 0, -190, -250), (90, 0, 250, 270)):
        c.paint(segment(c.x, c.y, ax, ay, bx, by, 15, 11), p.STEEL_DARK, lift=8, bevel=5, shine=0.3)
    c.paint(polygon(c.x, c.y, [(-230, -34), (-440, 20), (-446, 62), (-226, 40)]), OLIVE, lift=14, bevel=14, grain=0.3)
    c.paint(polygon(c.x, c.y, [(-470, 70), (-540, 120), (-520, 150), (-452, 108)]), OLIVE, lift=10, bevel=8, grain=0.3)
    c.paint(ellipse(c.x, c.y, 90, 0, 330, 104), OLIVE, lift=34, bevel=60, grain=0.25, shine=0.2)
    c.paint(ellipse(c.x, c.y, 330, 0, 84, 74), p.GLASS, lift=4, bevel=20, shine=1.0)
    c.paint(box(c.x, c.y, 326, 0, 10, 146, 2), OLIVE, lift=4, bevel=3)
    c.paint(box(c.x, c.y, 60, -78, 150, 44, 6), p.INK, lift=-10, bevel=5)
    c.paint(box(c.x, c.y, 70, 0, 170, 80, 20), OLIVE, lift=14, bevel=12, grain=0.3)
    c.paint(circle(c.x, c.y, 90, 0, 30), p.STEEL_DARK, lift=16, bevel=6, shine=0.4)
    c.paint(box(c.x, c.y, -90, 46, 70, 8, 1), p.PAINT, lift=1)
    c.scratches(60, p.STEEL, 0.5, 60, within=c.alpha)
    c.tint(smooth((c.noise(70, 4) - 0.52) * 7), p.INK, 0.75)
    c.grime(0.6, 90)
    c.finish(shadow=0.85, reach=14)


@sprite("brennock.mast", 1408, 1408)
def mast(c):
    """The foot of a lattice mast seen from above: four legs, braces and platforms that shrink."""
    size, turn = 600.0, 0.0
    for level in range(6):
        lift = 8 + level * 9
        corners = []
        for quarter in range(4):
            angle = math.radians(45 + 90 * quarter + turn)
            corners.append((math.cos(angle) * size * 1.18, math.sin(angle) * size * 1.18))
        inner = [(x * 0.74, y * 0.74) for x, y in corners]
        for index in range(4):
            ax, ay = corners[index]
            bx, by = corners[(index + 1) % 4]
            thick = 13 - level
            colour = p.HAZARD if level % 2 else p.PAINT
            c.paint(segment(c.x, c.y, ax, ay, bx, by, thick), colour, lift=lift, bevel=5, grain=0.2)
            ix, iy = inner[(index + 1) % 4]
            c.paint(segment(c.x, c.y, ax, ay, ix, iy, thick * 0.6), colour, lift=lift, bevel=4)
            c.paint(segment(c.x, c.y, ax, ay, *inner[index], thick), colour, lift=lift, bevel=5)
        size *= 0.72
    c.paint(circle(c.x, c.y, 0, 0, 66), p.STEEL, lift=20, bevel=10, shine=0.4)
    for angle in (20, 140, 260):
        x, y = math.cos(math.radians(angle)) * 210, math.sin(math.radians(angle)) * 210
        c.paint(circle(c.x, c.y, x, y, 74), p.LINEN, lift=22, bevel=24, shine=0.3)
        c.paint(circle(c.x, c.y, x, y, 16), p.STEEL_DARK, lift=10, bevel=5)
    c.paint(circle(c.x, c.y, 0, 0, 24), p.BLOOD, lift=14, bevel=8, shine=0.6)
    c.tint(smooth((c.noise(50, 4) - 0.6) * 8), p.RUST, 0.6)
    c.grime(0.4, 90)
    c.finish(shadow=0.85, reach=14)


@sprite("brennock.nest", 320, 320)
def nest(c):
    """A nest of the Roost: bones, cable and cloth woven into a ring."""
    c.paint(c.rough(circle(c.x, c.y, 0, 0, 138), 12, 20), p.WOOD_DARK, lift=8, bevel=30, grain=0.6)
    for index in range(46):
        angle = index * 2.399
        radius = 88 + (index * 37) % 34
        x, y = math.cos(angle) * radius, math.sin(angle) * radius
        slant = angle + 1.2 + (index % 5) * 0.18
        dx, dy = math.cos(slant) * 46, math.sin(slant) * 46
        colour = (p.BONE_SHADE, p.INK, p.WOOD, p.BONE, p.CLOTH_BLUE)[index % 5]
        c.paint(segment(c.x, c.y, x - dx, y - dy, x + dx, y + dy, 6, 4), colour, lift=9, bevel=4)
    c.paint(c.rough(circle(c.x, c.y, 0, 0, 66), 8, 14), p.INK, lift=-14, bevel=20, grain=0.4)
    c.tint(smooth((c.noise(24, 4) - 0.58) * 8), p.BLOOD_DARK, 0.6)
    c.grime(0.5, 40)
    c.finish(shadow=0.8, reach=9)
