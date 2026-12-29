"""Pictures behind the slides of the endings: the only views of the world from eye level.

They are 960 by 540 and quiet in the lower third, where the text stands. Everything is a dark shape
against the light, so that nobody gets a face and every player can be the one who is meant.
"""

import numpy as np

from .. import noise
from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import box, circle, ellipse, polygon, segment

WIDTH, HEIGHT = 960, 540
NIGHT = rgb("0b0f17")
FIRE = rgb("e8842c")
EMBER = rgb("8c3a16")
DAWN = rgb("d9a878")
LAMP = rgb("f0c987")
COLD = rgb("9fb4c2")


def _view(name, **options):
    return sprite(f"story.{name}", WIDTH, HEIGHT, lit=False, **options)


def _sky(c, top, low, horizon=60.0, clouds=0.25, cell=190, streak=3.0):
    """From `top` to `low` at the horizon, with long banks of cloud."""
    c.alpha[:] = 1.0
    t = smooth((c.y + HEIGHT / 2) / (horizon + HEIGHT / 2))[..., None]
    c.colour[:] = np.array(top) * (1 - t) + np.array(low) * t
    bank = c.noise(cell, 5, stretch=streak)
    c.shade(1.0 + (bank - 0.5) * 2 * clouds)
    return bank


def _glow(c, x, y, rx, ry, colour, amount):
    """Light that adds up."""
    d = np.clip(1.0 - np.sqrt(((c.x - x) / rx) ** 2 + ((c.y - y) / ry) ** 2), 0.0, 1.0)
    c.colour = np.clip(c.colour + (d * d * amount)[..., None] * np.array(colour), 0.0, 1.0)


def _land(c, y, rise, cell, colour, seed, octaves=4):
    """A line of hills. Returns the height of the land in every column."""
    line = noise.fbm(1, WIDTH, cell, seed, octaves)[0]
    top = y - (line - 0.3) * rise
    c.paint(top[None, :] - c.y, colour, soft=1.4)
    return top


def _tops(c, y, colour, seed, low, high, wide, lit=0.0, light=LAMP):
    """Roofs of a town side by side, with a few windows still lit."""
    random = noise.rng(seed)
    x = -WIDTH / 2 - 10
    while x < WIDTH / 2:
        width = wide * (0.6 + random.random_sample() * 0.9)
        height = low + (high - low) * random.random_sample() ** 2
        c.paint(box(c.x, c.y, x + width / 2, y - height / 2 + 60, width, height + 120), colour, soft=1.2)
        if random.random_sample() < 0.4:
            c.paint(box(c.x, c.y, x + width * 0.3, y - height - 5, width * 0.2, 12), colour)
        for _ in range(int(height * width / 260)):
            wx = x + 5 + np.floor(random.random_sample() * (width - 10) / 8) * 8
            wy = y - height + 8 + np.floor(random.random_sample() * max(height - 10, 1) / 11) * 11
            if random.random_sample() < lit:
                c.paint(box(c.x, c.y, wx, wy, 3, 4.5), light, cover=0.85)
                _glow(c, wx, wy, 16, 16, light, 0.18)
        x += width + random.random_sample() * 6


def _person(c, x, foot, tall, colour, pack=False, lean=0.0, arm=0.0):
    """Seen from behind, walking away."""
    h = tall
    hip, neck = foot - h * 0.47, foot - h * 0.82
    cx = x + lean * h
    for side, step in ((-1, 0.03), (1, -0.05)):
        c.paint(segment(c.x, c.y, x + side * h * 0.035, hip, x + side * h * 0.07, foot + step * h, h * 0.05, h * 0.034), colour)
    c.paint(segment(c.x, c.y, x, hip, cx, neck + h * 0.09, h * 0.082, h * 0.095), colour)
    for side in (-1, 1):
        reach = arm * h if side > 0 else 0
        c.paint(segment(c.x, c.y, cx + side * h * 0.10, neck + h * 0.06, x + side * h * 0.15 + reach, hip + h * 0.03 - abs(reach) * 0.4,
                        h * 0.036, h * 0.026), colour)
    c.paint(circle(c.x, c.y, cx, foot - h * 0.915, h * 0.058), colour)
    if pack:
        c.paint(box(c.x, c.y, cx, neck + h * 0.14, h * 0.27, h * 0.32, h * 0.06), colour)
        c.paint(segment(c.x, c.y, cx - h * 0.12, neck - h * 0.03, cx + h * 0.12, neck - h * 0.03, h * 0.038), colour)


