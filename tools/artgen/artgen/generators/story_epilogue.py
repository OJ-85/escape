"""More pictures behind the slides of the endings: what becomes of people afterwards.

Made with the brushes of story.py, and to the same rules.
"""

import numpy as np

from .. import noise
from ..noise import smooth
from ..palette import rgb
from ..shapes import box, circle, ellipse, polygon, segment
from .story import COLD, DAWN, FIRE, LAMP, NIGHT, _done, _falling, _glow, _land, _person, _pines, _sky, _tops, _tree, _view, _wire

INK = rgb("0a0b0e")


def _pole(c, x, foot, top, colour, thick=3.4, arm=46):
    c.paint(segment(c.x, c.y, x, foot, x, top, thick, thick * 0.8), colour)
    for drop in (10, 30):
        c.paint(box(c.x, c.y, x, top + drop, arm, thick * 1.3), colour)


@_view("choir_hall")
def choir_hall(c):
    """The Grange Hall by day. The windows are painted black, and not one of them has a lamp."""
    c.alpha[:] = 1.0
    c.colour[:] = rgb("10131a")
    c.shade(0.75 + c.noise(150, 4) * 0.5)
    for x in range(-360, 361, 180):
        c.paint(box(c.x, c.y, x, -96, 74, 170, 3), rgb("191d25"))
        # Daylight finds the scratches in the paint.
        for side in (-1, 1):
            c.paint(box(c.x, c.y, x + side * 37, -96, 1.6, 168), COLD, cover=0.5)
        c.paint(box(c.x, c.y, x, -181, 74, 1.6), COLD, cover=0.4)
        _glow(c, x, -110, 70, 130, COLD, 0.16)
        shaft = np.abs(c.x - x - 14 - (c.y + 20) * 0.22) - 7
        c.tint(np.clip(1 - shaft / 16, 0, 1) * smooth((c.y + 60) / 60) * np.clip(1 - (c.y + 20) / 170, 0, 1), COLD, 0.13)
    random = noise.rng(301)
    for row, (foot, tall, count, colour) in enumerate(((56, 96, 15, "0f1319"), (84, 118, 13, "0b0e13"), (122, 146, 10, "07090c"))):
        for index in range(count):
            x = (index - (count - 1) / 2) * (900 / count) + (random.random_sample() - 0.5) * 20 + row * 9
            _person(c, x, foot, tall * (0.92 + random.random_sample() * 0.14), rgb(colour))
    _done(c, 0.35)


@_view("bus_shelter")
def bus_shelter(c):
    """Where the road bends, just past the gate. Somebody waits with a bag on their lap."""
    _sky(c, rgb("414c57"), rgb("c2a184"), 50, 0.22)
    _glow(c, -250, 40, 420, 170, DAWN, 0.5)
    _land(c, 46, 26, 280, rgb("6a645f"), 311)
    c.paint(np.maximum(20 - c.y, np.maximum(c.y - 62, 120 - c.x)), rgb("4b4a4a"))
    for x in (170, 300, 430):
        c.paint(box(c.x, c.y, x, 0, 5, 110), rgb("3a3a3b"))
        c.paint(box(c.x, c.y, x, -56, 26, 12, 2), rgb("3a3a3b"))
    c.paint(62 - c.y, rgb("4d483d"))
    c.shade(np.where(c.y > 62, 0.82 + 0.36 * c.noise(11, 3, stretch=2), 1.0))
    c.paint(np.abs(c.y - 128 + c.x * 0.03) - 26, rgb("3d3c3b"))
    ink = rgb("15161a")
    c.paint(box(c.x, c.y, -150, -62, 250, 10, 2), ink)
    for x in (-266, -34):
        c.paint(box(c.x, c.y, x, 22, 6, 168), ink)
    c.paint(box(c.x, c.y, -150, 14, 226, 122), rgb("94826d"), cover=0.35)
    c.paint(box(c.x, c.y, -150, 74, 190, 7), ink)
    for x in (-230, -70):
        c.paint(box(c.x, c.y, x, 88, 5, 28), ink)
    # The one who waits.
    c.paint(circle(c.x, c.y, -166, 4, 11), ink)
    c.paint(segment(c.x, c.y, -166, 26, -168, 64, 12, 13), ink)
    c.paint(segment(c.x, c.y, -166, 68, -134, 70, 8, 7), ink)
    c.paint(segment(c.x, c.y, -134, 70, -132, 104, 6, 5), ink)
    c.paint(box(c.x, c.y, -142, 52, 34, 26, 5), ink)
    c.paint(box(c.x, c.y, 20, 16, 4, 178), ink)
    c.paint(circle(c.x, c.y, 20, -76, 17), ink)
    _done(c, 0.5)


