"""ART-22. Five separately lit pieces per outfit, in the player's joint coordinates."""

import hashlib
import json
from math import cos, radians, sin, tau
from pathlib import Path
from tempfile import TemporaryDirectory

import camera
from mathutils import Quaternion, Vector

from artgen import palette as p
from artgen.__main__ import IMPORT, MATERIAL
from atlas import CHANNELS

ROOT = Path(__file__).resolve().parents[3]
# Width, length, pivot x, pivot y, as on the original survivor.
PARTS = dict(
    torso=(80, 112, 40, 56),
    head=(64, 64, 32, 32),
    leg=(64, 32, 14, 16),
    arm_lower=(60, 32, 14, 16),
    arm_upper=(56, 32, 14, 16),
)

# Coat, accent, hair, trousers, head treatment. 'survivor' stays the default traveller.
SETS = dict(
    nurse=(p.CAR_TEAL, p.BONE, p.RUBBER, p.CLOTH_BLUE, "wrap"),
    mechanic=(p.DENIM, p.HAZARD, p.STEEL, p.CLOTH_BLUE, "bald"),
    runner=(p.BRICK, p.HELMET, p.LEATHER, p.TAR, "braid"),
    custodian=(p.CLOTH_BLUE, p.REFLECTOR, p.INK, p.DENIM, "curls"),
    clerk=(p.LINO, p.LINEN, p.WOOD, p.CLOTH_BROWN, "cap"),
    parish=(p.BRUISE, p.BONE, p.BONE_SHADE, p.CLOTH_BROWN, "curls"),
    farmer=(p.CLOTH_GREEN, p.GRASS_DRY, p.WOOD_DARK, p.DENIM, "straw"),
    office=(p.STEEL_DARK, p.BONE, p.LEATHER, p.STEEL_DARK, "part"),
    teacher=(p.CAR_CREAM, p.CAR_TEAL, p.RUBBER, p.CLOTH_BLUE, "knot"),
    survivor=(p.CLOTH_GREEN, p.CAR_CREAM, p.REFLECTOR, p.TAR, "curls"),
    youth=(p.JACKET, p.CAR_TEAL, p.RUBBER, p.DENIM, "curls"),
    elder=(p.CLOTH_BROWN, p.LINEN, p.BONE, p.GRAVEL, "thin"),
)
# Variations keep a shared cut but change the head, surfaces and cuffs.
VARIANTS = dict(
    keeper=("custodian", p.STEEL, p.LINEN, p.WOOD_PALE, "thin"),
    repair=("mechanic", p.CLOTH_BLUE, p.PAINT_YELLOW, p.STEEL, "part"),
    frost=("nurse", p.STEEL, p.REFLECTOR, p.INK, "curls"),
    raman=("nurse", p.CLOTH_BLUE, p.CAR_TEAL, p.RUBBER, "braid"),
    lineman=("mechanic", p.GRASS, p.PAINT_YELLOW, p.WOOD_DARK, "hardhat"),
    courier=("runner", p.CLOTH_GREEN, p.REFLECTOR, p.WOOD_DARK, "cap"),
    usher=("clerk", p.CLOTH_BLUE, p.PAINT_YELLOW, p.STEEL, "knot"),
    hunter=("elder", p.CLOTH_GREEN, p.WOOD_PALE, p.BONE, "cap"),
    orchard=("farmer", p.BRICK, p.CAR_CREAM, p.WOOD_DARK, "cap"),
    student=("youth", p.CLOTH_BLUE, p.LINEN, p.WOOD, "part"),
)