def _tree(c, x, foot, tall, colour, seed):
    """Bare branches."""
    random = noise.rng(seed)

    def grow(ax, ay, dx, dy, length, thick, depth):
        bx, by = ax + dx * length, ay + dy * length
        c.paint(segment(c.x, c.y, ax, ay, bx, by, thick, thick * 0.7), colour)
        if depth:
            for side in (-1, 1):
                turn = side * (0.35 + random.random_sample() * 0.4)
                nx, ny = dx - dy * turn, dy + dx * turn
                size = float(np.sqrt(nx * nx + ny * ny))
                grow(bx, by, nx / size, ny / size, length * (0.62 + random.random_sample() * 0.18), thick * 0.66, depth - 1)

    grow(x, foot, 0.04, -1.0, tall * 0.34, tall * 0.022, 5)


def _pines(c, line, colour, seed, count, tall):
    random = noise.rng(seed)
    for _ in range(count):
        at = int(random.random_sample() * (WIDTH - 1))
        x, foot, h = at - WIDTH / 2, line[at] + 4, tall * (0.55 + random.random_sample() * 0.6)
        body = np.maximum(np.abs(c.x - x) - (c.y - foot + h) * 0.17 + np.abs((c.y - foot) % 9 - 4.5) * 0.35, c.y - foot)
        c.paint(np.maximum(body, foot - h - c.y), colour, soft=1.4)


def _falling(c, count, colour, size, amount, below=0.0):
    random = c.random()
    for _ in range(count):
        x, y, s = random.random_sample(3)
        c.paint(circle(c.x, c.y, (x - 0.5) * WIDTH, (y - 0.5) * HEIGHT, size * (0.4 + s)), colour, soft=1.6, cover=amount * (0.4 + 0.6 * s))


def _wire(c, ax, ay, bx, by, sag, colour, thick=0.7):
    t = np.clip((c.x - ax) / (bx - ax), 0, 1)
    line = np.abs(c.y - (ay + (by - ay) * t + sag * 4 * t * (1 - t))) - thick
    c.paint(np.maximum(line, np.maximum(ax - c.x, c.x - bx)), colour)


def _done(c, dark=0.55):
    """Darkens the corners and the part below the text, and adds a little tooth to the paint."""
    edge = np.sqrt((c.x / 560) ** 2 + (c.y / 400) ** 2)
    c.shade(1.0 - 0.55 * smooth((edge - 0.45) / 0.8))
    c.shade(1.0 - dark * smooth((c.y - 66) / 84))
    c.shade(0.96 + c.noise(26, 3) * 0.08)


# --- The way out


@_view("bridge_dawn")
def bridge_dawn(c):
    _sky(c, rgb("2b3442"), rgb("b98d6e"), 40, 0.22)
    _glow(c, 120, 40, 420, 190, DAWN, 0.55)
    _land(c, 48, 40, 300, rgb("4c4a50"), 11)
    c.paint(62 - c.y, rgb("6a5f5c"))
    ripple = c.noise(16, 4, stretch=9)
    c.tint(smooth((ripple - 0.5) * 6) * (c.y > 62), DAWN, 0.35)
    ink = rgb("17181c")
    deck = 26 + (c.y * 0)
    c.paint(np.abs(c.y - deck - 4) - 6, ink)
    for x in (-330, 10, 350):
        c.paint(box(c.x, c.y, x, 52, 22, 74), ink)
        c.paint(box(c.x, c.y, x, -60, 9, 170), ink)
    for x in range(-470, 480, 20):
        # The same curve as the cable below: it hangs lowest half way between two towers.
        t = ((x + 330) % 340) / 340
        top = -142 + 568 * t * (1 - t)
        c.paint(segment(c.x, c.y, x, top, x, 22, 0.8), ink)
    for a in (-670, -330, 10, 350):
        _wire(c, a, -142, a + 340, -142, 142, ink, 2)
    _person(c, -58, 22, 40, rgb("0d0d10"), pack=True)
    _done(c)


@_view("skyline_dark")
def skyline_dark(c):
    """Brennock from the river: the mast above everything, and three windows."""
    _sky(c, NIGHT, rgb("3a4350"), 70, 0.3)
    _glow(c, -60, 90, 520, 160, rgb("5a5c62"), 0.35)
    _tops(c, 84, rgb("262d37"), 21, 60, 190, 44)
    c.paint(segment(c.x, c.y, 170, 90, 170, -214, 8, 1.8), rgb("10141a"))
    for y in range(-180, 60, 26):
        c.paint(segment(c.x, c.y, 160, y + 20, 180, y, 1.0), rgb("10141a"))
    for y in (-214, -96):
        _glow(c, 170, y, 34, 34, FIRE, 0.8)
        c.paint(circle(c.x, c.y, 170, y, 2.4), FIRE)
    _tops(c, 112, rgb("0e1218"), 34, 30, 130, 62, lit=0.02)
    c.paint(118 - c.y, rgb("0b0e13"))
    c.tint(smooth((c.noise(14, 4, stretch=10) - 0.56) * 6) * (c.y > 122), rgb("4a5562"), 0.3)
    _done(c, 0.35)


