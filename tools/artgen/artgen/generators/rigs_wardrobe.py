"""Other clothes and heads for the Husk and the Sprinter, so that a crowd is not one person.

Each picture stands in for one of rigs.py and keeps its size and its pivot. What a rig may put on
is listed under `wardrobe` in content/rigs. The outline of the body stays close to the first one,
because the outline tells the player what it is.
"""

import numpy as np

from .. import palette as p
from ..bodies import leg, pale_arm, skin, spine, torn
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import box, circle, ellipse, polygon, segment

GOWN = rgb("87958f")
FLANNEL = rgb("5d3f38")
COAT = rgb("3d3a36")
VEST = rgb("70725a")
DRESS = rgb("77707c")
HOOD = rgb("5b5e63")
JERSEY = rgb("47566f")
SHIRT = rgb("a19d90")
HAIRS = {"dark": rgb("1d1915"), "brown": rgb("3f2d20"), "grey": rgb("77736a"), "red": rgb("4e2a1b")}


def _husk_body(c, wide=1.0):
    points = [(-24, -26), (-12, -42), (8, -40), (18, -18), (20, 16), (9, 43), (-12, 38), (-24, 22)]
    return c.rough(polygon(c.x, c.y, [(x, y * wide) for x, y in points]) - 2, 2.5, 12)


def _blood(c, amount=0.58):
    c.tint(smooth((c.noise(20, 4) - amount) * 7), p.BLOOD_DARK, 0.85)
    c.finish(outline=0.75)


def _within(shape, body, room=1.0):
    return np.maximum(shape, body + room)


@sprite("infected.husk_torso_gown", 80, 112)
def husk_gown(c):
    """A hospital gown, tied at the neck and open all the way down the back."""
    body = _husk_body(c, 0.94)
    skin(c, body, 16, 24)
    spine(c, -24, 14)
    gap = 5.0 + (8 - c.x) * 0.24 + (c.noise(10, 3) - 0.5) * 5
    torn(c, np.maximum(body - 1, gap - np.abs(c.y)), GOWN, 0.16)
    dots = np.maximum(np.abs((c.x + 40) % 9 - 4.5), np.abs((c.y + 56) % 9 - 4.5)) - 0.9
    c.tint(np.clip(1.0 - _within(dots, np.maximum(body, gap - np.abs(c.y)), 2), 0, 1), p.CLOTH_BLUE, 0.7)
    for y in (-1, 1):
        c.paint(segment(c.x, c.y, 11, y * 9, 7, y * 1.5, 1.2), GOWN, lift=2)
    _blood(c, 0.62)


@sprite("infected.husk_torso_flannel", 80, 112)
def husk_flannel(c):
    """A checked shirt, hanging off one shoulder."""
    body = _husk_body(c)
    skin(c, body, 16, 24)
    spine(c, -24, 14)
    cloth = np.maximum(body, -(c.y + 34 + (c.noise(12, 3) - 0.5) * 16))
    torn(c, cloth, FLANNEL, 0.26)
    inside = np.clip(-cloth / 2, 0, 1) * smooth((1.0 - np.clip(np.abs(c.colour - np.array(FLANNEL)).sum(-1) * 2.2, 0, 1)) * 2)
    bend = (c.noise(22, 2) - 0.5) * 9
    for along, colour in ((c.x + bend, p.INK), (c.y + bend, p.INK)):
        c.tint(np.clip(3.2 - np.abs((along + 60) % 15 - 7.5), 0, 1) * inside, colour, 0.45)
        c.tint(np.clip(0.9 - np.abs((along + 60) % 15 - 14), 0, 1) * inside, p.LINEN, 0.35)
    _blood(c)


