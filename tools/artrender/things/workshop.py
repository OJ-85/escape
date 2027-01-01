"""ART-36. Doors, loose hardware, cupboards and level transitions."""

from math import cos, sin, tau

from artgen import palette as p
from things.studio import render


def nail(v, x, y, z=24):
    v(x, y, z, 5, 5, p.INK, round=True)
    v(x - 0.5, y - 0.5, z + 2, 3.8, 3.8, p.STEEL, shine=72, round=True)


def plank(v, x, y, z, w, h, angle=0, tone=p.WOOD):
    v(x, y, z, w, h, tone, angle, depth=7)
    for dx, dy, length in [
        (-0.18, -0.21, 0.38),
        (0.26, 0.17, 0.27),
        (-0.28, 0.25, 0.13),
    ]:
        v(
            x + w * dx * cos(angle * tau / 360) - h * dy * sin(angle * tau / 360),
            y + h * dy * cos(angle * tau / 360) + w * dx * sin(angle * tau / 360),
            z + 4,
            w * length,
            1.3,
            p.WOOD_DARK,
            angle + 1,
            round=True,
        )


def door(v, key):
    steel = key == "door_metal"
    slim = key == "door_wood"
    if key in ("door_broken", "door_scrap"):
        for i, (x, y, length, a) in enumerate(
            [
                (-51, 0, 30, 6),
                (-16, 30, 48, -34),
                (10, -22, 69, 32),
                (36, 19, 45, 73),
                (53, -6, 16, -32),
            ]
        ):
            if key == "door_scrap":
                v(x, y, 10 + i, length, 18, p.STEEL_DARK, a, shine=60)
                v(x, y + 3, 15 + i, length * 0.82, 5, p.STEEL, a - 4, shine=74)
            else:
                plank(v, x, y, 10 + i, length, 13, a)
                v(x - 2, y - 3, 19 + i, length - 2, 3, p.WOOD_PALE, a - 9)
        nail(v, -60, 0)
        return
    v(0, 0, 8, 127, 19 if slim else 26, p.STEEL_DARK if steel else p.WOOD_DARK)
    for x in [-42, 0, 42]:
        if steel:
            v(x, 0, 15, 39, 22, p.STEEL, shine=47)
            v(x, 0, 19, 32, 8, p.STEEL_DARK, shine=38)
            nail(v, x - 13, 0)
        else:
            plank(
                v, x, 0, 15, 40, 16 if slim else 23, tone=p.WOOD if x else p.WOOD_PALE
            )
    v(-59, 0, 23, 11, 22, p.STEEL_DARK, shine=51)
    nail(v, -59, 0, 28)
    for d in (-1, 1):
        y = d * (10 if slim else 16)
        v(50, y * 0.68, 23, 8, 15, p.STEEL_DARK, shine=48)
        v(47, y, 27, 19, 7, p.HAZARD, shine=65)
        v(46, y - 1, 31, 13, 2, p.REFLECTOR, shine=88)


def window(v, key):
    if key == "window_frame":
        v(0, 0, 5, 124, 27, p.WOOD_DARK)
        for x in [-30, 30]:
            v(x, 0, 10, 54, 14, p.GLASS, shine=99)
            v(x + 8, 0, 14, 4, 15, p.REFLECTOR, 34, shine=90)
        return
    v(0, 0, 5, 126, 126, p.CONCRETE)
    v(0, 0, 10, 112, 112, p.WOOD_PALE)
    v(0, 0, 15, 96, 96, p.INK)
    for d in [-1, 1]:
        for e in [-1, 1]:
            x, y = d * 23, e * 23
            nail(v, 51 * d, 51 * e)
            if key == "window":
                v(x, y, 20, 39, 39, p.GLASS, shine=95)
                v(x + 3, y, 24, 5, 38, p.STEEL, 32, shine=88)
                v(x - 5, y, 24, 2, 32, p.REFLECTOR, 32, shine=100)
            else:
                for i in range(6):
                    a = i * tau / 6 + d * 2 + e
                    x0, y0 = x + 17 * sin(a), y + 17 * cos(a)
                    size = 14 + 9 * sin(a * 2 + e)
                    v(x + d * 18, y0, 19 + i, size, 5, p.GLASS, 37 * sin(a), shine=91)
                    v(
                        x0,
                        y + e * 18,
                        23 + i,
                        4,
                        26 - size,
                        p.STEEL,
                        36 * cos(a),
                        shine=87,
                    )
                    if i % 2:
                        v(
                            x0,
                            y + e * 16,
                            31,
                            1.8,
                            22 - size * 0.8,
                            p.REFLECTOR,
                            36 * cos(a) + 6,
                            shine=100,
                        )
    for x, y, a in [
        (-14, 6, -34),
        (-29, 13, 35),
        (9, -19, 8),
        (20, 21, 59),
        (26, 16, -14),
    ]:
        if key == "window_smashed":
            v(x, y, 21, 6, 14, p.GLASS, a, shine=95)
            v(x + 1, y + 1, 26, 2, 11, p.STEEL, a + 11, shine=98)
    if key == "window":
        for a in [0, 90]:
            plank(v, 0, 0, 27, 101, 7, a, tone=p.WOOD_PALE)
        nail(v, 0, 0, 33)


