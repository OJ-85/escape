"""Fit paintings and derive the maps using the same coordinates as the old sprites."""

from typing import Any

import numpy as np
from PIL import Image, ImageFilter, ImageOps

from artgen import noise, palette
from artgen.canvas import Canvas
from artgen.png import encode, to_bytes

Recipe = dict[str, Any]
RESERVED = {"bone": ["BONE"], "damage": ["BLOOD", "BLOOD_DARK"], "uv": ["UV"]}
LIMIT = 44  # distance in 8-bit RGB after the canvas pass


def closest(rgb: np.ndarray, allow: list[str]) -> tuple[np.ndarray, np.ndarray]:
    exclude = {name for tag, names in RESERVED.items() if tag not in allow for name in names}
    best = np.full(rgb.shape[:2], np.inf)
    colour = np.zeros_like(rgb)
    for name, value in vars(palette).items():
        if not name.isupper() or name in exclude:
            continue
        d = np.sum((rgb - np.asarray(value) * 255) ** 2, axis=2)
        mask = d < best
        colour[mask] = np.asarray(value) * 255
        best[mask] = d[mask]
    return colour, np.sqrt(best)


def reserved(rgb: np.ndarray) -> dict[str, np.ndarray]:
    r, g, b = rgb.transpose(2, 0, 1)
    return {
        "bone": np.linalg.norm(rgb - np.array(palette.BONE) * 255, axis=2) <= 4,
        "damage": (r > 43) & (r > 2.4 * g) & (r > 2.4 * b),
        "uv": (b > 130) & (b > 1.3 * r) & (b > 1.55 * g) & (r > g),
    }


def pull(rgb: np.ndarray, allow: list[str]) -> np.ndarray:
    near, distance = closest(rgb, allow)
    amount = np.minimum(0.82, (LIMIT - 2) / np.maximum(1, distance))
    result = near + (rgb - near) * amount[..., None]
    for tag, mask in reserved(result.round()).items():
        if tag not in allow:
            result[mask] = near[mask]
    return result.clip(0, 255)


def panels(im: Image.Image, recipe: Recipe) -> Image.Image:
    """Repeat painted metalwork at source scale, before fitting or lighting."""
    if "panel" in recipe and "sector" in recipe:
        raise ValueError("use either a panel or a sector")
    if "panel" in recipe:
        left, right, count = recipe["panel"]
        if not (0 <= left < right <= im.width and 2 <= count <= 32):
            raise ValueError("invalid panel bounds or count")
        strip = im.crop((left, 0, right, im.height))
        extra = (count - 1) * strip.width
        out = Image.new("RGBA", (im.width + extra, im.height))
        out.paste(im, (0, 0))
        for i in range(1, count):
            out.paste(strip, (left + i * strip.width, 0))
        out.paste(im.crop((right, 0, im.width, im.height)), (right + extra, 0))
        return out
    if "sector" in recipe:
        x, y, count = recipe["sector"]
        if not (0 <= x < im.width and 0 <= y < im.height and 2 <= count <= 32):
            raise ValueError("invalid sector pivot or count")
        # Keep the farthest corner inside the canvas at every angle.
        radius = int(np.ceil(np.hypot(max(x, im.width - x), max(y, im.height - y))))
        wedge = Image.new("RGBA", (2 * radius, 2 * radius))
        wedge.paste(im, (radius - x, radius - y))
        out = wedge.copy()
        for i in range(1, count):
            out.alpha_composite(wedge.rotate(i * 360 / count, Image.Resampling.BICUBIC))
        return out
    return im


