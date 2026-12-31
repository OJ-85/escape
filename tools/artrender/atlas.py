"""Pack full and web atlases with a transparent mip gutter around every silhouette."""

from pathlib import Path

from PIL import Image

from artgen.__main__ import IMPORT, MATERIAL
from camera import SIDE, Shot

GUTTER = 8
CHANNELS = [("", "RGBA", (0, 0, 0, 0)), ("_n", "RGB", (128, 128, 255)), ("_s", "L", 0)]


def align(n: int) -> int:
    return (n + 3) // 4 * 4


def pack(shots: list[Shot], alternate: list[Shot] | None = None) -> tuple[list, list]:
    frames, cells, seen = [], [], {}
    x = y = bottom = width = 0
    for i, shot in enumerate(shots):
        image = shot[0]
        if alternate:
            # Cycles can put an antialiased edge in a different pixel in another column.
            image = Image.alpha_composite(image, alternate[i][0])
        left, top, right, base = image.getbbox()
        rect = (left // 4 * 4, top // 4 * 4, align(right), align(base))
        tiles = [im.crop(rect) for im in shot]
        key = (tiles[0].size, *(im.tobytes() for im in tiles))
        if alternate:
            key = (key, *(im.crop(rect).tobytes() for im in alternate[i]))
        if key not in seen:
            w, h = tiles[0].size
            if x + w + GUTTER * 2 > 1024:
                x, y = 0, bottom
            at = (x + GUTTER, y + GUTTER)
            seen[key] = [*at, w, h]
            cells.append((at, tiles))
            x += w + GUTTER * 2
            width = max(x, width)
            bottom = max(bottom, y + h + GUTTER * 2)
        frames.append([*seen[key], rect[0] - SIDE // 2, rect[1] - SIDE // 2])
    if bottom > 4096:
        raise ValueError("sheet exceeds 4096, split the clip")
    sheets = []
    for i, (_, mode, fill) in enumerate(CHANNELS):
        sheet = Image.new(mode, (width, bottom), fill)
        for at, images in cells:
            sheet.paste(images[i], at)
        sheets.append(sheet)
    return frames, sheets


def save(root: Path, name: str, clip: str, layer: str, shots: list[Shot],
         alternate: list[Shot] | None = None) -> tuple[list, list]:
    frames, sheets = pack(shots, alternate)
    entries = []
    for scale, suffix in [(1, ""), (2, "_web")]:
        ident = f"{name}.{clip}.{layer}{suffix}"
        base = f"assets/generated/rendered/{ident.replace('.', '/')}"
        (root / base).parent.mkdir(parents=True, exist_ok=True)
        entries.append(dict(id=f"sheet.rigs.{ident}", path=base + ".tres", type="other"))
        text = MATERIAL.format(
            base=base, steps=4, repeat="",
            extra=f'[ext_resource type="Texture2D" path="res://{base}_s.png" id="3"]\n',
            shine='specular_texture = ExtResource("3")\nspecular_shininess = 0.6\n')
        (root / (base + ".tres")).write_text(text)
        for (part, _, _), image in zip(CHANNELS, sheets, strict=True):
            divisor = scale * (2 if part else 1)
            path = base + part + ".png"
            image.resize(tuple(n // divisor for n in image.size), Image.Resampling.BOX).save(root / path)
            kind = "normal" if part == "_n" else "other"
            entries.append(dict(id=f"{kind}.rendered.{ident}{part}", path=path, type=kind))
            settings = IMPORT
            if part != "_s" and (root / path).stat().st_size > 100_000:
                quality = 0.96 if part else 0.86
                settings += f"compress/mode=1\ncompress/lossy_quality={quality}\n"
            sidecar = root / (path + ".import")
            if not sidecar.exists():
                sidecar.write_text(settings)
    return frames, entries