def hardware(v, key):
    if key == "padlock":
        for w, tone, z in [(28, p.INK, 4), (22, p.STEEL, 8), (10, p.INK, 13)]:
            v(0, -8, z, w, 33 if w != 10 else 22, tone, round=True, shine=60)
        v(0, 8, 18, 42, 33, p.INK)
        v(0, 8, 22, 35, 27, p.HAZARD, shine=44)
        v(0, 5, 26, 10, 10, p.INK, round=True)
        v(0, 12, 26, 5, 10, p.INK)
    elif key == "split":
        for x, y, a in [(-9, -7, 26), (1, -2, -18), (7, 5, 60), (-6, 7, -46)]:
            v(x, y, 7, 18, 6, p.WOOD_PALE, a)
            v(x + 1, y - 1, 11, 19, 4, p.INK, a)
    elif key == "dent":
        for x, y, z, w, h, tone in [
            (0, 0, 5, 32, 23, p.STEEL),
            (1, 1, 10, 26, 19, p.INK),
            (-2, 0, 15, 19, 13, p.STEEL_DARK),
        ]:
            v(x, y, z, w, h, tone, 14, shine=58, round=True)
    elif key == "shard":
        v(0, 0, 6, 20, 10, p.GLASS, -22, shine=86)
        v(-1, -1, 10, 16, 3, p.REFLECTOR, -34, shine=100)
    elif key == "sliver":
        plank(v, 0, 0, 10, 57, 15)
        for y, a in [(-5, 5), (2, -9), (6, -3)]:
            v(18, y, 17, 31, 4, p.WOOD_PALE, a)
        nail(v, -20, 0)
    elif key in ("barricade", "board"):
        for i, (y, a) in enumerate(
            [(-16, -4), (16, 4), (0, -6)] if key == "barricade" else [(0, 0)]
        ):
            plank(
                v, 0, y, 10 * i + 9, 136, 18, a, tone=p.WOOD if i != 1 else p.WOOD_PALE
            )
            for x in [-53, 53]:
                nail(v, x, y + x * sin(a * tau / 360), 10 * i + 15)
    else:
        raise ValueError(key)


def handle(v, x, y, z=34):
    for side in (-1, 1):
        v(x + side * 11, y, z, 6, 12, p.INK)
    v(x, y, z + 6, 30, 8, p.HAZARD, shine=50)
    v(x, y - 2, z + 9, 22, 2, p.REFLECTOR, shine=76)