@_view("field_road")
def field_road(c):
    """A field, a road, and a car that does not stop."""
    _sky(c, rgb("35414f"), rgb("d0a583"), 44, 0.24, 210, 4)
    _glow(c, 230, 30, 420, 170, DAWN, 0.5)
    _land(c, 40, 24, 300, rgb("67625f"), 321)
    c.paint(np.maximum(26 - c.y, c.y - 44), rgb("45464a"), cover=0.85)
    c.paint(52 - c.y, rgb("564f3b"))
    grass = c.noise(8, 3, stretch=0.35)
    c.shade(np.where(c.y > 52, 0.75 + 0.5 * grass, 1.0))
    c.paint(np.abs(c.y - 74 + c.x * 0.02) - 7, rgb("35343a"))
    c.paint(box(c.x, c.y, 300, 60, 66, 15, 5), INK)
    c.paint(polygon(c.x, c.y, [(276, 54), (286, 42), (314, 42), (326, 54)]), INK)
    for x in (278, 322):
        c.paint(circle(c.x, c.y, x, 67, 5), INK)
    c.paint(circle(c.x, c.y, 267, 59, 2.4), FIRE)
    _glow(c, 262, 60, 46, 22, FIRE, 0.6)
    c.paint(box(c.x, c.y, -330, 52, 86, 56), rgb("1b1a1c"))
    c.paint(polygon(c.x, c.y, [(-382, 28), (-364, 4), (-290, 4), (-276, 28)]), rgb("1b1a1c"))
    c.paint(box(c.x, c.y, -318, 60, 24, 40), rgb("090909"))
    _person(c, -120, 122, 104, rgb("121114"), pack=True)
    _done(c)


@_view("porch")
def porch(c):
    """A house with somebody home."""
    _sky(c, rgb("1e2836"), rgb("8a6f6a"), 66, 0.24)
    _glow(c, -300, 60, 380, 130, rgb("b98a6e"), 0.45)
    line = _land(c, 64, 40, 300, rgb("2b2e36"), 331)
    _pines(c, line, rgb("20242b"), 332, 34, 70)
    c.paint(92 - c.y, rgb("17191c"))
    _tree(c, -330, 96, 210, INK, 333)
    c.paint(box(c.x, c.y, 160, 10, 290, 170), INK)
    c.paint(polygon(c.x, c.y, [(-6, -72), (90, -158), (240, -158), (326, -72)]), INK)
    c.paint(box(c.x, c.y, 262, -160, 24, 60), INK)
    for x in (104, 232):
        c.paint(box(c.x, c.y, x, -8, 46, 58), rgb("e9bd7a"))
        c.paint(box(c.x, c.y, x, -8, 3, 58), INK)
        c.paint(box(c.x, c.y, x, -8, 46, 3), INK)
        _glow(c, x, -4, 130, 100, LAMP, 0.4)
    # The porch reaches out to the left, with its lamp on.
    c.paint(polygon(c.x, c.y, [(-140, -34), (-108, -58), (24, -58), (24, -34)]), INK)
    for x in (-128, -52):
        c.paint(box(c.x, c.y, x, 28, 5, 126), INK)
    c.paint(box(c.x, c.y, -58, 88, 176, 12), INK)
    c.paint(circle(c.x, c.y, -88, -22, 4), rgb("ffe2a8"))
    _glow(c, -88, -20, 150, 120, LAMP, 0.6)
    c.paint(circle(c.x, c.y, -98, 22, 9.5), INK)
    c.paint(segment(c.x, c.y, -99, 42, -96, 66, 11, 12), INK)
    c.paint(segment(c.x, c.y, -96, 68, -70, 66, 7, 6), INK)
    c.paint(segment(c.x, c.y, -70, 66, -68, 88, 5, 4.5), INK)
    c.paint(segment(c.x, c.y, -114, 28, -110, 88, 2.4), INK)
    _done(c, 0.3)


