"""ART-37. The hideout at working scale, including the moving halves of the jaw trap."""

from math import cos, sin, pi, tau

from artgen import palette as p
from things.studio import render
from things.workshop import handle, nail, plank


def ring(v, x, y, z, d, tone, inside, shine=45):
    v(x, y, z, d, d, tone, depth=7, shine=shine, round=True)
    v(x, y, z + 6, d * 0.75, d * 0.75, inside, round=True)


def generator(v):
    v(0, 0, 10, 124, 83, p.TAR)
    for x in [-57, 57]:
        v(x, 0, 18, 11, 90, p.STEEL_DARK, shine=49)
        for y in [-39, 39]:
            nail(v, x, y)
    for y in [-40, 40]:
        v(0, y, 18, 110, 7, p.STEEL, shine=52)
    v(-23, 0, 20, 53, 70, p.HAZARD, depth=16, shine=35)
    ring(v, -27, -14, 31, 20, p.STEEL_DARK, p.INK)
    v(-27, -14, 42, 12, 4, p.STEEL, -25, shine=56)
    # Reserve the slot for the live fuel sight glass.
    v(-24, 17, 31, 44, 15, p.TAR)
    v(28, 0, 18, 46, 71, p.STEEL_DARK, shine=38)
    for y in range(-27, 29, 8):
        v(28, y, 25, 38, 5, p.STEEL, shine=50)
    v(40, -33, 31, 11, 29, p.STEEL_DARK, shine=52)
    ring(v, 40, -43, 36, 13, p.RUST, p.INK)
    for x in [-45, -1]:
        nail(v, x, 31, 33)


def lamp(v):
    v(-6, 0, 9, 47, 94, p.TAR)
    v(-6, 0, 14, 39, 89, p.STEEL, shine=48)
    for y in [-32, 33]:
        v(-17, y, 20, 36, 10, p.STEEL_DARK)
        nail(v, -31, y)
    for x in [-7, 6]:
        v(x, 0, 27, 11, 78, p.STEEL_DARK, shine=74)
        v(x - 2, 0, 31, 3, 69, p.STEEL, shine=91)
        for y in [-41, 41]:
            v(x, y, 32, 12, 10, p.CAR_CREAM)
    v(-20, 0, 23, 9, 28, p.INK)


def radio(v):
    for x in [-39, -13, 13, 39]:
        plank(v, x, 0, 10, 84, 25, 90)
    v(-5, -9, 17, 86, 54, p.PAINT_YELLOW, depth=12, shine=32)
    v(-6, -9, 26, 76, 45, p.TAR)
    for x in range(-37, -6, 6):
        v(x, -8, 31, 3, 32, p.STEEL, shine=47)
    # Match the existing call light at (4.5,-5.5) game pixels.
    ring(v, 18, -22, 35, 19, p.HAZARD, p.INK)
    for x in [0, 19]:
        ring(v, x, 4, 36, 14, p.STEEL, p.INK)
        v(x, 3, 47, 3, 8, p.LINEN, 12)
    v(37, 6, 25, 8, 49, p.TAR, -9)
    v(33, 26, 29, 22, 17, p.STEEL_DARK, 4)
    for y in [22, 26, 30]:
        v(33, y, 35, 16, 2, p.INK, 4)
    v(-1, 32, 21, 50, 5, p.INK, 4)


def stove(v):
    v(0, 0, 10, 111, 92, p.INK)
    v(0, 0, 15, 104, 86, p.STEEL_DARK, shine=36)
    for x, y, d in [(-18, -3, 58), (29, -21, 28)]:
        ring(v, x, y, 23, d, p.STEEL, p.INK)
        for i in range(6):
            a = tau * i / 6
            v(
                x + cos(a) * d * 0.42,
                y + sin(a) * d * 0.42,
                32,
                d * 0.42,
                5,
                p.TAR,
                60 * i,
            )
    for x in [16, 36]:
        ring(v, x, 25, 27, 15, p.HAZARD, p.INK)
        v(x, 24, 37, 2, 7, p.LINEN, 23)