@sprite("infected.husk_torso_coat", 80, 112)
def husk_coat(c):
    """A winter coat with its collar up, open at the seam in the back."""
    body = _husk_body(c, 1.04)
    skin(c, body, 14, 24)
    torn(c, body - 1.5, COAT, 0.13)
    c.carve(segment(c.x, c.y, -30, 0, 2, 0, 0.5), 3, 0.5, 2.5)
    for y in (-1, 1):
        c.carve(segment(c.x, c.y, -18, y * 27, 9, y * 25, 0.4), 2, 0.4, 2)
    collar = np.maximum(np.abs(np.sqrt((c.x - 13) ** 2 + c.y**2) - 16) - 4.5, c.x - 14)
    c.paint(_within(collar, body, -1), np.array(COAT) * 1.25, lift=5, bevel=4, grain=0.35)
    _blood(c, 0.62)


@sprite("infected.husk_torso_worker", 80, 112)
def husk_worker(c):
    """A road crew's vest. The bands still throw the light back."""
    body = _husk_body(c)
    skin(c, body, 16, 24)
    torn(c, body, p.CLOTH_BROWN, 0.30)
    vest = np.maximum(body + 2, np.abs(c.y) - 29)
    torn(c, vest, VEST, 0.10)
    for y in (-19, 19):
        c.paint(np.maximum(np.abs(c.y - y + (c.noise(16, 2) - 0.5) * 3) - 2.4, vest + 1), p.REFLECTOR, shine=1.0, cover=0.9)
    c.paint(np.maximum(np.abs(c.x + 8) - 2.4, vest + 1), p.REFLECTOR, shine=1.0, cover=0.9)
    c.grime(0.4, 18)
    _blood(c)


@sprite("infected.husk_torso_dress", 80, 112)
def husk_dress(c):
    """A summer dress with straps. It started in July."""
    body = _husk_body(c, 0.90)
    skin(c, body, 16, 24)
    spine(c, -10, 16)
    cloth = np.maximum(body - 1.5, c.x + 1 - np.abs(c.y) * 0.12 + (c.noise(9, 3) - 0.5) * 6)
    torn(c, cloth, DRESS, 0.16)
    for y in (-1, 1):
        c.paint(_within(segment(c.x, c.y, -4, y * 17, 14, y * 19, 1.9), body, 0), DRESS, lift=2, bevel=2)
    spot = c.cells(9)[0]
    c.tint(smooth(1.9 - spot * 0.7) * np.clip(-cloth / 2, 0, 1), p.LINEN, 0.55)
    _blood(c)


def _husk_skull(c):
    skull = c.rough(ellipse(c.x, c.y, 0, 0, 18.5, 15.5), 1.3, 12)
    skin(c, skull, 15, 17)
    return skull


def _husk_face(c):
    for y in (-6.5, 6.5):
        c.paint(ellipse(c.x, c.y, 12, y, 4.6, 3.2), p.INK, lift=-5)
    c.paint(ellipse(c.x, c.y, 18, 0, 3.4, 5.5), p.BLOOD_DARK, lift=-3)


def _strands(c, colour, count, reach, spread, thick):
    """Matted hair that falls back over the neck and to the sides."""
    random = c.random()
    for index in range(count):
        turn = (index / (count - 1) - 0.5) * 2.0
        x, y = 5 - 7 * turn * turn, turn * 12.5
        long = reach * (0.75 + 0.45 * random.random_sample())
        tip = (x - long, y + turn * spread + (random.random_sample() - 0.5) * 6)
        shade = np.array(colour) * (0.8 + 0.45 * random.random_sample())
        c.paint(segment(c.x, c.y, x, y, *tip, thick, 0.7), shade, lift=2.5, bevel=thick, grain=0.3)


@sprite("infected.husk_head_long", 56, 56, hair="dark")
@sprite("infected.husk_head_grey", 56, 56, hair="grey")
def husk_long_hair(c, hair):
    _husk_skull(c)
    _husk_face(c)
    _strands(c, HAIRS[hair], 15, 25, 5, 3.0)
    c.finish(outline=0.75)