@_view("line_gate")
def line_gate(c):
    """The Line, with its gate standing open and the light of the other side in it."""
    _sky(c, rgb("1b222d"), rgb("6d6a68"), 60, 0.25)
    wall = rgb("23272c")
    c.paint(np.maximum(-46 - c.y, c.y - 100), wall)
    for x in range(-480, 481, 64):
        c.carve(np.maximum(np.abs(c.x - x), np.abs(c.y - 27) - 72), 0, 0.5, 1.4)
    for y in (-60, -54):
        _wire(c, -480, y, 480, y, 0, rgb("14161a"), 0.7)
    gap = np.maximum(np.abs(c.x) - 62, np.maximum(-46 - c.y, c.y - 100))
    c.paint(gap, rgb("e6cfa4"))
    _glow(c, 0, 30, 330, 210, LAMP, 0.75)
    for side in (-1, 1):
        c.paint(box(c.x, c.y, side * 74, 22, 24, 160), rgb("14161a"))
        c.paint(box(c.x, c.y, side * 260, -30, 12, 140), rgb("14161a"))
        c.paint(box(c.x, c.y, side * 260, -106, 54, 30, 2), rgb("14161a"))
        _glow(c, side * 240, -104, 90, 60, COLD, 0.8)
    c.paint(100 - c.y, rgb("191a1b"))
    beam = np.maximum(np.abs(c.x) - 62 - (c.y - 100) * 0.9, 100 - c.y)
    c.tint(np.clip(1 - beam / 30, 0, 1) * np.clip(1 - (c.y - 100) / 190, 0, 1), LAMP, 0.55)
    _person(c, -8, 126, 96, rgb("0c0c0d"), pack=True)
    _done(c, 0.3)


@_view("buses")
def buses(c):
    """The gap in the Line at noon, and the buses in it."""
    _sky(c, rgb("66747e"), rgb("bdb5a2"), 40, 0.16)
    _land(c, 40, 30, 260, rgb("83827b"), 43)
    wall = rgb("3f4346")
    c.paint(np.maximum(np.maximum(-24 - c.y, c.y - 76), 190 - np.abs(c.x + 30)), wall)
    for side, x in ((-1, -232), (1, 168)):
        c.paint(c.rough(polygon(c.x, c.y, [(x - 26, 76), (x - 18 * side, 0), (x + 24, 76)]), 7, 14), wall)
    c.paint(76 - c.y, rgb("77705f"))
    c.shade(np.where(c.y > 76, 0.86 + 0.28 * c.noise(18, 4, stretch=8), 1.0))
    for x, y, size in ((-120, 72, 0.62), (10, 80, 0.85), (190, 94, 1.2)):
        w, h = 150 * size, 62 * size
        body = rgb("8f7733")
        c.paint(box(c.x, c.y, x, y - h * 0.62, w, h, 7 * size), body)
        c.paint(box(c.x, c.y, x, y - h * 0.83, w * 0.94, h * 0.3, 2), rgb("22292e"))
        for i in range(-3, 4):
            c.paint(box(c.x, c.y, x + i * w * 0.133, y - h * 0.83, 2.6 * size, h * 0.3), body)
        c.paint(box(c.x, c.y, x, y - h * 0.4, w, 2.4 * size), p.INK)
        for i in (-0.32, 0.32):
            c.paint(circle(c.x, c.y, x + i * w, y - 4 * size, 9.5 * size), rgb("151515"))
    for index, x in enumerate((-300, -274, -243, -222, -196, 318, 344)):
        _person(c, x, 104 + index % 3 * 5, 62 + index % 4 * 5, rgb("25231f"), pack=index % 2 == 0)
    _done(c, 0.5)


@_view("mast_night")
def mast_night(c):
    """The voice goes out over the dark state."""
    _sky(c, rgb("080b12"), rgb("28313f"), 90, 0.3)
    random = c.random()
    for _ in range(170):
        x, y, s = random.random_sample(3)
        c.paint(circle(c.x, c.y, (x - 0.5) * WIDTH, -270 + y * 280, 0.5 + s * 0.7), COLD, cover=0.25 + 0.5 * s)
    for ring in range(1, 7):
        d = np.sqrt((c.x - 40) ** 2 + (c.y + 190) ** 2)
        c.colour = c.colour + (np.clip(1 - np.abs(d - ring * 66) / 2.0, 0, 1) * (0.26 - ring * 0.034))[..., None] * np.array(LAMP)
    ink = rgb("05070a")
    _land(c, 88, 60, 420, rgb("131922"), 57)
    for side in (-1, 1):
        c.paint(segment(c.x, c.y, 40 + side * 30, 110, 40 + side * 2.5, -186, 2.4, 1.2), ink)
    for index in range(16):
        y = 100 - index * 18
        half = 29 * (y + 190) / 296
        c.paint(segment(c.x, c.y, 40 - half, y, 40 + half, y - 16, 0.9), ink)
        c.paint(segment(c.x, c.y, 40 + half, y, 40 - half, y - 16, 0.9), ink)
    _glow(c, 40, -192, 70, 70, FIRE, 1.0)
    c.paint(circle(c.x, c.y, 40, -192, 3), LAMP)
    _land(c, 122, 24, 200, ink, 61)
    c.paint(box(c.x, c.y, 104, 104, 58, 30), ink)
    c.paint(box(c.x, c.y, 112, 102, 10, 10), LAMP)
    _glow(c, 112, 102, 60, 40, LAMP, 0.5)
    _done(c, 0.3)