class Tailor:
    def __init__(self, studio, look):
        self.studio = studio
        self.name = look
        if look in VARIANTS:
            look, self.coat, self.trim, self.hair, self.style = VARIANTS[look]
            self.pants = SETS[look][3]
        else:
            self.coat, self.trim, self.hair, self.pants, self.style = SETS[look]
        self.cut = look
        self.skin = p.WOOD if self.name in ("frost", "raman", "usher", "teacher") else p.SKIN

    def shape(self, x, y, z, a, b, c, colour, angle=0, box=False, shine=7):
        self.studio.volume(
            self.part,
            Vector((x, y, z)) / 128,
            (a / 128, b / 128, c / 128),
            colour,
            cell=5 if shine > 30 else 3,
            rotation=Quaternion((0, 0, 1), radians(angle)),
            box=box,
            shine=shine,
        )

    def head(self):
        v, h = self.shape, self.hair
        v(2, 0, 14, 16, 15, 12, self.skin)
        v(18, 0, 16, 5, 4, 4, self.skin)
        for side in (-1, 1):
            v(2, side * 14, 15, 4, 3, 4, self.skin)
        v(-3, 0, 19, 17, 16, 12, h)
        if self.style in ("curls", "knot"):
            for i in range(13):
                angle = tau * i / 13
                v(-3 + 12 * cos(angle), 12 * sin(angle), 26, 5 + i % 3, 5, 5, h)
            if self.style == "knot":
                v(-19, -3, 31, 9, 10, 7, self.trim)
                v(-20, -3, 35, 8, 8, 7, h)
        if self.style in ("cap", "straw", "hardhat"):
            wide = self.style == "straw"
            colour = p.WOOD_PALE if wide else self.trim if self.style == "hardhat" else self.coat
            v(1 if wide else 12, 0, 25, 27 if wide else 16, 27 if wide else 17, 4, colour)
            v(-1, 0, 29, 19, 19, 6, p.LEATHER)
            v(-1, 0, 32, 17, 17, 10, colour)
            band = p.WOOD if wide else p.STEEL_DARK if self.style == "hardhat" else p.CLOTH_BLUE
            for side in (-1, 1):
                v(-1, side * 8, 39, 12, 1, 1, band, side * 24)
            v(-1, 0, 39, 15, 2, 3, colour)
            v(21, 0, 29, 1, 11, 1, band)
            v(-2, 0, 42, 3, 3, 2, p.STEEL, shine=45)
        if self.style == "wrap":
            v(-5, 0, 26, 18, 19, 10, p.GLASS)
            v(8, 0, 27, 4, 17, 5, self.trim)
            v(-18, 10, 25, 11, 6, 6, p.TAR, -35)
        if self.style == "braid":
            for i in range(5):
                v(-10 - i * 3, 5 + i * 3, 28 - i, 6, 5, 5, h if i != 3 else self.trim, 35)
        if self.style in ("thin", "bald"):
            v(2, 0, 27, 12, 11, 7, self.skin)
        if self.style in ("thin", "part", "bald", "braid", "wrap"):
            for i in range(-2, 3):
                if abs(i) < 2 and self.style in ("thin", "bald"):
                    continue
                v(
                    -4,
                    i * 6,
                    28 - abs(i) * 2,
                    13,
                    3,
                    3,
                    p.GLASS if self.style == "wrap" else h,
                    -i * 9 - 8,
                )
        if self.cut in ("elder", "clerk", "teacher") or self.name == "frost":
            v(16, 0, 24, 1, 14, 1, p.STEEL, shine=62)
            for s in (-1, 1):
                v(17, s * 8, 25, 2, 5, 2, p.GLASS, shine=72)

    def torso(self):
        v, k, cloth, edge = self.shape, self.cut, self.coat, self.trim
        slim = k in ("runner", "youth")
        v(-2, 0, 19, 17 if slim else 23, 34 if slim else 39, 14, cloth, box=True)
        for s in (-1, 1):
            v(1, s * 29, 23, 16 if slim else 20, 10 if slim else 14, 12, cloth, -s * 16)
            v(2, s * 25, 33, 13, 2, 2, edge, -s * 18)
            v(-10, s * 31, 33, 8, 1, 1, p.TAR, -s * 16)
            v(-7, s * 31, 34, 2, 1.3, 1.2, p.STEEL, shine=45)
        v(0, 0, 31, 18, 20, 7, edge)
        v(-20 if not slim else -13, 0, 33, 1, 19, 1, p.LEATHER, box=True)
        if k in ("nurse", "parish", "mechanic"):
            apron = edge if k == "parish" else p.DENIM if k == "mechanic" else cloth
            v(11, 0, 35, 12, 22, 4, apron, box=True)
            for s in (-1, 1):
                v(-3, s * 19, 36, 20, 3, 2, edge, -s * 17)
            if k == "nurse":
                v(-19, -21, 38, 12, 13, 6, p.LINEN, box=True)
                for angle in (0, 90):
                    v(-19, -21, 45, 8, 2.5, 1, p.CLOTH_GREEN, angle, True)
            if k == "parish":
                for s in (-1, 1):
                    v(-24, 7 * s, 37, 10, 5, 3, p.LINEN, s * 32)
                v(-21, 0, 40, 4, 4, 4, p.BONE)
            if k == "mechanic":
                for i in range(3):
                    v(-18 + i * 5, 25 - i, 36, 2, 10, 2, p.STEEL, -12, True, 55)
                v(-13, 19, 39, 10, 5, 3, p.LEATHER, -12, True)
        if k in ("clerk", "office", "teacher"):
            for s in (-1, 1):
                v(12, s * 15, 36, 14, 5, 3, edge, -s * 34, True)
            v(19, 0, 37, 10, 3, 2, p.BRICK, box=True)
            if k == "clerk":
                for i in range(3):
                    v(6 + i * 4, 25, 36, 1.4, 8, 1, p.PAINT_YELLOW if i == 0 else p.BONE, 20, True)
        if k in ("runner", "survivor", "teacher", "youth"):
            v(-9, 0, 34, 5, 40, 3, p.LEATHER, 22, True)
            x, y = (-21, -13) if k == "runner" else (-20, 16)
            v(x, y, 37, 12, 16, 7, p.WOOD, box=True)
            v(x - 4, y, 42, 8, 15, 4, edge, box=True)
            v(x + 3, y, 46, 5, 3, 2, p.LEATHER, box=True)
            v(x + 4, y, 48, 2, 2, 1, p.STEEL, shine=55)
            if k == "survivor":
                v(-26, -13, 36, 10, 15, 8, edge, box=True)
                for n in (-20, -6):
                    v(-26, n, 43, 10, 2, 2, p.LEATHER)
        if k == "custodian":
            for i in range(6):
                v(
                    -22 + 6 * cos(tau * i / 6),
                    21 + 6 * sin(tau * i / 6),
                    37,
                    4,
                    2,
                    2,
                    p.STEEL,
                    60 * i,
                    True,
                    55,
                )
            for y in (16, 21, 26):
                v(-29, y, 38, 8, 1.5, 2, p.PAINT_YELLOW, y - 21, True, 45)
        if k in ("farmer", "elder"):
            for y in (-30, -24, 24, 30):
                v(0, y, 35, 16, 2, 2, edge, -10)
            v(-21, 0, 35, 7, 28, 5, cloth)

    def limb(self):
        v, k = self.shape, self.cut
        w = 8 if k == "youth" else 9 if k == "runner" else 11
        if self.part == "leg":
            v(8, 0, 15, 19, w, 10, self.pants, box=True)
            v(26, 0, 21, 14, w - 1, 8, p.RUBBER if k == "mechanic" else p.LEATHER, box=True)
            v(6, 1, 25, 5, 6, 1, self.coat, 16, True)
            v(6, 5, 27, 5, 1, 1, self.trim, 16)
            for x in (20, 24, 28):
                v(x, 0, 28, 1, 6, 1, p.DIRT, 12)
        elif self.part == "arm_upper":
            v(12, 0, 18, 23, w, 11, self.coat, box=True)
            v(20, 0, 21, 3, w + 0.5, 10, self.trim, -5)
            v(7, -4, 29, 9, 1, 1, p.TAR, 10)
            v(3, 0, 29, 6, 4, 1, p.CLOTH_BLUE if k == "custodian" else self.coat, 10, True)
            v(17, 0, 29, 2, w - 3, 1, p.TAR, -5)
            v(3, 4, 30, 4, 1, 1, self.trim, 10)
        else:
            glove = p.RUBBER if k in ("mechanic", "custodian") else self.skin
            v(26, 0, 18, 10, 7, 7, glove)
            v(29, 6, 19, 6, 2.5, 3, glove, 20)
            for y in (-4, 0, 4):
                v(33, y, 21, 4, 2, 3, glove)
            end = 12 if k in ("nurse", "mechanic", "runner", "farmer") else 20
            v(11, 0, 18, 14, w - 3, 7, self.skin)
            v(end / 2, 0, 19, 9 + end / 2, w - 1, 9, self.coat, box=True)
            v(end + 3, 0, 21, 4, w, 9, self.trim, box=True)
            v(end - 2, 0, 28, 1, w - 2, 1, p.LEATHER, -4)
            v(3, 2, 28, 6, 1, 1, p.TAR, -24)
            v(end + 2, -4, 30, 1.5, 1.5, 1, p.STEEL, shine=55)

    def shoot(self):
        for part in PARTS:
            self.part = part
            getattr(self, part, self.limb)()
        return self.studio.shoot()


