"""Body parts of the Foreman: a refinery boss who grew into his own steel.

No red and no violet anywhere. Welded plate covers him, and the Pale shows only where it is cracked. His weapon is a pipe wrench
as long as a man.
"""

import numpy as np

from .. import palette as p
from ..bodies import skin
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import box, circle, ellipse, polygon, segment, turned

IRON = rgb("5b5f61")
SOOT = rgb("33353a")
COVERALL = rgb("4d5347")
FLESH = rgb("a08f80")
HAT = rgb("8f8a7a")


def _wear(c, inside, rust: float = 0.75):
    """Rust that runs, oil, and bright scratches."""
    c.tint(smooth((c.noise(26, 5) - 0.55) * 7) * inside, p.RUST, rust)
    c.tint(smooth((c.noise(34, 4) - 0.60) * 7) * inside, SOOT, 0.75)
    c.scratches(int(c.width / 12), p.REFLECTOR, 0.55, 12, within=inside)


def _weld(c, ax, ay, bx, by, size=3.4):
    """A row of beads laid by a bad welder."""
    length = float(np.sqrt((bx - ax) ** 2 + (by - ay) ** 2))
    count = max(2, int(length / (size * 1.25)))
    wobble = c.random().random_sample(count) - 0.5
    for index in range(count):
        t = index / (count - 1)
        x, y = ax + (bx - ax) * t + wobble[index] * 2, ay + (by - ay) * t + wobble[index] * 2
        c.paint(circle(c.x, c.y, x, y, size), p.STEEL, lift=3, bevel=3, grain=0.2, shine=0.7)


def _bolts(c, places, size=4.2):
    for x, y in places:
        c.paint(circle(c.x, c.y, x, y, size), p.STEEL, lift=4, bevel=3, shine=0.8)


def _plate(c, points, lift=13, colour=IRON):
    shape = polygon(c.x, c.y, points)
    shape = c.rough(shape, 1.0, 14)
    c.paint(shape, colour, lift=lift, bevel=5, grain=0.25, shine=0.55)
    _wear(c, np.clip(-shape / 2, 0, 1))
    return shape


def _growth(c, line, width: float = 6.0):
    """Bone white threads that swell out of a crack. `line` is the distance to it."""
    edge = c.rough(line, 3.0, 7)
    c.paint(edge - width * 0.45, p.INK, lift=-5)
    knots = c.noise(9, 3)
    c.paint(np.maximum(edge - width * 0.3, (0.50 - knots) * 40), p.BONE, lift=7, bevel=4, grain=0.2, shine=0.3)


@sprite("infected.foreman_arm_upper", 132, 92, pivot=(24, 46))
def arm_upper(c):
    x = c.x + c.width / 2 - 24
    limb = c.rough(segment(x, c.y, 0, 0, 66, 0, 26, 22), 1.6, 12)
    c.paint(limb, COVERALL, lift=20, bevel=24, grain=0.3)
    c.relief += (c.noise(12, 3) - 0.5) * 5 * np.clip(-limb / 3, 0, 1)
    c.tint(smooth((c.noise(26, 4) - 0.5) * 6), SOOT, 0.6)
    at = -c.width / 2 + 24
    _plate(c, [(at + 8, -21), (at + 48, -24), (at + 54, 0), (at + 48, 24), (at + 8, 21)])
    _growth(c, segment(c.x, c.y, at + 58, -14, at + 60, 15, 0.5), 6)
    _bolts(c, [(at + 16, -13), (at + 16, 13), (at + 43, -14), (at + 43, 14)])
    c.finish(outline=0.8)


@sprite("infected.foreman_arm_lower", 176, 112, pivot=(24, 56))
def arm_lower(c):
    """The glove has burnt onto the hand."""
    x = c.x + c.width / 2 - 24
    for y, reach in ((-20, 22), (-7, 28), (8, 27), (21, 20)):
        c.paint(segment(x, c.y, 90, y * 0.9, 92 + reach, y * 1.15, 7.5, 5.5), p.LEATHER, lift=9, bevel=6, grain=0.3)
    c.paint(segment(x, c.y, 76, 20, 96, 36, 7.5, 6), p.LEATHER, lift=9, bevel=6, grain=0.3)
    c.paint(c.rough(ellipse(x, c.y, 82, 0, 26, 27), 1.6, 12), p.LEATHER, lift=15, bevel=18, grain=0.35)
    skin(c, c.rough(segment(x, c.y, 0, 0, 72, 0, 22, 18), 1.5, 12), 16, 20, FLESH)
    at = -c.width / 2 + 24
    _plate(c, [(at + 6, -20), (at + 34, -25), (at + 66, -21), (at + 66, 21), (at + 34, 25), (at + 6, 20)], 11)
    # Half a pipe, split along its length, makes the bracer.
    c.paint(segment(c.x, c.y, at + 10, -4, at + 62, -4, 6), p.STEEL_DARK, lift=9, bevel=6, grain=0.2, shine=0.6)
    _weld(c, at + 12, 6, at + 60, 6, 2.6)
    _growth(c, c.rough(segment(c.x, c.y, at + 36, 12, at + 40, 26, 0.4), 2, 8), 5)
    c.finish(outline=0.8)