@_view("river_boat")
def river_boat(c):
    _sky(c, rgb("090d14"), rgb("323c48"), 30, 0.35)
    far = _land(c, 30, 26, 180, rgb("11161d"), 71)
    for x in (-350, 260):
        c.paint(box(c.x, c.y, x, -2, 9, 70), rgb("0b0e13"))
        tip = x + (190 if x < 0 else -210)
        beam = polygon(c.x, c.y, [(x, -36), (tip - 30, 84), (tip + 50, 84)])
        c.colour = np.clip(c.colour + (np.clip(-beam / 14, 0, 1) * 0.16)[..., None] * np.array(COLD), 0, 1)
        _glow(c, x, -36, 46, 46, COLD, 1.0)
    c.paint(44 - c.y, rgb("151c25"))
    c.tint(smooth((c.noise(12, 4, stretch=12) - 0.54) * 7) * (c.y > 44), COLD, 0.20)
    ink = rgb("050709")
    c.paint(polygon(c.x, c.y, [(-78, 88), (88, 88), (66, 110), (-62, 110)]), ink)
    c.paint(box(c.x, c.y, -34, 72, 48, 34, 3), ink)
    c.paint(box(c.x, c.y, -76, 88, 10, 26, 2), ink)
    _person(c, 26, 92, 50, ink)
    _done(c, 0.25)
    _falling(c, 260, COLD, 0.6, 0.3)


@_view("mine_mouth")
def mine_mouth(c):
    """The far end of the No. 6 gallery."""
    c.alpha[:] = 1.0
    c.colour[:] = rgb("0c0b0b")
    near, second, tag = c.cells(44)
    c.shade(0.7 + tag * 0.8)
    c.shade(0.6 + 0.4 * np.clip((second - near) / 8, 0, 1))
    mouth = np.maximum(ellipse(c.x, c.y, 30, 10, 128, 122), c.y - 84)
    mouth = c.rough(mouth, 9, 24)
    light = 1.0 - np.clip(mouth / 260, 0, 1)
    c.colour = np.clip(c.colour + (light * light * light * 0.22)[..., None] * np.array(DAWN), 0, 1)
    hole = np.clip(0.5 - mouth, 0, 1)
    t = np.clip((c.y + 110) / 190, 0, 1)[..., None]
    c.colour += (np.array(rgb("93a0a6")) * (1 - t) + np.array(rgb("e8cfa6")) * t - c.colour) * hole[..., None]
    hills = noise.fbm(1, WIDTH, 120, 83, 4)[0]
    c.tint(np.clip(c.y - (52 - hills * 40)[None, :], 0, 1) * hole, rgb("6d7268"), 1.0)
    c.tint(np.clip(c.y - (70 - hills * 16)[None, :], 0, 1) * hole, rgb("4a4c40"), 1.0)
    ink = rgb("080707")
    for x in (-116, 176):
        c.paint(c.rough(segment(c.x, c.y, x, 96, x + (8 if x < 0 else -8), -118, 9), 1.5, 14), ink)
    c.paint(c.rough(segment(c.x, c.y, -134, -112, 196, -118, 11), 1.5, 14), ink)
    for y in range(92, 270, 22):
        c.paint(box(c.x, c.y, 30, y, 120 + (y - 92) * 2.2, 6), ink)
    for side in (-1, 1):
        c.paint(segment(c.x, c.y, 30 + side * 34, 84, 30 + side * 200, 270, 1.6, 5), rgb("4d4238"))
    _person(c, 24, 96, 104, ink, pack=True, arm=-0.05)
    _done(c, 0.4)


