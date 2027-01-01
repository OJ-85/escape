"""Model studies for inventory pictures. Run in the ART-04 environment.

The photographs go through the same icon importer as the paintings. The camera
already projects the material sheet. Use its normals to bake upper left light.
"""

from math import cos, radians, sin
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np
from PIL import Image

from artgen import palette as p
from artgen.png import to_bytes
from paint import ROOT, install
from things.studio import Studio


class Icon:
    def __init__(self, studio, angle):
        self.studio = studio
        self.angle = angle

    def __call__(self, x, y, z, width, height, colour, angle=0, depth=6, rounded=False):
        a = radians(self.angle)
        metal = colour in (p.STEEL, p.REFLECTOR, p.STEEL_DARK)
        self.studio(
            4 * (x * cos(a) - y * sin(a)),
            4 * (x * sin(a) + y * cos(a)),
            4 * z,
            4 * width,
            4 * height,
            colour,
            angle=angle + self.angle,
            depth=4 * depth,
            shine=62 if metal else 8,
            round=rounded,
        )

    def rivet(self, x, y, z):
        self(x, y, z, 6, 6, p.STEEL_DARK, rounded=True)
        self(x, y, z + 2, 4, 4, p.REFLECTOR, rounded=True)


def lock_gun(draw):
    draw(-4, 10, 4, 53, 14, p.STEEL, 66)
    draw(-25, 8, 3, 42, 7, p.STEEL_DARK, 66)
    draw(34, -16, 5, 48, 4, p.REFLECTOR)
    draw(-16, -16, 8, 68, 32, p.STEEL, depth=12)
    draw(14, -16, 12, 12, 16, p.STEEL_DARK)
    draw(-31, -16, 14, 22, 22, p.STEEL_DARK, rounded=True)
    draw.rivet(-31, -16, 18)
    draw(-6, -16, 15, 20, 10, p.HAZARD)
    draw.rivet(2, 22, 8)


def nail_bat(draw):
    draw(-12, 0, 7, 118, 10, p.WOOD_PALE)
    draw(29, 0, 8, 89, 22, p.WOOD, depth=15, rounded=True)
    draw(51, 0, 9, 43, 21, p.WOOD_PALE, depth=14)
    draw(-50, 0, 9, 36, 12, p.STEEL_DARK)
    draw(-70, 0, 10, 7, 17, p.WOOD)
    for i in range(7):
        side = (-1) ** i
        x = 7 + 8 * i
        draw(x, 12 * side, 8, 3, 24, p.REFLECTOR, 6 * side)
        draw(x - 1, 23 * side, 8, 7, 3, p.STEEL)
        draw.rivet(x, side * 3, 16)


def reinforced_core(draw):
    draw(0, 0, 5, 115, 21, p.WOOD_PALE, depth=14)
    for sign in (-1, 1):
        draw(0, 13 * sign, 8, 94, 8, p.STEEL)
        draw(31 * sign, 0, 14, 16, 41, p.STEEL_DARK)
        draw(31 * sign, 0, 17, 10, 41, p.REFLECTOR)
        for y in (-10, 10):
            draw.rivet(31 * sign, y, 22)


def saw_axe(draw):
    draw(-10, 0, 6, 126, 14, p.WOOD_PALE, depth=12)
    draw(-53, 0, 8, 35, 16, p.LEATHER)
    for i in range(18):
        a = radians(20 * i)
        draw(35 + 32 * cos(a), 32 * sin(a), 13, 16, 8, p.REFLECTOR, 20 * i - 40)
    draw(35, 0, 17, 65, 65, p.STEEL, rounded=True)
    draw(35, 0, 20, 44, 44, p.REFLECTOR, rounded=True)
    draw(35, 0, 23, 19, 19, p.RUST, rounded=True)
    draw.rivet(35, 0, 28)


def suppressor(draw):
    draw(-54, 0, 5, 24, 17, p.STEEL)
    draw(5, 0, 8, 108, 29, p.STEEL_DARK, depth=23)
    for x in (-44, -36, -28, 38, 46, 54):
        draw(x, 0, 9, 5, 30, p.STEEL, depth=24)
    draw(58, 0, 10, 5, 27, p.RUBBER, depth=19)


