#!/usr/bin/env python3
"""Makes every store picture from two pictures of the game and the logo.

    tools/release/demo/store_art.py make <key_wide.png> <key_tall.png> <fonts> <out>
    tools/release/demo/store_art.py check <out>

To use commissioned art, pass other pictures of 3840 by 2160, or put finished files into <out>
and only run `check`. Sizes: https://partner.steamgames.com/doc/store/assets, read 2026-12-29.
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

BONE = (232, 226, 210)
OCHRE = (201, 160, 84)
NAME = "ESCAPE"

# name: size, which picture, its part as centre x, centre y and width in shares, logo as
# centre x, centre y and width in shares, and how dark the ground behind the logo gets.
PICTURES = {
    "header_capsule": ((920, 430), "wide", (0.45, 0.66, 0.80), (0.5, 0.79, 0.50), 0.55),
    "small_capsule": ((462, 174), "wide", (0.40, 0.50, 0.62), (0.5, 0.5, 0.88), 0.45),
    "main_capsule": ((1232, 706), "wide", (0.44, 0.62, 0.74), (0.5, 0.82, 0.52), 0.55),
    "vertical_capsule": ((748, 896), "tall", (0.5, 0.5, None), (0.5, 0.14, 0.80), 0.5),
    "library_capsule": ((600, 900), "tall", (0.5, 0.5, None), (0.5, 0.13, 0.84), 0.5),
    "library_header": ((920, 430), "wide", (0.45, 0.66, 0.80), (0.5, 0.79, 0.50), 0.55),
    "library_hero": ((3840, 1240), "wide", (0.5, 0.49, 1.0), None, 0.0),
    "page_background": ((1438, 810), "wide", (0.5, 0.5, 1.0), None, 0.0),
    "event_cover": ((800, 450), "wide", (0.45, 0.66, 0.80), (0.5, 0.8, 0.50), 0.55),
}
# A demo with a page of its own has to say that it is one on all of these.
DEMO = ("header_capsule", "small_capsule", "main_capsule", "vertical_capsule", "library_capsule",
        "library_header")
OTHERS = {"library_logo.png": (1280, 720), "demo/library_logo.png": (1280, 720),
          "app_icon.jpg": (184, 184), "shortcut_icon.png": (256, 256)}
LEAST_SCREENSHOTS = 5


def logo(width: int, fonts: Path, demo: bool) -> Image.Image:
    """The name over a line with a gap in it: the way through the Line."""
    font = ImageFont.truetype(str(fonts / "barlow_condensed_semibold.ttf"), 400)
    gap = 34
    widths = [font.getlength(letter) for letter in NAME]
    left, top, _right, bottom = font.getbbox(NAME)
    full = int(sum(widths) + gap * (len(NAME) - 1))
    height = bottom - top
    under = 190 if demo else 62
    picture = Image.new("RGBA", (full, height + under), (0, 0, 0, 0))
    draw = ImageDraw.Draw(picture)
    x = 0.0
    for letter, advance in zip(NAME, widths):
        draw.text((x - left, -top), letter, font=font, fill=BONE)
        x += advance + gap
    y = height + 42
    hole = (int(full * 0.70), int(full * 0.79))
    draw.rectangle((0, y, hole[0], y + 14), fill=OCHRE)
    draw.rectangle((hole[1], y, full, y + 14), fill=OCHRE)
    if demo:
        small = ImageFont.truetype(str(fonts / "barlow_condensed_semibold.ttf"), 130)
        draw.text((full / 2, y + 92), "D E M O", font=small, fill=OCHRE, anchor="mm")
    return picture.resize((width, round(picture.height * width / full)), Image.LANCZOS)


def cut(source: Image.Image, size: tuple[int, int], part: tuple) -> Image.Image:
    ratio = size[0] / size[1]
    width = source.width * part[2] if part[2] else source.height * ratio
    height = width / ratio
    if height > source.height:
        width, height = source.height * ratio, source.height
    x = min(max(source.width * part[0] - width / 2, 0), source.width - width)
    y = min(max(source.height * part[1] - height / 2, 0), source.height - height)
    box = tuple(round(value) for value in (x, y, x + width, y + height))
    return source.crop(box).resize(size, Image.LANCZOS)


def compose(name: str, sources: dict, fonts: Path, demo: bool) -> Image.Image:
    size, source, part, place, dark = PICTURES[name]
    picture = cut(sources[source], size, part)
    if place is None:
        return picture
    mark = logo(round(size[0] * place[2]), fonts, demo)
    centre = (size[0] * place[0], size[1] * place[1])
    at = (round(centre[0] - mark.width / 2), round(centre[1] - mark.height / 2))
    at = (at[0], min(at[1], size[1] - mark.height - round(size[1] * 0.05)))
    at = (at[0], max(at[1], round(size[1] * 0.04)))
    shade = Image.new("L", size, 0)
    margin = round(mark.height * 0.35)
    ImageDraw.Draw(shade).rectangle(
        (0, at[1] - margin, size[0], at[1] + mark.height + margin), fill=round(255 * dark)
    )
    shade = shade.filter(ImageFilter.GaussianBlur(mark.height * 0.3))
    picture = Image.composite(Image.new("RGB", size, (4, 4, 6)), picture, shade)
    picture.paste(mark, at, mark)
    return picture


def icon(source: Image.Image, size: int) -> Image.Image:
    """The player from above, in their own light."""
    side = source.height * 0.23
    x, y = source.width * 0.232, source.height * 0.5
    box = tuple(round(value) for value in (x - side / 2, y - side / 2, x + side / 2, y + side / 2))
    return ImageEnhance.Brightness(source.crop(box).resize((size, size), Image.LANCZOS)).enhance(1.25)


def make(wide: Path, tall: Path, fonts: Path, out: Path) -> None:
    sources = {}
    for name, path in (("wide", wide), ("tall", tall)):
        picture = Image.open(path).convert("RGB")
        # In the store these stand small on a dark page, so they need more light than the game.
        sources[name] = picture.point([round(255 * (value / 255) ** 0.72) for value in range(256)] * 3)
    (out / "demo").mkdir(parents=True, exist_ok=True)
    for name in PICTURES:
        compose(name, sources, fonts, False).save(out / f"{name}.png", optimize=True)
    background = ImageEnhance.Brightness(Image.open(out / "page_background.png")).enhance(0.55)
    background.filter(ImageFilter.GaussianBlur(2)).save(out / "page_background.png", optimize=True)
    for name in DEMO:
        compose(name, sources, fonts, True).save(out / "demo" / f"{name}.png", optimize=True)
    for folder, demo in ((out, False), (out / "demo", True)):
        canvas = Image.new("RGBA", (1280, 720), (0, 0, 0, 0))
        mark = logo(1280, fonts, demo)
        canvas.paste(mark, (0, (720 - mark.height) // 2), mark)
        canvas.save(folder / "library_logo.png", optimize=True)
    icon(sources["wide"], 184).save(out / "app_icon.jpg", quality=95)
    icon(sources["wide"], 256).save(out / "shortcut_icon.png", optimize=True)


def check(out: Path) -> int:
    wanted = {f"{name}.png": spec[0] for name, spec in PICTURES.items()}
    wanted |= {f"demo/{name}.png": PICTURES[name][0] for name in DEMO} | OTHERS
    problems = []
    for name, size in wanted.items():
        if not (out / name).exists():
            problems.append(f"{name} is missing")
            continue
        with Image.open(out / name) as picture:
            if picture.size != size:
                problems.append(f"{name} is {picture.size}, Steam asks for {size}")
            if name.endswith("logo.png") and picture.mode != "RGBA":
                problems.append(f"{name} has no transparent ground")
    screenshots = sorted((out / "screenshots").glob("*"))
    if len(screenshots) < LEAST_SCREENSHOTS:
        problems.append(f"{len(screenshots)} screenshots, Steam asks for {LEAST_SCREENSHOTS}")
    for path in screenshots:
        with Image.open(path) as picture:
            if picture.width < 1920 or picture.width * 9 != picture.height * 16:
                problems.append(f"{path.name} is {picture.size}, not 16:9 from 1920 by 1080 up")
    print("\n".join(problems) or f"{len(wanted)} pictures and {len(screenshots)} screenshots fit")
    return 1 if problems else 0


if __name__ == "__main__":
    if len(sys.argv) == 6 and sys.argv[1] == "make":
        make(*(Path(argument) for argument in sys.argv[2:]))
    elif len(sys.argv) == 3 and sys.argv[1] == "check":
        sys.exit(check(Path(sys.argv[2])))
    else:
        sys.exit(__doc__)
