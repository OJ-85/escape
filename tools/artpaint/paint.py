"""Install painted replacements, or check the committed results without the source paintings."""

import argparse
import csv
import hashlib
import io
import json
import re
import subprocess
from datetime import date
from pathlib import Path

import numpy as np
from PIL import Image

from artgen.__main__ import IMPORT, MATERIAL
from surface import LIMIT, RESERVED, Recipe, closest, maps, reserved

ROOT = Path(__file__).resolve().parents[2]
FOLDER = "assets/generated/painted"
RECIPES = "tools/artpaint/recipes"
MANIFEST = "assets/manifest"
LIT = ("ground", "prop")


def read(path: Path) -> list[dict]:
    return json.loads(path.read_text()) if path.exists() else []


def inventory(root: Path) -> dict[str, dict]:
    with (root / "docs/art/assets.csv").open() as stream:
        return {r["id"]: r for r in csv.DictReader(stream)}


def describe(recipe: Recipe, rows: dict[str, dict]) -> list[dict]:
    name, kind = recipe["id"], recipe["kind"]
    row = rows[name]
    if not all(recipe[k] for k in ("tool", "prompt", "references")):
        raise ValueError(f"{name}: record tool, prompt and references")
    date.fromisoformat(recipe["date"])
    if not isinstance(recipe["allow"], list) or set(recipe["allow"]) - RESERVED.keys():
        raise ValueError(f"{name}: unknown reserved colour")
    prefix = {"tile": "ground", "icon": "icon", "sprite": "prop"}
    required = prefix[name.split(".")[0]]
    if name.startswith("sprite.fx.particle_"):
        required = "particle"
    elif name.startswith("sprite.portraits."):
        required = "portrait"
    elif name.startswith(("sprite.story.", "sprite.plates.", "sprite.screens.")):
        required = "picture"
    if kind != required:
        raise ValueError(f"{name}: incompatible kind {kind}")
    size = [int(row[k]) for k in ("width", "height")]
    pivot = [int(row[k]) for k in ("pivot_x", "pivot_y")]
    base = f"{FOLDER}/{name.replace('.', '/')}"
    common = {"origin": "generated", "licence": "project"}
    main = base + (".tres" if kind in LIT else ".png")
    entries = [dict(common, id=name, path=main, size=size, pivot=pivot,
                    type="tile" if kind == "ground" else "sprite")]
    if kind in LIT:
        for suffix, part in [("", "colour"), ("_n", "normal"), ("_s", "shine")]:
            media = "normal" if suffix == "_n" else "other"
            entries.append(dict(common, id=f"{media}.painted.{name}.{part}", type=media,
                                path=f"{base}{suffix}.png"))
    return entries


def material(base: str, repeat: bool) -> bytes:
    return MATERIAL.format(
        steps=4, base=base, extra=f'[ext_resource type="Texture2D" path="res://{base}_s.png" id="3"]\n',
        shine='specular_texture = ExtResource("3")\nspecular_shininess = 0.6\n',
        repeat="texture_repeat = 2\n" if repeat else "",
    ).encode()


def inspect_image(recipe: Recipe, data: bytes, size: list[int]) -> None:
    with Image.open(io.BytesIO(data)) as im:
        if list(im.size) != size or im.format != "PNG":
            raise ValueError("wrong dimensions or format")
        rgba = np.array(im.convert("RGBA"))
    alpha = rgba[..., 3]
    if recipe["kind"] in ("prop", "icon", "particle") or (recipe["kind"] == "portrait" and "margin" in recipe):
        border = np.concatenate((alpha[0], alpha[-1], alpha[:, 0], alpha[:, -1]))
        if np.count_nonzero(border == 0) < len(border) // 2 or not np.any(alpha >= 240):
            raise ValueError("needs true transparency and a visible subject")
    if recipe["kind"] == "ground" and np.any(alpha != 255):
        raise ValueError("hole in ground")
    rgb = rgba[..., :3].astype(float)
    for tag, mask in reserved(rgb).items():
        if tag not in recipe["allow"] and np.any(mask & (alpha > 0)):
            raise ValueError(f"reserved colour {tag}")
    if recipe["kind"] in LIT and np.any(closest(rgb, recipe["allow"])[1] > LIMIT):
        raise ValueError("outside palette tolerance")


def settings(path: str, length: int) -> str:
    if length <= 100_000 or "/icon/" in path or path.endswith("_s.png"):
        return IMPORT
    quality = 0.96 if path.endswith("_n.png") else 0.86
    return IMPORT + f"compress/mode=1\ncompress/lossy_quality={quality}\n"