def lockpick(draw):
    for i in range(16):
        a = radians(i * 22.5)
        draw(-42 + 12 * cos(a), 12 * sin(a), 4, 7, 4, p.REFLECTOR, i * 22.5 + 90)
    draw(-30, 0, 5, 28, 4, p.REFLECTOR, -30)
    draw(13, -7, 5, 68, 4, p.REFLECTOR)
    draw(50, -12, 5, 16, 4, p.REFLECTOR, -52)
    draw(12, 13, 5, 74, 5, p.STEEL)
    draw(49, 7, 5, 16, 5, p.STEEL, 90)


def pistol(draw):
    draw(-28, 16, 5, 28, 56, p.STEEL_DARK, 14)
    draw(-28, 19, 9, 21, 43, p.LEATHER, 14)
    draw.rivet(-31, 31, 13)
    draw(-7, 1, 4, 29, 4, p.STEEL)
    draw(6, -7, 4, 5, 19, p.STEEL)
    draw(-5, -12, 4, 4, 15, p.STEEL_DARK, 22)
    draw(-2, -20, 7, 81, 14, p.RUBBER)
    draw(0, -31, 10, 95, 18, p.STEEL, depth=10)
    draw(0, -37, 15, 88, 3, p.REFLECTOR)
    draw(40, -41, 12, 6, 6, p.STEEL_DARK)
    for x in range(-39, -15, 5):
        draw(x, -31, 16, 2, 14, p.STEEL_DARK, 10)


def pipe_bomb(draw):
    draw(-8, 0, 8, 82, 31, p.STEEL, depth=27)
    for sign in (-1, 1):
        draw(-8 + 40 * sign, 0, 12, 16, 40, p.STEEL_DARK, depth=33)
        draw(-8 + 16 * sign, 0, 14, 11, 33, p.LINEN, depth=24)
    for x, y, angle in [(42, -4, -42), (52, -11, -25), (61, -11, 32)]:
        draw(x, y, 14, 14, 4, p.WOOD_PALE, angle)


def shotgun(draw):
    draw(-51, 7, 5, 47, 17, p.WOOD_PALE, -12, depth=10)
    draw(-72, 11, 6, 6, 21, p.RUBBER, -7)
    draw(30, -5, 7, 93, 7, p.STEEL, depth=7)
    draw(31, 2, 6, 68, 6, p.STEEL_DARK)
    draw(-13, -2, 11, 36, 16, p.STEEL_DARK, depth=11)
    draw(-17, 7, 6, 15, 10, p.RUBBER, rounded=True)
    draw(31, 4, 9, 37, 12, p.WOOD_PALE, depth=11)
    for x in range(18, 46, 5):
        draw(x, 4, 14, 2, 10, p.WOOD_DARK, depth=2)


MODELS = {
    "weapons.shotgun": (shotgun, -40),
    "weapons.pistol": (pistol, -14),
    "weapons.pipe_bomb": (pipe_bomb, -35),
    "items.lockpick": (lockpick, -42),
    "arsenal.lock_gun": (lock_gun, -14),
    "arsenal.nail_bat": (nail_bat, -45),
    "arsenal.reinforced_core": (reinforced_core, -28),
    "arsenal.saw_axe": (saw_axe, -45),
    "arsenal.suppressor": (suppressor, -35),
}


def expose(studio):
    colour, normal, shine = studio.photograph("icons", 672, 672)
    nx, ny, nz = (np.asarray(normal, dtype=float) / 127.5 - 1).transpose(2, 0, 1)
    light = np.clip(-0.55 * nx + 0.64 * ny + 0.53 * nz, 0, 1)
    rgba = np.asarray(colour) / 255
    rgb = rgba[:, :, :3] * (0.75 + 0.68 * light[:, :, None])
    glint = np.clip(nz - 0.36 * nx + 0.4 * ny, 0, 1.12) ** 20
    rgb += (glint * np.asarray(shine) / 4900)[:, :, None]
    return Image.fromarray(to_bytes(np.dstack((rgb, rgba[:, :, 3]))))


if __name__ == "__main__":
    with TemporaryDirectory() as work:
        studio = Studio(Path(work) / "shot.exr", 680)
        for name, (model, angle) in MODELS.items():
            model(Icon(studio, angle))
            source = Path(work) / f"{name}.png"
            expose(studio).save(source)
            install(
                ROOT,
                "art_52",
                source,
                dict(
                    id=f"icon.{name}",
                    kind="icon",
                    allow=[],
                    date="2027-01-01",
                    tool="Blender Cycles",
                    prompt=f"art_52.py {model.__name__}, {angle} degrees",
                    references=[
                        "docs/art/reference/materials.jpg",
                        "assets/generated/painted/icon/items/claw_hammer.png",
                    ],
                ),
            )