def board(v, key):
    large = key == "board"
    w, h = (174, 105) if large else (107, 76)
    v(0, 0, 6, w, h, p.WOOD_DARK)
    v(0, 0, 11, w - 10, h - 10, p.WOOD)
    for x in [-1, 1]:
        for y in [-1, 1]:
            nail(v, x * (w / 2 - 5), y * (h / 2 - 5), 16)
    if large:
        v(-4, 1, 18, 110, 80, p.LINEN, -5)
        for x, y, a in [(-26, 0, 29), (12, -4, -42), (21, 7, 10)]:
            v(x, y, 22, 50, 3, p.DIRT, a)
        for x, y, angle in [(-58, -30, -7), (58, -23, 10), (-61, 29, 5), (56, 30, -15)]:
            v(x, y, 25, 35, 31, p.CAR_CREAM, angle)
            v(x, y - 2, 30, 27, 19, p.CLOTH_GREEN, angle)
            nail(v, x, y - 12, 34)
            v(
                x * 0.55,
                y * 0.55,
                40,
                64,
                2,
                p.RUST,
                angle + 24 * (1 if x * y > 0 else -1),
            )
        ring(v, 2, 2, 45, 15, p.HAZARD, p.TAR)
    else:
        for i, (x, y) in enumerate(
            [(-9, 3)] if key == "board_free" else [(-24, -8), (20, 6), (-4, 14)]
        ):
            v(x, y, 15 + 6 * i, 32, 32, p.LINEN, 8 - 13 * i)
            v(x, y - 12, 19 + 6 * i, 6, 6, p.CAR_TEAL, round=True)
        if key == "board_claimed":
            v(25, -16, 34, 32, 10, p.HAZARD, -12)
            v(25, -16, 38, 16, 4, p.INK, -12)


def bed(v):
    v(0, 0, 6, 257, 134, p.WOOD_DARK)
    v(0, 0, 14, 241, 125, p.LINEN, depth=17)
    for x in [-125, 125]:
        plank(v, x, 0, 20, 136, 9, 90)
    v(-86, -4, 27, 54, 94, p.CAR_CREAM, -4, 18)
    v(-86, -7, 38, 42, 68, p.LINEN, -4, 6)
    v(38, 1, 30, 166, 135, p.CLOTH_BLUE, depth=19)
    for x, y, a in [
        (-15, 31, 19),
        (45, 33, -28),
        (74, -43, 29),
        (94, 2, 47),
        (21, -24, -53),
    ]:
        v(x, y, 40, 48, 9, p.DENIM, a, 5, round=True)
    v(-36, 1, 41, 38, 133, p.CAR_TEAL, 6, 15)
    for x in [-47, -27]:
        v(x, 0, 49, 3, 123, p.LINEN, 6)
    for y in [-32, -8, 16]:
        v(85, y, 44, 25, 22, p.CLOTH_BLUE, 13)
    v(80, 39, 46, 36, 22, p.CLOTH_BROWN, -11)
    for x in [70, 80, 90]:
        v(x, 39, 53, 2, 12, p.WOOD_PALE, -26)


def bench(v):
    for y in [-40, 0, 40]:
        plank(v, 0, y, 10, 257, 38, tone=p.WOOD_PALE if y == 0 else p.WOOD)
        for x in [-118, 118]:
            nail(v, x, y)
    # Vice, long wrench, hammer and a shallow box of fasteners.
    v(-85, 27, 20, 54, 39, p.STEEL_DARK)
    for x in [-99, -79]:
        v(x, 25, 26, 12, 48, p.STEEL, shine=57)
    v(-86, 31, 24, 68, 6, p.TAR)
    v(-22, -7, 22, 87, 9, p.STEEL, -19, shine=60)
    for x, y in [(-62, 7), (18, -21)]:
        ring(v, x, y, 26, 19, p.STEEL, p.WOOD)
    plank(v, 30, 14, 23, 74, 9, 30)
    v(61, 31, 30, 16, 43, p.STEEL_DARK, 30, shine=57)
    v(81, -23, 20, 69, 41, p.WOOD_DARK, 6)
    v(81, -23, 25, 59, 32, p.TAR, 6)
    for i in range(11):
        v(58 + i * 19 % 45, -33 + i * 9 % 21, 29 + i, 17, 4, p.STEEL, i * 33, shine=47)