@_view("helicopter")
def helicopter(c):
    """A medevac helicopter, on its way out over the forest."""
    _sky(c, rgb("3f5368"), rgb("dbb083"), 90, 0.22, 230, 4)
    _glow(c, -230, 70, 480, 170, DAWN, 0.5)
    line = _land(c, 74, 70, 330, rgb("5f6468"), 91)
    line = _land(c, 108, 60, 260, rgb("363c3f"), 92)
    _pines(c, line, rgb("24292a"), 93, 70, 34)
    fence = _land(c, 134, 16, 260, rgb("16191b"), 94)
    ink = rgb("15171b")
    white, shade = rgb("c9c2b4"), rgb("7d7c7c")
    x, y = 90, -76
    boom = [(x - 20, y - 14), (x - 128, y - 10), (x - 128, y - 4), (x - 20, y + 9)]
    c.paint(polygon(c.x, c.y, boom), white)
    c.paint(polygon(c.x, c.y, [(x - 120, y - 8), (x - 140, y - 36), (x - 128, y - 36), (x - 106, y - 9)]), white)
    c.paint(circle(c.x, c.y, x - 132, y - 24, 13), ink, cover=0.25)
    c.paint(ellipse(c.x, c.y, x + 14, y, 50, 23), white)
    c.tint(np.clip(0.5 - ellipse(c.x, c.y, x + 14, y, 50, 23), 0, 1) * smooth((c.y - y + 2) / 16), shade, 0.8)
    glass = np.maximum(ellipse(c.x, c.y, x + 15, y - 1, 45, 19), x + 32 - c.x)
    c.paint(np.maximum(glass, c.y - y - 5), rgb("1d262d"))
    c.paint(box(c.x, c.y, x + 20, y - 2, 15, 15, 2), rgb("1d262d"))
    # Green, because a red cross on white is a protected emblem.
    green = rgb("2f6b4a")
    c.paint(box(c.x, c.y, x - 6, y - 1, 16, 5), green)
    c.paint(box(c.x, c.y, x - 6, y - 1, 5, 16), green)
    c.paint(polygon(c.x, c.y, [(x - 14, y - 20), (x - 4, y - 31), (x + 20, y - 31), (x + 30, y - 20)]), shade)
    c.paint(segment(c.x, c.y, x + 8, y - 30, x + 8, y - 40, 2.4), ink)
    c.paint(segment(c.x, c.y, x - 100, y - 38, x + 116, y - 43, 1.5), ink, cover=0.8)
    c.paint(segment(c.x, c.y, x - 24, y + 35, x + 52, y + 35, 1.7), ink)
    for at in (-8, 32):
        c.paint(segment(c.x, c.y, x + at, y + 18, x + at - 3, y + 35, 1.4), ink)
    for at in range(-470, 480, 55):
        c.paint(box(c.x, c.y, at, 116, 2, 30), ink)
    _done(c)


# --- What was left


@_view("planes_high")
def planes_high(c):
    """Five of them, in a straight line."""
    _sky(c, rgb("131b29"), rgb("52596a"), 110, 0.22, 240, 4)
    for index in range(5):
        x, y = -210 + index * 112, -150 + index * 9
        for engine in (-3, 3):
            trail = segment(c.x, c.y, x - 6, y + engine, x - 420, y + engine * 3 - 34, 1.0, 6.5)
            fade = np.clip(1.0 + (c.x - x) / 420, 0, 1)
            c.tint(np.clip(0.8 - trail / 3, 0, 1) * fade * (c.x < x), COLD, 0.26)
        ink = rgb("07090d")
        c.paint(segment(c.x, c.y, x - 15, y - 1, x + 15, y, 2.0, 1.6), ink)
        c.paint(polygon(c.x, c.y, [(x + 5, y), (x - 9, y - 19), (x - 13, y - 19), (x - 5, y)]), ink)
        c.paint(polygon(c.x, c.y, [(x + 5, y), (x - 5, y), (x - 13, y + 19), (x - 9, y + 19)]), ink)
        c.paint(polygon(c.x, c.y, [(x - 11, y), (x - 17, y - 7), (x - 17, y + 7)]), ink)
    _land(c, 86, 40, 300, rgb("232935"), 103)
    _tops(c, 118, rgb("0c0f15"), 105, 14, 52, 52, lit=0.05)
    c.paint(box(c.x, c.y, -250, 60, 10, 90), rgb("0c0f15"))
    c.paint(polygon(c.x, c.y, [(-262, 26), (-250, -18), (-238, 26)]), rgb("0c0f15"))
    c.paint(116 - c.y, rgb("0a0c11"))
    _done(c, 0.3)