def stores(v, key):
    if key == "goods":
        v(-17, 5, 10, 26, 38, p.CLOTH_GREEN, -5, 12)
        v(-17, 5, 18, 8, 38, p.LINEN, -5)
        v(10, -11, 11, 24, 27, p.WOOD_PALE, 12, 9)
        v(17, 12, 20, 25, 25, p.RUST, depth=12, round=True)
        v(17, 12, 28, 18, 18, p.STEEL, round=True, shine=55)
        nail(v, 17, 12, 31)
    elif key in ("drawer", "container_shelf"):
        v(0, 0, 9, 108, 54, p.STEEL, shine=42)
        v(0, 0, 14, 100, 44, p.INK)
        if key == "container_shelf":
            for i, tone in enumerate(
                [p.WOOD, p.CLOTH_BLUE, p.WOOD_PALE, p.CLOTH_GREEN]
            ):
                v(-34 + i * 22, -4, 20, 19, 30, tone, 4 - i * 5)
                v(-34 + i * 22, -2, 25, 12, 4, p.LINEN, 4 - i * 5)
            v(0, 22, 19, 104, 10, p.STEEL, shine=47)
            handle(v, 0, 28)
    elif key == "cabinet_leaf":
        v(0, 0, 15, 88, 13, p.STEEL, shine=42)
        v(-6, 0, 21, 62, 7, p.STEEL_DARK, shine=34)
        handle(v, 23, 4)
    elif key in ("container_locker", "container_fridge"):
        cold = key == "container_fridge"
        tone = p.CAR_CREAM if cold else p.CLOTH_BLUE
        v(0, -1, 7, 92, 91, p.STEEL_DARK)
        v(0, -3, 15, 87, 82, tone, depth=12, shine=38)
        v(0, 32, 22, 88, 6, p.TAR)
        if cold:
            for x, y, a in [(-18, -16, -7), (-8, 0, 9)]:
                v(x, y, 23, 23, 27, p.LINEN, a)
                v(x - 4, y - 8, 28, 8, 8, p.CAR_TEAL, round=True)
        else:
            for y in [-22, -10, 2]:
                v(1, y, 23, 48, 7, p.STEEL_DARK)
                v(1, y - 2, 26, 42, 3, p.STEEL, shine=39)
            for x in [-35, 35]:
                nail(v, x, -34)
        handle(v, -18, 42)
    elif key == "container_safe":
        v(0, 0, 8, 99, 94, p.TAR)
        v(0, 0, 15, 93, 88, p.STEEL, shine=43)
        v(1, 0, 20, 80, 74, p.STEEL_DARK)
        for y in [-24, 24]:
            v(-42, y, 27, 13, 22, p.STEEL, shine=51)
        for i, col in enumerate([p.INK, p.STEEL, p.TAR]):
            v(-8, 0, 28 + 5 * i, 42 - 10 * i, 42 - 10 * i, col, round=True, shine=45)
        for i in range(8):
            a = i * tau / 8
            v(-8 + 16 * cos(a), 16 * sin(a), 42, 4, 4, p.LINEN)
        v(26, 0, 30, 10, 34, p.HAZARD, shine=57)
    elif key == "container_trash":
        for z, r, tone in [
            (6, 99, p.INK),
            (12, 93, p.STEEL),
            (17, 84, p.CLOTH_GREEN),
            (23, 70, p.STEEL_DARK),
        ]:
            v(0, 0, z, r, r, tone, round=True, shine=39)
        for i in range(8):
            a = i * tau / 8
            v(26 * cos(a), 26 * sin(a), 28, 11, 5, p.STEEL, i * 45, shine=50)
        handle(v, 0, 0)
    elif key == "bin_round":
        v(0, 0, 6, 98, 98, p.STEEL, round=True, shine=45)
        v(0, 0, 12, 89, 89, p.CLOTH_GREEN, round=True)
        v(0, 0, 18, 80, 80, p.INK, round=True)
    elif key == "safe_inside":
        v(0, 0, 7, 99, 94, p.TAR)
        v(0, 0, 12, 93, 88, p.STEEL, shine=48)
        v(0, 0, 17, 78, 76, p.INK)
        for y in [-24, 24]:
            v(-42, y, 27, 13, 22, p.STEEL, shine=51)
    elif key == "bin_inside":
        v(0, 0, 7, 96, 92, p.WOOD_DARK)
        v(0, 0, 13, 85, 81, p.INK)
        for x in [-46, 46]:
            nail(v, x, -34)
            nail(v, x, 34)
    elif key == "container":
        v(0, 0, 10, 97, 96, p.WOOD_DARK)
        for x in [-23, 23]:
            v(x, 0, 16, 43, 91, p.WOOD_PALE)
        v(0, 0, 24, 15, 93, p.GRASS_DRY)
        v(-23, -19, 23, 25, 18, p.LINEN, 5)
        handle(v, 0, 43)
    elif key in ("crate", "container_crate", "table"):
        table = key == "table"
        v(0, 0, 7, 107, 86 if table else 103, p.WOOD_DARK)
        for i in range(5):
            plank(
                v,
                -40 + 20 * i,
                0,
                15,
                80 if table else 98,
                19,
                90,
                p.WOOD_PALE if i in (0, 3) else p.WOOD,
            )
        for y in [-35, 35]:
            if not table:
                plank(v, 0, y, 24, 105, 14)
            for x in [-42, 42]:
                nail(v, x, y, 31)
        if not table:
            plank(v, -1, 0, 24, 103, 14, 30, p.WOOD_PALE)
            if key == "container_crate":
                handle(v, 0, 47)
    else:
        raise ValueError(key)