@_view("wire")
def wire(c):
    """The Line at night, from outside. Somebody walks back to it."""
    _sky(c, NIGHT, rgb("3b434e"), 70, 0.28)
    _land(c, 66, 22, 320, rgb("161b22"), 341)
    c.paint(82 - c.y, rgb("14171a"))
    for x in (-350, 40, 400):
        c.paint(box(c.x, c.y, x, -40, 7, 240), INK)
        c.paint(box(c.x, c.y, x, -160, 50, 18, 2), INK)
        _glow(c, x, -150, 84, 60, COLD, 0.85)
        cone = np.abs(c.x - x) - 16 - (c.y + 150) * 0.42
        c.tint(np.clip(0.6 - cone / 60, 0, 1) * smooth((c.y + 160) / 40) * np.clip(1 - (c.y + 150) / 300, 0, 1), COLD, 0.2)
    for y in range(-70, 81, 13):
        for a in (-480, -240, 0, 240):
            _wire(c, a, y, a + 240, y, 2, rgb("07080a"), 0.8)
    for x in range(-480, 481, 60):
        c.paint(box(c.x, c.y, x, 6, 3.2, 166), rgb("07080a"))
    coil = np.abs(np.sqrt(((c.x + 7) % 26 - 13) ** 2 + (c.y + 82) ** 2) - 12) - 0.8
    c.paint(coil, rgb("07080a"))
    _person(c, -56, 118, 104, INK)
    c.tint(np.clip(1.3 - segment(c.x, c.y, -56, 121, -78, 206, 7, 12) / 5, 0, 1) * (c.y > 119), INK, 0.6)
    _done(c, 0.3)


@_view("stones")
def stones(c):
    """Stones, put on top of each other by hand, and a lamp that somebody left on."""
    _sky(c, rgb("1b222d"), rgb("5b5a62"), 60, 0.3)
    line = _land(c, 58, 46, 300, rgb("232830"), 351)
    _pines(c, line, rgb("1a1e25"), 352, 40, 80)
    top = _land(c, 104, 36, 420, rgb("111317"), 353)
    _tree(c, 330, 100, 230, INK, 354)
    foot = float(top[480 - 40]) + 6
    y = foot
    for width, tall, shift in ((92, 26, 0), (74, 22, 5), (58, 20, -4), (40, 17, 3), (24, 13, -1)):
        y -= tall * 0.86
        c.paint(c.rough(ellipse(c.x, c.y, -40 + shift, y + tall * 0.3, width / 2, tall / 2 + 2), 2.0, 18), rgb("0c0d10"))
        c.tint(np.clip(1 - np.abs(c.y - y + tall * 0.12) / 3, 0, 1) * np.clip(1 - np.abs(c.x + 40 - shift - 6) / (width / 2 - 6), 0, 1), LAMP, 0.25)
    lx, ly = 42, foot - 16
    _glow(c, lx, ly, 210, 130, LAMP, 0.6)
    c.paint(box(c.x, c.y, lx, ly, 17, 24, 3), rgb("ffdf9e"))
    for dy in (-14, 14):
        c.paint(box(c.x, c.y, lx, ly + dy, 22, 5, 1), INK)
    c.paint(np.abs(circle(c.x, c.y, lx, ly - 18, 9)) - 0.9, INK)
    _done(c, 0.35)