@_view("town_burning")
def town_burning(c):
    bank = _sky(c, rgb("150d0d"), rgb("7a3413"), 90, 0.45, 150, 2)
    smoke = c.noise(120, 5, stretch=0.6)
    c.tint(smooth((smoke - 0.44) * 3.5) * smooth((150 - c.y) / 300), rgb("0e0a0a"), 0.7)
    for x, wide, amount in ((-300, 200, 0.7), (-60, 260, 1.0), (190, 180, 0.8), (380, 220, 0.6)):
        _glow(c, x, 90, wide, 190, FIRE, amount)
        _glow(c, x, 96, wide * 0.4, 80, LAMP, amount * 0.6)
    flame = c.noise(34, 4, stretch=0.42)
    tongue = (flame - 0.5) * 150 - (70 - c.y) * 1.05
    c.tint(smooth(tongue / 26) * (c.y < 100), FIRE, 0.75)
    c.tint(smooth((tongue - 24) / 26) * (c.y < 100), rgb("ffd68a"), 0.7)
    ink = rgb("0d0807")
    _tops(c, 104, ink, 113, 12, 70, 50)
    c.paint(box(c.x, c.y, 210, 20, 5, 170), ink)
    c.paint(ellipse(c.x, c.y, 210, -48, 34, 22), ink)
    c.paint(100 - c.y, ink)
    _falling(c, 240, FIRE, 0.9, 0.8)
    _done(c, 0.25)


@_view("ash_field")
def ash_field(c):
    """October. Everything is the same grey."""
    _sky(c, rgb("5d5d5c"), rgb("8b8883"), 60, 0.12)
    line = _land(c, 44, 40, 300, rgb("757370"), 121)
    _land(c, 78, 30, 240, rgb("9a9793"), 122)
    c.shade(1.0 - 0.10 * smooth((c.noise(60, 4, stretch=4) - 0.45) * 4) * (c.y > 60))
    ink = rgb("262423")
    _tree(c, -270, 104, 190, ink, 123)
    _tree(c, 330, 84, 110, rgb("454240"), 124)
    c.paint(box(c.x, c.y, 96, 30, 26, 118), ink)
    c.paint(box(c.x, c.y, 96, -32, 34, 10), ink)
    c.paint(c.rough(polygon(c.x, c.y, [(24, 94), (40, 62), (84, 74), (118, 58), (178, 70), (196, 94)]), 5, 14), ink)
    c.paint(box(c.x, c.y, 96, 80, 14, 12), rgb("0f0e0e"))
    c.paint(c.rough(92 - c.y - 6 * smooth(1 - np.abs(c.x - 100) / 120), 2, 30), rgb("a3a09b"))
    _falling(c, 420, rgb("c9c5bf"), 1.5, 0.75)
    _done(c, 0.78)


@_view("motel")
def motel(c):
    """Strangers on a car park, watching the horizon."""
    _sky(c, rgb("0d0f16"), rgb("6b3416"), 44, 0.3)
    _glow(c, -120, 50, 520, 150, FIRE, 0.75)
    _glow(c, -120, 50, 200, 60, LAMP, 0.35)
    _land(c, 48, 22, 260, rgb("120d0d"), 131)
    c.paint(70 - c.y, rgb("17120f"))
    c.tint(np.clip(1 - (c.y - 70) / 60, 0, 1) * (c.y > 72) * c.noise(12, 4, stretch=12), EMBER, 0.5)
    ink = rgb("070607")
    c.paint(box(c.x, c.y, 380, 26, 260, 124), ink)
    c.paint(box(c.x, c.y, 372, -40, 300, 12), ink)
    for x in (286, 356, 426):
        c.paint(box(c.x, c.y, x, 38, 26, 30), rgb("5c4a30") if x != 356 else LAMP)
        _glow(c, x, 40, 50, 40, LAMP, 0.3)
    c.paint(box(c.x, c.y, 198, -20, 6, 210), ink)
    c.paint(box(c.x, c.y, 198, -128, 104, 52, 6), ink)
    # The sign has lost its letters.
    for x in (166, 186, 210, 232):
        c.paint(segment(c.x, c.y, x, -138, x, -118, 1.7), rgb("cf9a50"), cover=0.35 if x == 210 else 1.0)
    _glow(c, 198, -128, 110, 70, LAMP, 0.35)
    for x, size in ((-330, 1.0), (60, 0.9)):
        c.paint(box(c.x, c.y, x, 82, 150 * size, 26 * size, 8), ink)
        c.paint(polygon(c.x, c.y, [(x - 44 * size, 72), (x - 26 * size, 48), (x + 30 * size, 48), (x + 50 * size, 72)]), ink)
        for side in (-0.31, 0.31):
            c.paint(circle(c.x, c.y, x + side * 150 * size, 95, 11 * size), ink)
    for index, x in enumerate((-214, -186, -148, -112, -30)):
        _person(c, x, 104 + index % 2 * 6, 76 + index * 7 % 13, ink)
    _done(c, 0.3)