@sprite("infected.husk_head_bald", 56, 56)
def husk_bald(c):
    skull = _husk_skull(c)
    c.tint(smooth((c.noise(8, 3) - 0.62) * 9) * np.clip(-skull / 2, 0, 1), p.BLOOD, 0.8)
    crack = segment(c.x, c.y, -13, 5, 2, -4, 0.5)
    c.carve(crack, 3, 0.7, 2)
    _husk_face(c)
    c.finish(outline=0.75)


@sprite("infected.husk_head_cap", 56, 56)
def husk_cap(c):
    _husk_skull(c)
    _husk_face(c)
    brim = np.maximum(ellipse(c.x, c.y, 9, 3, 15, 12.5), 7 - c.x)
    c.paint(brim, np.array(p.CLOTH_GREEN) * 0.72, lift=3, bevel=3, grain=0.25)
    c.paint(circle(c.x, c.y, -3, 1, 15.5), p.CLOTH_GREEN, lift=7, bevel=12, grain=0.3)
    for across_x, across_y in ((1.0, 0.0), (0.5, 0.87), (-0.5, 0.87)):
        across = np.abs((c.x + 3) * across_x + (c.y - 1) * across_y)
        c.tint(np.clip(1.1 - across, 0, 1) * np.clip(-circle(c.x, c.y, -3, 1, 14), 0, 1), p.INK, 0.45)
    c.grime(0.4, 12)
    c.finish(outline=0.75)


@sprite("infected.husk_arm_upper_gown", 56, 32, pivot=(14, 16), length=26, thick=8.0, cloth=GOWN)
@sprite("infected.husk_arm_upper_flannel", 56, 32, pivot=(14, 16), length=26, thick=8.4, cloth=FLANNEL)
@sprite("infected.husk_arm_upper_coat", 56, 32, pivot=(14, 16), length=26, thick=9.6, cloth=COAT)
@sprite("infected.husk_arm_upper_worker", 56, 32, pivot=(14, 16), length=26, thick=8.4, cloth=p.CLOTH_BROWN)
@sprite("infected.husk_arm_upper_dress", 56, 32, pivot=(14, 16), length=26, thick=7.0, cloth=None)
@sprite("infected.sprinter_arm_upper_hoodie", 60, 32, pivot=(14, 16), length=30, thick=7.6, cloth=HOOD)
@sprite("infected.sprinter_arm_upper_jersey", 60, 32, pivot=(14, 16), length=30, thick=6.8, cloth=JERSEY)
@sprite("infected.sprinter_arm_upper_shirt", 60, 32, pivot=(14, 16), length=30, thick=7.0, cloth=SHIRT)
def dressed_arm(c, length, thick, cloth):
    pale_arm(c, length, thick, thick * 0.78, cloth, False)
    c.finish(outline=0.7)


@sprite("infected.husk_leg_denim", 64, 32, pivot=(14, 16), trouser=p.DENIM, boot=p.LEATHER)
@sprite("infected.husk_leg_bare", 64, 32, pivot=(14, 16), trouser=p.BONE_SHADE, boot=p.BONE)
@sprite("infected.sprinter_leg_bare", 64, 32, pivot=(14, 16), trouser=p.INK, boot=p.BONE)
def dressed_leg(c, trouser, boot):
    leg(c, trouser, boot, 1.8)
    c.tint(smooth((c.noise(12, 4) - 0.58) * 6), p.BLOOD_DARK, 0.7)
    c.finish(outline=0.65)


def _sprinter_body(c):
    body = polygon(
        c.x, c.y, [(-36, -9), (-18, -19), (10, -26), (26, -18), (32, 0), (26, 19), (10, 25), (-18, 18), (-36, 9)]
    )
    body = c.rough(body - 1, 1.8, 11)
    skin(c, body, 16, 22)
    return body


