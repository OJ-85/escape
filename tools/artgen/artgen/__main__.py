"""Command line of the generator. Run it through tools/artgen/run.sh or `make art`."""

import argparse
import json
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

from . import registry, sheet
from .png import encode, to_bytes
from .registry import Asset

FOLDER = "assets/generated/sprites"
# One manifest and one sheet for each generator module. A single file for all would be changed
# by every branch that draws something, and so conflict in every one of them.
MANIFEST = "assets/manifest/art_{module}.json"
SHEET = "docs/style/sheets/{module}.png"
# Everything these match belongs to the generator. The first and the last are the single files of old.
OWNED = ("assets/manifest/art.json", "assets/manifest/art_*.json", "docs/style/sheets/*.png", "docs/style/sheet.png")

# Godot fills in the rest of the import settings, and gives the file its own UID.
IMPORT = """[remap]

importer="texture"

[params]

mipmaps/generate=true
"""

MATERIAL = """[gd_resource type="CanvasTexture" load_steps={steps} format=3]

[ext_resource type="Texture2D" path="res://{base}.png" id="1"]
[ext_resource type="Texture2D" path="res://{base}_n.png" id="2"]
{extra}
[resource]
diffuse_texture = ExtResource("1")
normal_texture = ExtResource("2")
{shine}texture_filter = 4
{repeat}"""


def base_path(asset: Asset) -> str:
    folder = "icons/" if asset.kind == "icon" else ""
    return f"{FOLDER}/{folder}{asset.name.replace('.', '/')}"


def files_of(asset_id: str) -> dict[str, bytes]:
    """Draws one asset and returns its files."""
    asset = registry.load_all()[asset_id]
    canvas = asset.paint()
    base = base_path(asset)
    channels = [canvas.colour]
    if asset.kind != "tile":
        channels.append(canvas.alpha[..., None])
    files = {f"{base}.png": encode(to_bytes(np.concatenate(channels, axis=-1)))}
    if not asset.lit:
        return files
    files[f"{base}_n.png"] = encode(to_bytes(canvas.normals()))
    extra = shine = ""
    if canvas.shine.max() > 0.0:
        half = canvas.shine[0::2, 0::2]
        files[f"{base}_s.png"] = encode(to_bytes(half[..., None]))
        extra = f'[ext_resource type="Texture2D" path="res://{base}_s.png" id="3"]\n'
        shine = 'specular_texture = ExtResource("3")\nspecular_shininess = 0.6\n'
    repeat = "texture_repeat = 2\n" if asset.kind == "tile" else ""
    text = MATERIAL.format(
        steps=4 if extra else 3, base=base, extra=extra, shine=shine, repeat=repeat
    )
    files[f"{base}.tres"] = text.encode()
    return files


def manifest_of(asset: Asset, paths: list[str]) -> list[dict]:
    """The asset's own entry comes first, then the images it is made of."""
    base = base_path(asset)
    main = f"{base}.tres" if asset.lit else f"{base}.png"
    common = {"origin": "generated", "licence": "project"}
    size = {"size": [asset.width, asset.height], "pivot": list(asset.pivot)}
    entries = [{"id": asset.id, "type": "sprite" if asset.kind == "icon" else asset.kind, "path": main, **size, **common}]
    parts = {f"{base}.png": "colour", f"{base}_n.png": "normal", f"{base}_s.png": "shine"}
    for path, part in parts.items():
        if path in paths and path != main:
            kind = "normal" if part == "normal" else "other"
            name = f"{kind}.{asset.name}" + ("" if part == "normal" else f".{part}")
            entries.append({"id": name, "type": kind, "path": path, **common})
    return entries


def generate(only: str) -> dict[str, bytes]:
    assets = [asset for asset in registry.load_all().values() if only in asset.id]
    files: dict[str, bytes] = {}
    # The largest first, so that no process is left with a long job at the end.
    order = sorted(assets, key=lambda asset: -asset.width * asset.height)
    with ProcessPoolExecutor() as pool:
        made = dict(zip([a.id for a in order], pool.map(files_of, [a.id for a in order]), strict=True))
    for asset in assets:
        files.update(made[asset.id])
    if only:
        return files
    for module in sorted({asset.module for asset in assets}):
        own = [asset for asset in assets if asset.module == module]
        entries = [entry for asset in own for entry in manifest_of(asset, list(made[asset.id]))]
        lines = ",\n".join("  " + json.dumps(entry) for entry in entries)
        files[MANIFEST.format(module=module)] = f"[\n{lines}\n]\n".encode()
        files[SHEET.format(module=module)] = sheet.draw(own, made)
    return files


def check(root: Path, files: dict[str, bytes]) -> list[str]:
    problems = []
    for path, data in files.items():
        if not (root / path).is_file():
            problems.append(f"{path} is missing")
        elif (root / path).read_bytes() != data:
            problems.append(f"{path} differs from what the generator makes")
    for path in stale(root, files):
        problems.append(f"{path.relative_to(root)} is not made by any generator")
    return problems


def stale(root: Path, files: dict[str, bytes]) -> list[Path]:
    found = [path for path in (root / FOLDER).rglob("*") if path.is_file()]
    found += [path for pattern in OWNED for path in root.glob(pattern)]
    return sorted(
        path
        for path in found
        if str(path.relative_to(root)).removesuffix(".import") not in files
    )


def write(root: Path, files: dict[str, bytes]) -> int:
    changed = 0
    for path, data in files.items():
        target = root / path
        target.parent.mkdir(parents=True, exist_ok=True)
        if not target.is_file() or target.read_bytes() != data:
            target.write_bytes(data)
            changed += 1
        settings = root / f"{path}.import"
        if path.startswith(FOLDER) and path.endswith(".png") and not settings.exists():
            settings.write_text(IMPORT, encoding="utf-8")
    return changed


def main() -> int:
    parser = argparse.ArgumentParser(prog="artgen", description=__doc__)
    parser.add_argument("--out", type=Path, default=Path("."), help="write below this folder")
    parser.add_argument("--only", default="", help="only assets with this text in their ID")
    parser.add_argument("--check", action="store_true", help="compare, and change nothing")
    options = parser.parse_args()
    files = generate(options.only)
    if options.check:
        problems = check(options.out, files)
        for problem in problems:
            print(f"ERROR: {problem}")
        print(f"Art: {len(files)} files compared, {len(problems)} problems")
        if problems:
            print("Run `make art` and commit the result.")
        return 1 if problems else 0
    changed = write(options.out, files)
    removed = [] if options.only else stale(options.out, files)
    for path in removed:
        path.unlink()
    print(f"Art: {len(files)} files, {changed} changed, {len(removed)} removed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