def stash(v):
    for i in range(4):
        plank(v, 0, -36 + 24 * i, 12, 108, 23, tone=p.CAR_TEAL)
    for x in [-38, 38]:
        v(x, 0, 22, 13, 99, p.STEEL_DARK, shine=41)
        for y in [-38, -14, 14, 38]:
            nail(v, x, y, 28)
    v(0, 9, 22, 43, 52, p.LEATHER, depth=11)
    handle(v, 0, 41)
    v(0, 0, 31, 35, 27, p.PAINT_YELLOW, -4)
    v(0, 0, 36, 20, 6, p.TAR, -4)


def jaws(v, key):
    if key != "jaw_half":
        v(0, 0, 5, 111, 14, p.INK)
        ring(v, 0, 0, 11, 45, p.RUST, p.WOOD_DARK)
        for x in [-50, 50]:
            nail(v, x, 0)
    if key == "trap_plate":
        return
    for side in ([1] if key == "jaw_half" else [-1, 1]):
        reach = 0.16 if key.endswith("spent") else 1.0
        for i in range(13):
            a = pi * i / 12
            x, y = 40 * cos(a), 40 * side * sin(a) * reach
            v(x, y, 20, 16, 10, p.STEEL_DARK, i * 15 * side - 90, shine=45)
            v(x * 0.84, y * 0.84, 24, 16, 5, p.STEEL, i * 15 * side, shine=55)
            if i % 2 == 0:
                v(x * 0.72, y * 0.72, 29, 5, 5, p.LINEN, round=True)


def trap(v, key):
    spent = key.endswith("_spent")
    if key == "trap_rag":
        for x, y, a in [(-18, 1, 13), (10, 4, -21), (6, -14, 23), (-3, 16, 42)]:
            v(x, y, 12 + x / 7, 38, 19, p.CLOTH_GREEN if x < 0 else p.CLOTH_BROWN, a)
        v(1, 0, 24, 41, 9, p.LEATHER, 7)
        v(15, 5, 30, 11, 15, p.STEEL, 7)
    elif key.startswith("trap_jaws") or key in ("jaw_half", "trap_plate"):
        jaws(v, key)
    elif key.startswith("trap_spikes"):
        for i in range(3):
            y = (i - 1) * 34
            plank(v, 0, y, 8, 105, 24, 6 - i * 5)
            for x in [-39, -20, 0, 20, 39]:
                if spent:
                    v(x, y, 19, 17, 5, p.RUST, 26 + x)
                else:
                    ring(
                        v,
                        x,
                        y + x * sin((6 - i * 5) * pi / 180),
                        14,
                        13,
                        p.TAR,
                        p.STEEL,
                    )
                    v(x, y - 2, 24, 4, 7, p.LINEN, round=True)
    elif key == "trap_shock":
        v(-5, 0, 6, 89, 101, p.TAR)
        for x in [-43, 33]:
            v(x, 0, 10, 9, 92, p.STEEL)
        for y in range(-39, 40, 13):
            v(-5, y, 18, 80, 6, p.HAZARD, shine=41)
        v(43, 0, 23, 21, 46, p.CLOTH_GREEN)
        for y in [-12, 12]:
            nail(v, 43, y, 28)
    elif key.startswith("trap_fire"):
        v(0, 0, 9, 118, 4, p.STEEL_DARK, -45)
        for x in [-42, 42]:
            ring(v, x, -x, 12, 16, p.STEEL_DARK, p.WOOD)
        if spent:
            for i in range(14):
                a = tau * i / 14
                v(
                    26 * cos(a),
                    21 * sin(a),
                    14 + i,
                    19,
                    13,
                    p.INK if i % 3 else p.RUST,
                    i * 21,
                )
        else:
            v(0, 0, 17, 43, 59, p.RUST, -6, 12)
            v(0, 0, 28, 12, 56, p.HAZARD, -6)
            v(0, 1, 32, 41, 9, p.HAZARD, -6)
            ring(v, 10, -21, 38, 11, p.STEEL, p.TAR)
    else:
        raise ValueError(key)


def build(v, key):
    if key in ("board_free", "board_claimed", "board"):
        board(v, key)
    elif key.startswith("trap_") or key == "jaw_half":
        trap(v, key)
    else:
        {
            "generator": generator,
            "bed": bed,
            "uv_lamp": lamp,
            "radio_set": radio,
            "stove": stove,
            "workbench": bench,
            "stash": stash,
        }[key](v)


if __name__ == "__main__":
    render(37, "hideout", build)