@sprite("infected.sprinter_torso_hoodie", 88, 96)
def sprinter_hoodie(c):
    body = _sprinter_body(c)
    spine(c, -32, -8, 6)
    torn(c, np.maximum(body - 1, -c.x - 25 + (c.noise(8, 3) - 0.5) * 14), HOOD, 0.20)
    hood = ellipse(c.x, c.y, 14, 0, 12, 14)
    c.paint(hood, np.array(HOOD) * 1.1, lift=6, bevel=6, grain=0.3)
    c.paint(ellipse(c.x, c.y, 20, 0, 8, 9.5), p.INK, lift=-4, cover=0.75)
    _blood(c, 0.60)


@sprite("infected.sprinter_torso_jersey", 88, 96)
def sprinter_jersey(c):
    """A track team's top with a bar across the shoulders and most of a number."""
    body = _sprinter_body(c)
    spine(c, -32, 22, 6)
    cloth = np.maximum(body, np.abs(c.x - 3) - 26)
    torn(c, cloth, JERSEY, 0.24)
    kept = np.clip(-cloth, 0, 1) * smooth((c.noise(9, 3) - 0.36) * 8)
    c.tint(np.clip(3.4 - np.abs(c.x - 17), 0, 1) * kept, p.LINEN, 0.75)
    seven = np.minimum(segment(c.x, c.y, 7, -8, 7, 8, 1.9), segment(c.x, c.y, 7, 8, -13, -3, 1.9))
    c.tint(np.clip(0.5 - seven, 0, 1) * kept, p.LINEN, 0.85)
    _blood(c, 0.62)


@sprite("infected.sprinter_torso_shirt", 88, 96)
def sprinter_shirt(c):
    """An office shirt split along the spine by what grew under it."""
    body = _sprinter_body(c)
    spine(c, -32, 22, 6)
    split = 4.5 + (c.noise(8, 3) - 0.5) * 8 - np.abs(c.y)
    torn(c, np.maximum(body - 0.5, split), SHIRT, 0.20)
    c.tint(smooth(1.4 - np.abs(split) / 4) * np.clip(-body, 0, 1), p.BLOOD, 0.7)
    c.grime(0.35, 16)
    _blood(c, 0.60)


def _sprinter_skull(c):
    skull = c.rough(ellipse(c.x, c.y, -1, 0, 18, 12.5), 1.0, 10)
    skin(c, skull, 14, 14)
    c.paint(segment(c.x, c.y, 10, 0, 21, 0, 7.5, 5.5), p.BONE_SHADE, lift=3, bevel=4)
    c.paint(ellipse(c.x, c.y, 17, 0, 6.5, 4.6), p.BLOOD_DARK, lift=-6)
    for y in (-5.5, 5.5):
        c.paint(ellipse(c.x, c.y, 7.5, y, 4.4, 2.5), p.INK, lift=-5)
    return skull


@sprite("infected.sprinter_head_tail", 60, 48)
def sprinter_tail(c):
    """A ponytail that whips behind it."""
    skull = _sprinter_skull(c)
    hair = np.maximum(skull + 0.5, c.x - 1 + (c.noise(7, 3) - 0.5) * 7)
    c.paint(hair, HAIRS["red"], lift=3, bevel=5, grain=0.35)
    for y in (-2, 0, 2):
        c.paint(segment(c.x, c.y, -15, y * 0.7, -28, y * 2.4, 3.2, 0.7), HAIRS["red"], lift=3, bevel=3, grain=0.3)
    c.paint(box(c.x, c.y, -17, 0, 3, 7, 1), p.INK, lift=2)
    c.finish(outline=0.75)


@sprite("infected.sprinter_head_shaved", 60, 48)
def sprinter_shaved(c):
    skull = _sprinter_skull(c)
    c.tint(smooth((c.noise(3, 2) - 0.45) * 5) * np.clip(-(skull + 2), 0, 1) * smooth((4 - c.x) / 8), p.INK, 0.5)
    for y in (-6, -2, 3):
        c.carve(segment(c.x, c.y, -13, y, -1, y * 0.6, 0.4), 2, 0.6, 1.6)
    c.finish(outline=0.75)
