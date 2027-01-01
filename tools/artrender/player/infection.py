"""ART-45. Mitts, exposed knuckles and a hood over the line worker's hard hat."""

from artgen import palette as p
from things.studio import render


def hand(v, kind):
    glove = kind == "gauntlet"
    long = kind == "claws"
    palm = p.CAR_TEAL if glove else p.SKIN
    v(-2, 0, 10, 25, 22, p.RUBBER if glove else p.BRUISE, depth=16, round=True)
    v(-1, 0, 15, 23, 21, palm, depth=12, round=True)
    v(3, -9, 20, 15, 7, palm, -24, depth=6, round=True)
    for i, length in enumerate([20, 22, 21, 17]):
        y = 5 * i - 7
        sweep = (i - 1.5) * 10
        v(6, y, 19, length - 2, 5, palm, sweep, depth=7, round=True)
        if glove:
            v(8, y, 23, 4, 4, p.CLOTH_GREEN, sweep, round=True)
        else:
            v(4, y, 22, length - 4, 4.5, p.BLOOD_DARK, sweep, round=True)
            v(5, y, 24, length - 5, 3.5, p.BONE, sweep, round=True)
            if long:
                v(17, y * 1.5, 24, length - 3, 4, p.BONE, sweep * .6, round=True)
                v(23, y * 1.6, 25, 8, 3, p.BONE_SHADE, 18, round=True)
    if glove:
        v(-9, 0, 23, 8, 23, p.RUBBER)
        v(-8, 0, 26, 4, 22, p.REFLECTOR, shine=57)
        v(-1, 0, 24, 6, 14, p.CAR_TEAL)
    else:
        v(-6, 2, 23, 10, 3, p.BONE_SHADE, 14, round=True)
        v(-7, -4, 22, 12, 2, p.BLOOD, -20, round=True)


def hood(v, split):
    v(-1, 0, 16, 63, 54, p.RUBBER, depth=30, round=True)
    v(-4, 0, 25, 57, 52, p.CLOTH_BLUE, depth=33, round=True)
    for s in (-1, 1):
        v(-13, 18*s, 26, 42, 16, p.RUBBER, 22*s, depth=12, round=True)
        v(-15, 16*s, 31, 35, 14, p.CAR_TEAL, 21*s, depth=10, round=True)
        v(14, 14*s, 35, 13, 23, p.LEATHER, 36*s, depth=9, round=True)
        v(16, 14*s, 39, 5, 21, p.HELMET, 34*s, round=True)
        v(23, 11*s, 20, 10, 7, p.JACKET_DARK, 15*s, round=True)
    v(24, 0, 29, 8, 15, p.INK, depth=6)
    v(27, 0, 32, 3, 9, p.REFLECTOR, shine=82)
    v(-5, 0, 41, 47, 3, p.RUBBER, round=True)
    for x in range(-23, 17, 7):
        v(x, 0, 44, 3, 1.5, p.BONE_SHADE)
    if split:
        v(-5, 0, 44, 43, 16, p.BLOOD_DARK, round=True)
        for i, x in enumerate(range(-21, 18, 8)):
            for s in (-1, 1):
                v(x, 8*s, 46, 7, 26-i*2, p.BONE_SHADE, -36*s, depth=8, round=True)
                v(x+1, 9*s, 49, 5, 23-i*2, p.BONE, -36*s, depth=5, round=True)


def build(v, name):
    if name in ("hood", "split"):
        hood(v, name == "split")
    else:
        hand(v, name)


if __name__ == "__main__":
    render(45, "viral", build)