@_view("companions")
def companions(c):
    """A road in the morning, and more than one shadow on it."""
    _sky(c, rgb("4a5a68"), rgb("e2ba8c"), 60, 0.2, 220, 4)
    _glow(c, 0, 50, 430, 200, DAWN, 0.6)
    line = _land(c, 56, 44, 300, rgb("6c6a66"), 141)
    c.paint(66 - c.y, rgb("58533f"))
    grass = c.noise(9, 3, stretch=0.4)
    c.shade(np.where(c.y > 66, 0.8 + 0.4 * grass, 1.0))
    c.paint(np.maximum(np.abs(c.x) - 16 - (c.y - 66) * 1.25, 66 - c.y), rgb("6f6a62"))
    c.paint(np.maximum(np.abs(c.x) - 0.6 - (c.y - 66) * 0.035, np.maximum(66 - c.y, 7 - (c.y * 0.8) % 22)), rgb("b7a372"))
    ink = rgb("17161a")
    for index in range(4):
        x, tall = 60 + 62 * index + index * index * 16, 70 + index * 38
        c.paint(segment(c.x, c.y, x, 72 + index * 9, x, 72 + index * 9 - tall, 1.4 + index * 0.5), ink)
        c.paint(segment(c.x, c.y, x - 6 - index * 3, 80 + index * 9 - tall, x + 6 + index * 3, 80 + index * 9 - tall, 1 + index * 0.4), ink)
    for x, foot, tall, pack in ((-38, 112, 88, True), (-6, 116, 94, True), (24, 111, 82, False), (46, 114, 56, False)):
        _person(c, x, foot, tall, ink, pack=pack)
        c.tint(np.clip(1.2 - segment(c.x, c.y, x, foot + 3, x * 1.5, foot + 80, 5, 9) / 4, 0, 1) * (c.y > foot), ink, 0.45)
    _done(c)


@_view("phone_box")
def phone_box(c):
    """The first roadside phone."""
    _sky(c, rgb("10151e"), rgb("454b57"), 70, 0.25)
    _land(c, 70, 34, 280, rgb("20252d"), 151)
    c.paint(88 - c.y, rgb("171a1e"))
    c.paint(np.abs(c.y - 112 + c.x * 0.02) - 16, rgb("24262a"))
    ink = rgb("08090c")
    c.paint(box(c.x, c.y, 120, 14, 78, 168, 3), ink)
    c.paint(box(c.x, c.y, 120, 20, 64, 140, 2), rgb("9b9a80"))
    c.shade(1.0 - np.clip(0.5 - box(c.x, c.y, 120, 20, 64, 140), 0, 1) * smooth((c.y + 50) / 200) * 0.5)
    c.paint(box(c.x, c.y, 120, 20, 2.4, 140), ink)
    for y in (-14, 24, 60):
        c.paint(box(c.x, c.y, 120, y, 64, 2.2), ink)
    _glow(c, 120, 0, 240, 170, LAMP, 0.45)
    c.tint(np.clip(1 - np.abs(c.x - 120) / (60 + np.clip(c.y - 96, 0, 200)), 0, 1) * (c.y > 96) * np.clip(1 - (c.y - 96) / 80, 0, 1), LAMP, 0.35)
    _person(c, 112, 98, 104, ink, lean=0.02)
    for x in (-420, -210, 330):
        c.paint(box(c.x, c.y, x, -20, 4, 230), ink)
        c.paint(box(c.x, c.y, x, -120, 44, 4), ink)
    for y in (-122, -116):
        for a, b in ((-480, -420), (-420, -210), (-210, 330), (330, 480)):
            _wire(c, a, y, b, y, 12 * (b - a) / 240, ink)
    _done(c, 0.3)


@_view("curtains")
def curtains(c):
    """A bright day, kept out."""
    c.alpha[:] = 1.0
    c.colour[:] = rgb("14120f")
    c.shade(0.8 + c.noise(120, 4) * 0.4)
    pane = box(c.x, c.y, 0, -50, 250, 270, 0)
    c.paint(pane, rgb("eadcb8"))
    for side in (-1, 1):
        cloth = np.maximum(np.abs(c.x - side * 82) - 77 + (c.y + 190) * 0.012 * side, np.abs(c.y + 44) - 152)
        c.paint(c.rough(cloth, 1.5, 40), rgb("4a4136"))
        fold = np.abs((c.x * 1.0 + c.noise(150, 2) * 20) % 27 - 13.5) / 13.5
        inside = np.clip(0.5 - cloth, 0, 1)
        c.shade(1.0 + inside * (fold - 0.6) * 0.7)
    slit = np.clip(1 - np.abs(c.x) / 80, 0, 1)
    _glow(c, 0, -40, 130, 240, LAMP, 0.55)
    ray = np.maximum(np.abs(c.x + (c.y - 80) * 0.35) - 8 - (c.y - 80) * 0.16, 104 - c.y)
    c.tint(np.clip(1 - ray / 9, 0, 1) * (c.y > 104), LAMP, 0.35)
    c.paint(segment(c.x, c.y, -190, -200, 190, -200, 4), rgb("0a0908"))
    ink = rgb("070606")
    # Somebody sits at the wall beside it.
    c.paint(circle(c.x, c.y, 214, 6, 17), ink)
    c.paint(segment(c.x, c.y, 216, 40, 222, 92, 23, 27), ink)
    c.paint(segment(c.x, c.y, 214, 96, 172, 58, 12, 10), ink)
    c.paint(segment(c.x, c.y, 172, 58, 158, 112, 10, 8), ink)
    c.paint(segment(c.x, c.y, 208, 44, 176, 56, 7, 6), ink)
    c.paint(116 - c.y, rgb("0d0b0a"), cover=0.7)
    _done(c, 0.3)


