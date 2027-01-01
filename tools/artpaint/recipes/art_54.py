"""Overhead equipment studies in the same studio as ART-52. Leave lighting to Godot."""

from pathlib import Path
from tempfile import TemporaryDirectory

from art_52 import Icon
from artgen import palette as p
from paint import ROOT, install
from things.studio import Studio


def machete(d):
    d(-36, 0, 5, 42, 13, p.LEATHER)
    for x in (-50, -26):
        d.rivet(x, 0, 8)
    d(16, 0, 5, 66, 13, p.STEEL)
    d(21, 6, 8, 74, 3, p.REFLECTOR)
    d(41, -2, 6, 28, 17, p.STEEL, -6)
    d(54, -3, 5, 7, 16, p.STEEL, -23)


def hatchet(d):
    d(0, -3, 6, 82, 9, p.WOOD_PALE)
    d(-23, -3, 9, 36, 12, p.LEATHER)
    for x in range(-39, -5, 6):
        d(x, -3, 13, 2, 12, p.WOOD, -12, depth=2)
    d(26, -3, 11, 18, 30, p.STEEL_DARK)
    d(26, 10, 12, 24, 14, p.STEEL)
    d(26, 17, 15, 29, 6, p.REFLECTOR)
    d.rivet(26, -3, 14)


def nail_bat(d):
    d(-12, 0, 5, 97, 8, p.WOOD)
    d(25, 0, 8, 78, 17, p.WOOD_PALE, rounded=True)
    d(-43, 0, 9, 33, 11, p.STEEL_DARK)
    d(-60, 0, 10, 5, 15, p.WOOD)
    for i in range(7):
        side = (-1) ** i
        x = 1 + 9 * i
        d(x, 7 * side, 6, 2, 16, p.REFLECTOR, 7 * side)
        d(x - 1, 15 * side, 6, 5, 2, p.STEEL)
        d.rivet(x, side * 2, 11)


def pistol(d):
    d(0, 0, 5, 40, 11, p.STEEL)
    d(-13, 0, 9, 12, 12, p.RUBBER)
    d(3, 0, 8, 12, 6, p.STEEL_DARK)
    d(16, 0, 9, 4, 6, p.REFLECTOR)
    d(-11, 0, 13, 3, 5, p.PAINT)


def long_arm(d):
    d(-16, 0, 5, 91, 8, p.WOOD)
    d(-45, 0, 6, 39, 13, p.WOOD_PALE, rounded=True)
    d(-60, 0, 10, 4, 13, p.LEATHER)
    d(31, 0, 8, 66, 6, p.STEEL)
    d(-15, 0, 10, 31, 10, p.STEEL_DARK)
    d(-12, 0, 14, 14, 4, p.STEEL)


def rifle(d):
    long_arm(d)
    d(20, 0, 10, 90, 4, p.STEEL)
    d(8, 0, 13, 38, 9, p.WOOD)
    d(-14, 5, 15, 4, 8, p.REFLECTOR)
    d(-12, 0, 17, 31, 6, p.RUBBER)
    for x in (-26, -21, 2):
        d(x, 0, 17, 3, 9, p.STEEL)


def shotgun(d):
    long_arm(d)
    d(18, 0, 12, 26, 14, p.WOOD_PALE)
    for x in range(8, 30, 4):
        d(x, 0, 16, 2, 14, p.WOOD_DARK, depth=2)
    d(59, 0, 11, 4, 9, p.STEEL_DARK)


def crossbow(d):
    d(-6, 0, 6, 95, 9, p.WOOD)
    d(-36, 0, 7, 36, 13, p.WOOD_PALE, rounded=True)
    for side in (-1, 1):
        d(30, 20 * side, 10, 7, 47, p.STEEL_DARK, 20 * side)
        d(23, 41 * side, 12, 7, 6, p.PAINT)
        d(9, 21 * side, 8, 2, 51, p.LINEN, -34 * side)
        d(42, 6 * side, 7, 21, 3, p.STEEL)
    d(52, 0, 7, 3, 15, p.STEEL)
    d(17, 0, 15, 49, 3, p.REFLECTOR)
    d(-2, 0, 17, 6, 6, p.HAZARD)


if __name__ == "__main__":
    with TemporaryDirectory() as work:
        studio = Studio(Path(work) / "hand.exr", 672)
        for model in (machete, hatchet, nail_bat, pistol, rifle, shotgun, crossbow):
            name = model.__name__
            group = "arsenal" if model in (machete, hatchet, nail_bat) else "weapons"
            model(Icon(studio, 0))
            source = Path(work) / f"{name}.png"
            studio.photograph(name, 656, 656)[0].save(source)
            install(
                ROOT, "art_54", source,
                dict(
                    id=f"sprite.weapons.{name}", kind="prop", allow=[],
                    date="2027-01-01", tool="Blender Cycles",
                    margin=2, lift=6, grain=4, shine=0.52, cutoff=80,
                    prompt=f"art_54.py {name}, overhead camera",
                    references=[
                        "docs/art/reference/materials.jpg",
                        f"assets/generated/painted/icon/{group}/{name}.png",
                    ],
                ),
            )