def access(v, key):
    if key in ("link_ladder", "link_stairs"):
        steps = key == "link_stairs"
        w = 110 if steps else 54
        v(0, 0, 6, w, 118, p.INK)
        for i in range(7):
            y = 17 * i - 51
            tone = (
                [
                    p.LINEN,
                    p.WOOD_PALE,
                    p.CONCRETE,
                    p.GRAVEL,
                    p.STEEL,
                    p.STEEL_DARK,
                    p.TAR,
                ][i]
                if steps
                else p.STEEL
            )
            v(0, y, 12, w, 15 if steps else 8, tone, shine=10 if steps else 54)
            v(0, y - 3, 16, w - 7, 2, p.GRAVEL if steps else p.REFLECTOR)
        for x in [-w / 2, w / 2]:
            v(x, 0, 22, 10, 123, p.STEEL, shine=42)
            for y in [-51, 51]:
                v(x, y, 26, 12, 17, p.HAZARD)
                nail(v, x, y, 30)
    elif key in ("link_hatch", "hatch_well"):
        v(0, 0, 8, 109, 109, p.STEEL_DARK)
        v(0, 0, 14, 98, 98, p.INK)
        if key == "link_hatch":
            v(0, 0, 21, 92, 92, p.STEEL, shine=40)
            for x in range(-32, 33, 16):
                for y in range(-32, 33, 16):
                    v(x, y, 26, 12, 4, p.STEEL_DARK, 35 if x % 32 else -35, shine=65)
            handle(v, 22, 0)
        else:
            for y in [-34, -18, -2]:
                v(0, y, 20, 58, 8, p.STEEL_DARK if y > -30 else p.STEEL)
        for y in [-32, 32]:
            v(-48, y, 28, 13, 20, p.RUST)
            nail(v, -48, y, 32)
    elif key == "backpack":
        for x in [-27, 27]:
            v(x, 14, 10, 25, 76, p.LEATHER, x / 2, 12)
            v(x, 29, 17, 12, 34, p.INK, x / 2)
            v(x, 9, 18, 28, 19, p.CLOTH_GREEN)
        v(0, -8, 20, 64, 76, p.CLOTH_GREEN, depth=26)
        v(0, -4, 37, 48, 53, p.LEATHER, depth=9)
        v(0, -15, 43, 48, 28, p.CLOTH_BROWN, depth=9)
        for x in [-15, 15]:
            v(x, -3, 51, 7, 48, p.WOOD_PALE)
            v(x, 4, 55, 11, 9, p.STEEL, shine=45)
        handle(v, 0, -42, 35)


def build(v, key):
    if key.startswith("door"):
        door(v, key)
    elif key.startswith("window"):
        window(v, key)
    elif key.startswith("link_") or key in ("hatch_well", "backpack"):
        access(v, key)
    elif key.startswith("container") or key in (
        "crate",
        "table",
        "drawer",
        "cabinet_leaf",
        "goods",
        "bin_inside",
        "bin_round",
        "safe_inside",
    ):
        stores(v, key)
    else:
        hardware(v, key)


if __name__ == "__main__":
    render(36, "things", build)