def install(root: Path, item: str, source: Path, recipe: Recipe) -> None:
    if not re.fullmatch("art_[0-9]+", item):
        raise ValueError("item must be art_NN")
    rows = inventory(root)
    entries = describe(recipe, rows)
    manifest = root / MANIFEST / f"painted_{item}.json"
    for other in (root / MANIFEST).glob("*.json"):
        if other != manifest and any(e["id"] == recipe["id"] for e in read(other)):
            raise ValueError(f"{recipe['id']} still belongs to {other.name}")
    size = entries[0]["size"]
    base = entries[0]["path"].rsplit(".", 1)[0]
    with Image.open(source) as im:
        layers = maps(im, recipe, tuple(size))
    inspect_image(recipe, layers[""], size)
    files = {f"{base}{k}.png": value for k, value in layers.items()}
    if recipe["kind"] in LIT:
        files[base + ".tres"] = material(base, recipe["kind"] == "ground")
    recipe["sha256"] = {p: hashlib.sha256(data).hexdigest() for p, data in files.items()}
    book = root / RECIPES / f"{item}.json"
    recipes = [r for r in read(book) if r["id"] != recipe["id"]] + [recipe]
    records = [entry for r in recipes for entry in describe(r, rows)]
    for p, data in files.items():
        path = root / p
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        if p.endswith(".png"):
            sidecar = root / (p + ".import")
            config = settings(p, len(data))
            # Retain Godot's UID if the recipe is rebuilt or crosses the compression threshold.
            if sidecar.exists():
                uid = re.search(r'^uid="[^"]+"', sidecar.read_text(), re.M)
                if uid:
                    config = config.replace("[remap]", "[remap]\n" + uid[0])
            sidecar.write_text(config)
    for path, content in [(book, recipes), (manifest, records)]:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(content, indent=2) + "\n")


def check(root: Path) -> None:
    rows = inventory(root)
    paths: set[Path] = set()
    books = {p.stem for p in (root / RECIPES).glob("*.json")}
    manifests = {p.stem[8:] for p in (root / MANIFEST).glob("painted_*.json")}
    if books != manifests:
        raise ValueError(f"missing recipe or manifest for {books ^ manifests}")
    for item in sorted(books):
        expected = []
        for recipe in read(root / RECIPES / f"{item}.json"):
            entries = describe(recipe, rows)
            expected.extend(entries)
            if set(recipe["sha256"]) != {e["path"] for e in entries}:
                raise ValueError(f"{recipe['id']}: incomplete hashes")
            for entry in entries:
                p = entry["path"]
                path = root / p
                if path in paths:
                    raise ValueError(f"duplicate recipe for {p}")
                paths.add(path)
                data = path.read_bytes()
                if hashlib.sha256(data).hexdigest() != recipe["sha256"][p]:
                    raise ValueError(f"{p}: SHA-256 mismatch")
                if p.endswith(".tres"):
                    if data != material(p[:-5], recipe["kind"] == "ground"):
                        raise ValueError(f"{p}: wrong maps")
                    continue
                sidecar = root / (p + ".import")
                paths.add(sidecar)
                params = sidecar.read_text().splitlines()
                for param in settings(p, len(data)).splitlines():
                    if "=" in param and param not in params:
                        raise ValueError(f"{p}: expected {param}")
                size = entries[0]["size"]
                if entry != entries[0] and entry["id"].endswith((".shine", ".normal")):
                    with Image.open(path) as im:
                        if im.size != tuple(n // 2 for n in size):
                            raise ValueError(f"{p}: wrong map size")
                        im.verify()
                else:
                    inspect_image(recipe, data, size)
        if read(root / MANIFEST / f"painted_{item}.json") != expected:
            raise ValueError(f"{item}: manifest differs from inventory or recipe")
    extra = {p for p in (root / FOLDER).rglob("*") if p.is_file()} - paths
    if extra:
        raise ValueError(f"missing recipe for {min(extra)}")
    print(f"Checked {len(paths)} painted files and sidecars")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("check")
    sub.add_parser("test")
    put = sub.add_parser("put")
    put.add_argument("item")
    put.add_argument("source", type=Path)
    put.add_argument("recipe", type=Path)
    put.add_argument("--defer", action="store_true", help="import and validate with the last picture")
    args = parser.parse_args()
    if args.command == "test":
        import unittest
        unittest.main(module="test_paint", argv=["test_paint"])
    elif args.command == "check":
        check(ROOT)
    else:
        install(ROOT, args.item, args.source, json.loads(args.recipe.read_text()))
        if not args.defer:
            subprocess.run(["make", "import", "validate"], cwd=ROOT, check=True)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, TypeError, OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"Paint: {error}") from error