@sprite("infected.foreman_leg", 144, 84, pivot=(24, 42))
def leg(c):
    x = c.x + c.width / 2 - 24
    boot = box(x, c.y, 72, 0, 66, 50, 20)
    c.paint(boot, p.LEATHER, lift=9, bevel=14, grain=0.3)
    c.paint(np.maximum(boot, 82 - x), p.STEEL, lift=6, bevel=8, grain=0.2, shine=0.7)
    c.paint(c.rough(segment(x, c.y, 0, 0, 48, 0, 28, 24), 2, 10), COVERALL, lift=14, bevel=24, grain=0.3)
    c.tint(smooth((c.noise(20, 4) - 0.52) * 6), SOOT, 0.65)
    at = -c.width / 2 + 24
    _plate(c, [(at + 26, -17), (at + 56, -15), (at + 56, 15), (at + 26, 17)], 10)
    c.finish(outline=0.78)


@sprite("infected.foreman_torso", 292, 332, cracked=False)
@sprite("infected.foreman_torso_open", 292, 332, cracked=True)
def torso(c, cracked):
    """About 2.4 metres across. The front, which points right, is one door of a pressure vessel."""
    body = polygon(c.x, c.y, [(-86, -62), (-56, -124), (18, -132), (64, -78), (76, 0), (64, 78), (18, 132),
                              (-56, 124), (-86, 62)])
    body = c.rough(body - 6, 3, 22)
    c.paint(body, COVERALL, lift=34, bevel=46, grain=0.3)
    c.tint(smooth((c.noise(40, 4) - 0.5) * 6), SOOT, 0.6)
    # Shoulders: the curved ends of a boiler, one on each side.
    for side in (-1, 1):
        dome = c.rough(ellipse(c.x, c.y, -12, side * 106, 56, 46), 1.2, 16)
        c.paint(dome, IRON, lift=30, bevel=34, grain=0.25, shine=0.55)
        _wear(c, np.clip(-dome / 2, 0, 1), 0.85)
        c.carve(dome + 11, 2.5, 0.45, 2.2)
        _bolts(c, [(-12 + 48 * np_cos, side * 106 + 38 * np_sin) for np_cos, np_sin in
                   ((0.94, 0.0), (0.66, 0.66), (0.0, 0.93), (-0.66, 0.66), (-0.94, 0.0), (-0.66, -0.66),
                    (0.66, -0.66))], 3.6)
    for side in (-1, 1):
        _plate(c, [(-84, side * 8), (-78, side * 58), (-34, side * 68), (-16, side * 50), (-18, side * 8)][::side], 14)
    # The spine has pushed the back plates apart.
    _growth(c, segment(c.x, c.y, -88, 0, -22, 0, 1.5), 10)
    for x in range(-78, -22, 17):
        c.paint(ellipse(c.x, c.y, x, 0, 7, 9), p.BONE, lift=9, bevel=6, grain=0.2)
    for side in (-1, 1):
        _weld(c, -34, side * 66, -14, side * 50, 3.4)
        _weld(c, -80, side * 60, -40, side * 68, 3.4)
    # Two gas bottles' worth of hose, long since empty.
    for bend in (-1, 1):
        for (ax, ay), (bx, by) in (((-60, 40), (-20, 78)), ((-20, 78), (30, 66))):
            c.paint(segment(c.x, c.y, ax, ay * bend, bx, by * bend, 5.5), p.RUBBER, lift=10, bevel=5, shine=0.4)
    if cracked:
        hole = polygon(c.x, c.y, [(2, -44), (46, -52), (70, -22), (72, 26), (44, 54), (6, 40)])
        hole = c.rough(hole, 7, 20)
        c.paint(hole, p.INK, lift=-14, shine=0.4)
        flesh = hole + 9
        skin(c, flesh, 19, 26, p.BONE)
        inside = np.clip(-flesh / 4, 0, 1)
        for y in range(-34, 40, 14):
            c.paint(np.maximum(segment(c.x, c.y, 8, y * 0.7, 62, y, 3.6, 2), flesh + 3), p.BONE, lift=8, bevel=4, grain=0.15)
        c.paint(c.rough(ellipse(c.x, c.y, 34, 2, 17, 14), 1.5, 9), FLESH, lift=13, bevel=13, grain=0.25, shine=0.9)
        c.tint(smooth((c.noise(15, 4) - 0.56) * 7) * inside, SOOT, 0.6)
        for points in ([(0, -48), (46, -60), (52, -48), (8, -34)], [(4, 36), (46, 48), (42, 62), (-2, 52)],
                       [(66, -30), (84, -20), (80, 6), (70, 0)]):
            _plate(c, points, 20)
    else:
        _plate(c, [(-6, -46), (48, -58), (74, -28), (78, 0), (74, 28), (48, 58), (-6, 46)], 20)
        c.carve(circle(c.x, c.y, 32, 0, 30), 3, 0.45, 2.6)
        for angle in range(0, 180, 60):
            u, v = turned(c.x - 32, c.y, angle)
            c.paint(segment(u, v, -20, 0, 20, 0, 3.2), p.STEEL_DARK, lift=7, bevel=3, shine=0.6)
        c.paint(np.abs(circle(c.x, c.y, 32, 0, 21)) - 3.2, p.STEEL_DARK, lift=8, bevel=3, shine=0.6)
        _weld(c, 2, -42, 44, -53, 3)
        _weld(c, 2, 42, 44, 53, 3)
        _growth(c, c.rough(segment(c.x, c.y, 60, -34, 44, -12, 0.4), 3, 9), 5)
    c.grime(0.35, 60)
    c.finish(outline=0.8)


