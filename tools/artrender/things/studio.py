"""Orthographic stills of rigid parts. Coordinates are canvas pixels from the centre."""

import csv
import hashlib
import json
from math import radians
from pathlib import Path
from tempfile import TemporaryDirectory

import camera
import numpy as np
from PIL import Image
from artgen import palette
from artgen.canvas import Canvas
from artgen.png import to_bytes
from mathutils import Quaternion, Vector
from artgen.__main__ import IMPORT, MATERIAL
from atlas import CHANNELS

ROOT = Path(__file__).resolve().parents[3]


class Studio:
    def __init__(self, path: Path, side: int = 192):
        camera.SIDE = side
        self.camera = camera.Camera(["prop"], path)

    def __call__(
        self, x, y, z, width, length, colour, angle=0, depth=4, shine=9, round=False
    ):
        self.camera.volume(
            "prop",
            Vector((x, -y, z)) / 128,
            (width / 256, length / 256, depth / 256),
            colour,
            cell=5 if shine > 30 else 3,
            rotation=Quaternion((0, 0, 1), radians(-angle)),
            box=not round,
            shine=shine,
        )

    def photograph(self, name, width, height):
        maps = self.camera.shoot()["prop"]
        x, y = (camera.SIDE - width) // 2, (camera.SIDE - height) // 2
        crop = x, y, x + width, y + height
        l, t, r, b = maps[0].getbbox()
        if not (x <= l and y <= t and r <= x + width and b <= y + height):
            raise ValueError(f"{name} outside canvas: {(l,t,r,b)} vs {crop}")
        colour, normal, shine = [image.crop(crop) for image in maps]
        # Oxidation follows the metal pass. Carry a little dirt across adjoining parts.
        surface = Canvas(width, height, sum(i * ord(c) for i, c in enumerate(name, 1)))
        pixels = np.asarray(colour) / 255
        surface.colour, surface.alpha = pixels[:, :, :3], pixels[:, :, 3]
        surface.grime(0.34, 24)
        surface.shade(1.05 + (surface.noise(2) - 0.5) * 0.35)
        metal = np.asarray(shine) / 255
        rust = np.clip((surface.noise(13) - 0.63) * 5, 0, 1) * np.clip(
            (metal - 0.2) * 4, 0, 1
        )
        rust *= metal < 0.80
        surface.tint(rust, palette.RUST, 0.58)
        surface.finish(outline=0, shadow=0.55, reach=4)
        return (
            Image.fromarray(to_bytes(np.dstack((surface.colour, surface.alpha)))),
            normal,
            Image.fromarray(to_bytes(metal * (1 - 0.65 * rust))),
        )


def render(item, group, build):
    folder = ROOT / "assets/generated/rendered" / group
    folder.mkdir(parents=True, exist_ok=True)
    records, hashes = [], {}

    def record(path, kind, key, **options):
        rel = str(path.relative_to(ROOT))
        records.append(
            dict(
                id=key,
                type=kind,
                path=rel,
                origin="generated",
                licence="project",
                **options,
            )
        )
        hashes[rel] = hashlib.sha256(path.read_bytes()).hexdigest()

    with TemporaryDirectory() as work, (ROOT / "docs/art/assets.csv").open() as stream:
        rows = [row for row in csv.reader(stream) if row[1] == f"ART-{item}"]
        if not rows:
            raise ValueError(f"No props assigned to ART-{item}")
        # Keep the original framing for small props. Wide furnishings need a
        # larger exposure with a clear rim for the camera's depth pass.
        extent = max(max(int(row[3]), int(row[4])) for row in rows)
        studio = Studio(Path(work) / "shot.exr", max(192, extent + 8))
        for key, _, _, width, height, px, py, *rest in rows:
            name = key.split(".")[-1]
            build(studio, name)
            w, h = int(width), int(height)
            shot = studio.photograph(name, w, h)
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
            record(surface, "sprite", key, size=[w, h], pivot=[int(px), int(py)])
            for (suffix, _, _), image in zip(CHANNELS, shot, strict=True):
                path = folder / (name + suffix + ".png")
                image.save(path)
                imp = Path(str(path) + ".import")
                if not imp.exists():
                    imp.write_text(IMPORT)
                kind = "normal" if suffix == "_n" else "other"
                tail = {"": ".colour", "_n": "", "_s": ".shine"}[suffix]
                record(path, kind, f"{kind}.{group}.{name}{tail}")
    manifest = ROOT / f"assets/manifest/rendered_art_{item}.json"
    manifest.write_text("[\n  " + ",\n  ".join(map(json.dumps, records)) + "\n]\n")
    (ROOT / f"tools/artrender/hashes/art_{item}.json").write_text(
        json.dumps(hashes, sort_keys=True, indent=2) + "\n"
    )