def render():
    camera.SIDE = 128
    records, hashes = [], {}
    folder = ROOT / "assets/generated/rendered/people"
    folder.mkdir(parents=True, exist_ok=True)

    def record(path, kind, key, **options):
        rel = str(path.relative_to(ROOT))
        records.append(
            dict(id=key, type=kind, path=rel, origin="generated", licence="project", **options)
        )
        hashes[rel] = hashlib.sha256(path.read_bytes()).hexdigest()

    with TemporaryDirectory() as work:
        studio = camera.Camera(list(PARTS), Path(work) / "cut.exr")
        for look in SETS | VARIANTS:
            for part, shot in Tailor(studio, look).shoot().items():
                name = look + "_" + part
                w, h, x, y = PARTS[part]
                a, b = camera.SIDE // 2 - x, camera.SIDE // 2 - y
                left, top, right, bottom = shot[0].getbbox()
                if not (a < left and b < top and right < a + w and bottom < b + h):
                    raise ValueError(f"{name} crosses a seam")
                base = str((folder / name).relative_to(ROOT))
                surface = folder / (name + ".tres")
                surface.write_text(
                    MATERIAL.format(
                        base=base,
                        steps=4,
                        repeat="",
                        extra=f'[ext_resource type="Texture2D" path="res://{base}_s.png" id="3"]\n',
                        shine='specular_texture = ExtResource("3")\nspecular_shininess = 0.6\n',
                    )
                )
                record(surface, "sprite", "sprite.people." + name, size=[w, h], pivot=[x, y])
                for (suffix, _, _), image in zip(CHANNELS, shot, strict=True):
                    path = folder / (name + suffix + ".png")
                    image.crop((a, b, a + w, b + h)).save(path)
                    imp = Path(str(path) + ".import")
                    if not imp.exists():
                        imp.write_text(IMPORT)
                    kind = "normal" if suffix == "_n" else "other"
                    tail = {"": ".colour", "_n": "", "_s": ".shine"}[suffix]
                    record(path, kind, kind + ".people." + name + tail)
    manifest = ROOT / "assets/manifest/rendered_art_22.json"
    manifest.write_text("[\n  " + ",\n  ".join(map(json.dumps, records)) + "\n]\n")
    (ROOT / "tools/artrender/hashes/art_22.json").write_text(
        json.dumps(hashes, sort_keys=True, indent=2) + "\n"
    )


if __name__ == "__main__":
    render()