@sprite("infected.foreman_head", 112, 112, pivot=(48, 56))
def head(c):
    """The hard hat went on one morning and never came off again."""
    x = c.x + 8
    skin(c, c.rough(ellipse(x, c.y, 10, 0, 28, 25), 1.4, 11), 14, 20, FLESH)
    # What is left of the face looks out from below a welder's grille.
    jaw = box(x, c.y, 32, 0, 18, 38, 6)
    c.paint(jaw, IRON, lift=9, bevel=5, grain=0.2, shine=0.6)
    for y in (-12, -4, 4, 12):
        c.carve(np.maximum(np.abs(c.y - y), np.abs(x - 34) - 8), 4, 0.8, 2.0)
    brim = c.rough(ellipse(x, c.y, -1, 0, 37, 33), 0.8, 14)
    c.paint(brim, HAT, lift=5, bevel=3, grain=0.25, shine=0.3)
    shell = c.rough(ellipse(x, c.y, -6, 0, 31, 28), 0.8, 14)
    c.paint(shell, HAT, lift=19, bevel=24, grain=0.25, shine=0.4)
    for y in (-10, 0, 10):
        ridge = np.maximum(segment(x, c.y, -28, y * 0.8, 16, y, 2.6), shell + 3)
        c.paint(ridge, HAT, lift=4, bevel=2.5, grain=0.2, shine=0.4)
    c.tint(smooth((c.noise(16, 4) - 0.52) * 6), SOOT, 0.7)
    crack = c.rough(np.minimum(segment(x, c.y, -34, -12, -6, -16, 0.4), segment(x, c.y, -6, -16, 8, -30, 0.4)), 1.6, 7)
    _growth(c, np.maximum(crack, brim), 5)
    _growth(c, np.maximum(np.abs(brim + 1.5), 14 - c.y), 3.5)
    c.finish(outline=0.8)


@sprite("infected.foreman_maul", 368, 104, pivot=(68, 52))
def maul(c):
    """A pipe wrench for the largest flanges in the refinery. Held at the end of its handle."""
    c.paint(segment(c.x, c.y, -166, 0, 74, 0, 9, 13), p.STEEL_DARK, lift=15, bevel=9, grain=0.25, shine=0.5)
    c.carve(np.maximum(np.abs(np.abs(c.y) - 4), np.abs(c.x + 20) - 80), 2.5, 0.45, 1.8)
    c.paint(np.maximum(segment(c.x, c.y, -160, 0, -92, 0, 12), np.abs((c.x + 300) % 11 - 5.5) - 4.4), p.LEATHER, lift=5,
            bevel=4, grain=0.3)
    c.paint(circle(c.x, c.y, -170, 0, 10), p.STEEL, lift=10, bevel=6, shine=0.6)
    lower = polygon(c.x, c.y, [(56, -22), (112, -30), (134, -8), (170, -8), (174, 8), (112, 26), (56, 20)])
    c.paint(lower, IRON, lift=18, bevel=8, grain=0.25, shine=0.55)
    hook = polygon(c.x, c.y, [(72, -26), (96, -46), (152, -48), (178, -34), (178, -20), (120, -24), (108, -14), (84, -14)])
    c.paint(hook, p.STEEL_DARK, lift=22, bevel=8, grain=0.25, shine=0.6)
    for x in range(124, 176, 8):
        c.paint(polygon(c.x, c.y, [(x, -20), (x + 6, -20), (x + 3, -13)]), p.STEEL, lift=5, bevel=2, shine=0.9)
        c.paint(polygon(c.x, c.y, [(x, -4), (x + 3, -11), (x + 6, -4)]), p.STEEL, lift=5, bevel=2, shine=0.9)
    c.paint(box(c.x, c.y, 82, 0, 24, 46, 4), p.STEEL, lift=8, bevel=5, grain=0.2, shine=0.6)
    for y in range(-18, 19, 6):
        c.carve(np.maximum(np.abs(c.y - y), np.abs(c.x - 82) - 10), 2, 0.5, 1.5)
    # A counterweight that he welded on himself.
    c.paint(circle(c.x, c.y, 128, 22, 20), IRON, lift=14, bevel=8, grain=0.25, shine=0.4)
    _weld(c, 112, 12, 146, 10, 3)
    c.tint(smooth((c.noise(24, 5) - 0.55) * 7), p.RUST, 0.75)
    c.tint(smooth((c.x - 104) / 40 + (c.noise(12, 3) - 0.62) * 3), SOOT, 0.7)
    c.finish(outline=0.75)