@_view("radio_set")
def radio_set(c):
    """A radio on a table, and it is six o'clock."""
    c.alpha[:] = 1.0
    c.colour[:] = rgb("15161a")
    c.shade(0.75 + c.noise(130, 4) * 0.5)
    c.paint(box(c.x, c.y, -250, -90, 190, 210), rgb("2f3b4b"))
    c.tint(np.clip(0.5 - box(c.x, c.y, -250, -90, 190, 210), 0, 1) * smooth((c.y + 170) / 170), rgb("8d7a72"), 0.7)
    c.paint(box(c.x, c.y, -250, -90, 5, 210), rgb("0c0d10"))
    c.paint(box(c.x, c.y, -250, -90, 190, 5), rgb("0c0d10"))
    c.paint(np.maximum(74 - c.y, -c.y), rgb("0b0b0d"))
    ink = rgb("0c0c0e")
    c.paint(box(c.x, c.y, 120, 16, 250, 124, 8), ink)
    c.paint(box(c.x, c.y, 120, 16, 236, 110, 5), rgb("1b1b1e"))
    for x in range(26, 104, 10):
        c.paint(box(c.x, c.y, x, 18, 3.4, 84, 1.5), ink)
    c.paint(box(c.x, c.y, 176, -14, 104, 32, 3), rgb("f0c480"))
    for index, x in enumerate(range(132, 224, 10)):
        c.paint(box(c.x, c.y, x, -20 if index % 3 else -17, 1.4, 8 if index % 3 else 14), rgb("3b2a16"))
    c.paint(box(c.x, c.y, 190, -14, 2, 30), rgb("8c2f12"))
    _glow(c, 176, -14, 300, 180, LAMP, 0.4)
    for x in (142, 210):
        c.paint(circle(c.x, c.y, x, 40, 15), ink)
        c.paint(segment(c.x, c.y, x, 40, x + 5, 29, 1.4), rgb("d8b075"))
    c.paint(segment(c.x, c.y, 226, -46, 300, -224, 1.6, 1.0), ink)
    c.paint(segment(c.x, c.y, -34, 62, -34, 40, 9), ink)
    c.paint(np.abs(circle(c.x, c.y, -20, 50, 8)) - 1.6, ink)
    c.tint(np.clip(1 - np.abs(c.x - 176) / 150, 0, 1) * np.clip(1 - (c.y - 76) / 40, 0, 1) * (c.y > 76), LAMP, 0.3)
    _done(c, 0.35)


@_view("lineworker")
def lineworker(c):
    """A town that gets its light back, from the top of a pole."""
    _sky(c, rgb("26344a"), rgb("d8a077"), 76, 0.24, 210, 4)
    _glow(c, -200, 70, 460, 180, DAWN, 0.55)
    _land(c, 70, 30, 300, rgb("4d4750"), 371)
    _tops(c, 98, rgb("2b2a33"), 372, 16, 54, 46, lit=0.3)
    _tops(c, 122, rgb("17171d"), 373, 10, 34, 74, lit=0.4)
    c.paint(116 - c.y, rgb("111116"))
    for x, foot, top, thick, arm in ((-400, 100, -4, 2.2, 28), (-250, 108, -46, 2.8, 38), (120, 190, -190, 6.5, 120)):
        _pole(c, x, foot, top, INK, thick, arm)
    for dy, sag in ((-172, 40), (-152, 40)):
        for side in (-50, 50):
            _wire(c, -250 + side * 0.32, dy + 138, 120 + side, dy, sag, INK, 0.9)
            _wire(c, 120 + side, dy, 560 + side, dy - 40, 46, INK, 1.2)
    for side in (-14, 14):
        _wire(c, -400 + side * 0.7, 6, -250 + side, -36, 10, INK, 0.7)
    # Boots on the pole, leaning back into the belt.
    c.paint(segment(c.x, c.y, 122, 14, 160, -10, 7.5, 9), INK)
    c.paint(segment(c.x, c.y, 122, -8, 160, -14, 7, 9), INK)
    c.paint(segment(c.x, c.y, 162, -14, 172, -58, 12, 13), INK)
    c.paint(segment(c.x, c.y, 160, -18, 118, -30, 2.0), INK)
    c.paint(segment(c.x, c.y, 170, -62, 140, -98, 6, 5), INK)
    c.paint(segment(c.x, c.y, 140, -98, 124, -128, 5, 4), INK)
    c.paint(segment(c.x, c.y, 174, -58, 146, -60, 5.5, 4.5), INK)
    c.paint(circle(c.x, c.y, 172, -84, 10), INK)
    c.paint(np.maximum(circle(c.x, c.y, 172, -87, 13), c.y + 86), rgb("a8792c"))
    c.paint(box(c.x, c.y, 169, -86, 33, 3, 1.5), rgb("a8792c"))
    c.paint(box(c.x, c.y, 178, -14, 20, 24, 4), INK)
    _glow(c, 122, -140, 60, 60, LAMP, 0.35)
    _done(c, 0.35)