def crop(source: Image.Image, recipe: Recipe, size: tuple[int, int]) -> Image.Image:
    im = source.convert("RGBA")
    if "crop" in recipe:
        x, y, right, bottom = recipe["crop"]
        if not (0 <= x < right <= im.width and 0 <= y < bottom <= im.height):
            raise ValueError("crop falls outside painting")
        im = im.crop((x, y, right, bottom))
    if recipe["kind"] == "prop":
        if "key" in recipe:
            rgba = np.array(im).astype(float)
            key = np.array(recipe["key"])
            opacity = np.clip((np.linalg.norm(rgba[..., :3] - key, axis=2) - 16) / 55, 0, 1)
            rgba[..., :3] = key + (rgba[..., :3] - key) / np.maximum(opacity[..., None], 0.01)
            rgba[..., 3] *= opacity
            im = Image.fromarray(rgba.clip(0, 255).astype(np.uint8))
        alpha = im.getchannel("A").filter(ImageFilter.MedianFilter(3))
        im.putalpha(alpha.point(lambda v: 0 if v < recipe.get("cutoff", 12) else v))
        im = panels(im, recipe)
    if recipe["kind"] in ("prop", "icon", "particle") or (recipe["kind"] == "portrait" and "margin" in recipe):
        if im.getchannel("A").getextrema()[0] != 0 or not im.getbbox():
            raise ValueError("cutout needs a transparent background and visible paint")
        im = im.crop(im.getbbox())
        margin = recipe.get("margin", 6)
        bounds = tuple(v - margin * 2 for v in size)
        if margin < 1 or min(bounds) <= 0:
            raise ValueError("invalid margin")
        fitted = ImageOps.contain(im, bounds, Image.Resampling.LANCZOS)
        if min(im.width / fitted.width, im.height / fitted.height) < 1.99:
            raise ValueError("paint at double resolution or larger")
        out = Image.new("RGBA", size)
        xy = recipe.get("offset", [(size[0] - fitted.width) // 2, (size[1] - fitted.height) // 2])
        if any(a < 0 or a + b > c for a, b, c in zip(xy, fitted.size, size, strict=True)):
            raise ValueError("offset clips painting")
        out.paste(fitted, tuple(xy))
        return out
    if im.width < size[0] * 2 or im.height < size[1] * 2:
        raise ValueError("paint at double resolution or larger")
    return ImageOps.fit(im, size, Image.Resampling.LANCZOS)


def repeat(rgb: np.ndarray) -> np.ndarray:
    # Remove broad illumination, then crossfade between two half-period offsets.
    # Near each boundary the neighbouring pixels come from the middle of the painting.
    light = rgb.mean(axis=2)
    broad = noise.blur(light, min(light.shape) // 10)
    rgb = rgb - (broad - broad.mean())[..., None]
    for axis, n in enumerate(light.shape):
        t = np.minimum(np.arange(n), np.arange(n)[::-1]) / n
        mask = noise.smooth((0.20 - t) / 0.16).reshape((-1, 1, 1) if axis == 0 else (1, -1, 1))
        rgb = rgb * (1 - mask) + np.roll(rgb, n // 2, axis=axis) * mask
    return rgb


def ground_colour(rgba: np.ndarray, recipe: Recipe) -> np.ndarray:
    if np.any(rgba[..., 3] != 255):
        raise ValueError("ground must cover the tile")
    rgb = repeat(rgba[..., :3].astype(float))
    if "tone" not in recipe:
        return rgb
    target = np.asarray(recipe["tone"], dtype=float)
    contrast = float(recipe.get("contrast", 1))
    if target.shape != (3,) or not np.all((0 <= target) & (target <= 255)) or not 0 < contrast <= 2:
        raise ValueError("expected an RGB ground tone and contrast in (0, 2]")
    return (target + (rgb - rgb.mean(axis=(0, 1))) * contrast).clip(0, 255)


def shared_edges(edge: np.ndarray, centre: np.ndarray) -> np.ndarray:
    # Keep a band wide enough for all three relief blurs plus the normal stencil.
    y, x = np.indices(edge.shape[:2])
    h, w = x.shape
    distance = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y))
    blend = noise.smooth((distance - 34) / 42)[..., None]
    return edge + blend * (centre - edge)


def maps(source: Image.Image, recipe: Recipe, size: tuple[int, int]) -> dict[str, bytes]:
    rgba = np.array(crop(source, recipe, size))
    if recipe["kind"] not in ("ground", "prop"):
        # Lanczos rings of a few alpha units have meaningless RGB after unpremultiplication.
        rgba[rgba[..., 3] < 8] = 0
        return {"": encode(rgba)}
    ground = recipe["kind"] == "ground"
    canvas = Canvas(*size, seed=0, wrap=ground)
    canvas.alpha = rgba[..., 3] / 255
    rgb = rgba[..., :3].astype(float)
    if ground:
        rgb = ground_colour(rgba, recipe)
        if "edge_crop" in recipe:
            if min(size) < 160:
                raise ValueError("shared edges need at least 160 pixels")
            rim = crop(source, dict(recipe, crop=recipe["edge_crop"]), size)
            rgb = shared_edges(ground_colour(np.asarray(rim), recipe), rgb)
    canvas.colour = rgb / 255
    light = canvas.colour.mean(axis=2)
    height = noise.blur(light, 1, ground) - noise.blur(light, 5, ground)
    canvas.relief = height * recipe.get("grain", 8)
    if not ground:
        canvas.relief += noise.blur(canvas.alpha, 3) * recipe.get("lift", 12)
    canvas.shine = np.clip(recipe.get("shine", 0.2) * (0.55 + light) * canvas.alpha, 0, 1)
    canvas.finish(shadow=0.65, reach=min(6, recipe.get("margin", 6) // 2))
    if not ground:
        # A soft contact shadow can reach past the fit margin. Fade its tail at the atlas edge.
        y, x = np.indices(canvas.alpha.shape)
        distance = np.minimum(np.minimum(x, size[0] - 1 - x), np.minimum(y, size[1] - 1 - y))
        canvas.alpha *= np.minimum(1, distance / 2)
    diffuse = pull(canvas.colour * 255, recipe["allow"]) / 255
    if not ground:
        diffuse = np.dstack((diffuse, canvas.alpha))
    return {
        "": encode(to_bytes(diffuse)),
        "_n": encode(to_bytes(canvas.normals())),
        "_s": encode(to_bytes(canvas.shine[::2, ::2, None])),
    }