@_view("ward")
def ward(c):
    """Thirty days behind a sheet of plastic."""
    c.alpha[:] = 1.0
    t = np.clip((c.y + 270) / 380, 0, 1)[..., None]
    c.colour[:] = np.array(rgb("7d8a87")) * (1 - t) + np.array(rgb("5d6966")) * t
    c.paint(74 - c.y, rgb("3e4744"))
    c.paint(box(c.x, c.y, -200, -86, 150, 150), rgb("dfe3d4"))
    for x, y, w, h in ((-200, -86, 5, 150), (-200, -86, 150, 5)):
        c.paint(box(c.x, c.y, x, y, w, h), rgb("5b6562"))
    _glow(c, -200, -86, 360, 290, rgb("d9dfcf"), 0.4)
    ink = rgb("1a2121")
    c.paint(box(c.x, c.y, 60, 62, 270, 16, 5), rgb("aeb4a6"))
    c.paint(box(c.x, c.y, 60, 78, 280, 7), ink)
    for x in (-74, 196):
        c.paint(box(c.x, c.y, x, 72, 6, 72), ink)
    c.paint(box(c.x, c.y, 196, 40, 6, 60), ink)
    # Whoever it is sits on the edge of the bed and looks out.
    c.paint(circle(c.x, c.y, -8, -44, 16), ink)
    c.paint(segment(c.x, c.y, -4, -10, 4, 42, 18, 21), ink)
    c.paint(segment(c.x, c.y, 2, 50, -42, 54, 12, 10), ink)
    c.paint(segment(c.x, c.y, -42, 54, -44, 104, 9, 7), ink)
    c.paint(segment(c.x, c.y, -10, -6, -30, 40, 6.5, 5), ink)
    c.paint(segment(c.x, c.y, 262, 106, 262, -96, 2.2), ink)
    c.paint(box(c.x, c.y, 262, -84, 26, 40, 6), rgb("9aa79e"))
    _wire(c, 200, 40, 262, -64, 26, ink, 0.8)
    for x in range(-460, 480, 74):
        sheet = np.abs(c.x - x - (c.noise(180, 2) - 0.5) * 34)
        c.colour = np.clip(c.colour + (np.clip(1 - sheet / 5, 0, 1) * 0.12)[..., None], 0, 1)
    _done(c, 0.5)


@_view("stay")
def stay(c):
    """A lit roof in a dark town. Somebody has planted beans."""
    _sky(c, rgb("121826"), rgb("6d5560"), 60, 0.28)
    _glow(c, -260, 60, 380, 140, rgb("a8756a"), 0.45)
    _tops(c, 74, rgb("222633"), 171, 30, 150, 50, lit=0.03)
    ink = rgb("0b0c11")
    _tops(c, 120, rgb("151822"), 172, 10, 50, 80)
    c.paint(82 - c.y, ink)
    c.paint(box(c.x, c.y, 0, 78, 960, 10), ink)
    for x in range(-420, 421, 140):
        c.paint(box(c.x, c.y, x, 26, 3.4, 110), ink)
    for a in range(-420, 420, 140):
        _wire(c, a, -26, a + 140, -26, 16, ink, 0.8)
        for share in (0.2, 0.5, 0.8):
            x, y = a + 140 * share, -26 + 16 * 4 * share * (1 - share) + 4
            c.paint(circle(c.x, c.y, x, y, 2.8), rgb("ffe0a0"))
            _glow(c, x, y, 54, 54, LAMP, 0.5)
    for x in range(-300, -40, 26):
        c.paint(box(c.x, c.y, x, 64, 20, 18, 2), ink)
        c.paint(segment(c.x, c.y, x, 56, x + 3, 18, 0.9), ink)
        for y in (24, 34, 44, 52):
            c.paint(ellipse(c.x, c.y, x + (5 if y % 4 else -5), y, 6, 3.6), rgb("16201a"))
    for x, tall in ((110, 78), (138, 72)):
        _person(c, x, 76, tall, ink)
    _done(c, 0.25)