@_view("diner")
def diner(c):
    """A table by the window, once a year."""
    _sky(c, rgb("141a26"), rgb("4f4a55"), 70, 0.25)
    _land(c, 72, 24, 280, rgb("191d25"), 381)
    c.paint(90 - c.y, rgb("15171b"))
    c.paint(box(c.x, c.y, 0, 14, 620, 170, 8), INK)
    c.paint(box(c.x, c.y, 0, -78, 660, 20, 6), INK)
    c.paint(box(c.x, c.y, 0, 4, 584, 96), rgb("d9ab68"))
    c.shade(1.0 - np.clip(0.5 - box(c.x, c.y, 0, 4, 584, 96), 0, 1) * smooth((c.y + 30) / 110) * 0.4)
    c.paint(box(c.x, c.y, 60, -106, 200, 34, 6), INK)
    c.paint(np.abs(box(c.x, c.y, 60, -106, 188, 24, 5)) - 1.2, FIRE)
    _glow(c, 60, -106, 190, 70, FIRE, 0.35)
    for x in (-240, -80, 80, 240):
        c.paint(box(c.x, c.y, x, -26, 1.6, 36), INK)
        c.paint(ellipse(c.x, c.y, x, -6, 15, 8), INK)
        _glow(c, x, 2, 80, 60, LAMP, 0.3)
    c.paint(box(c.x, c.y, -10, 34, 132, 5), INK)
    c.paint(box(c.x, c.y, -10, 46, 6, 26), INK)
    # One place is laid and stays empty.
    for x, side in ((-86, 1), (-52, 1), (66, -1)):
        c.paint(circle(c.x, c.y, x, 6, 9.5), INK)
        c.paint(segment(c.x, c.y, x, 26, x + side * 2, 54, 11, 12), INK)
        c.paint(segment(c.x, c.y, x, 24, x + side * 24, 32, 4, 3.4), INK)
    for x in (-28, 2, 30):
        c.paint(ellipse(c.x, c.y, x, 30, 10, 2), INK)
    for x in (-160, 0, 160):
        c.paint(box(c.x, c.y, x, 4, 5, 96), INK)
    c.tint(np.clip(1 - np.abs(c.x) / 420, 0, 1) * np.clip(1 - (c.y - 100) / 90, 0, 1) * (c.y > 100), LAMP, 0.3)
    _falling(c, 90, COLD, 1.5, 0.35)
    _done(c, 0.3)


@_view("river_dawn")
def river_dawn(c):
    """Past the boom: the same boat, adrift, with fields on both banks and no lamp on either."""
    _sky(c, rgb("41505b"), rgb("c9a27c"), 44, 0.22)
    _glow(c, -190, 34, 430, 170, DAWN, 0.55)
    _land(c, 38, 22, 320, rgb("6d655c"), 341)
    _land(c, 48, 9, 90, rgb("4c4a42"), 342)
    c.paint(54 - c.y, rgb("6f675f"))
    c.tint(smooth((c.noise(14, 4, stretch=12) - 0.52) * 7) * (c.y > 54), DAWN, 0.32)
    ink = rgb("14151a")
    c.paint(polygon(c.x, c.y, [(22, 96), (188, 96), (166, 118), (38, 118)]), ink)
    c.paint(box(c.x, c.y, 66, 80, 48, 34, 3), ink)
    # The engine is tipped out of the water.
    c.paint(segment(c.x, c.y, 24, 94, 4, 84, 5, 4), ink)
    _person(c, 122, 98, 50, ink)
    c.tint((c.y > 117) * np.clip(1 - (c.y - 117) / 26, 0, 1) * np.clip((70 - np.abs(c.x - 102)) / 14, 0, 1), ink, 0.6)
    _done(c, 0.4)
