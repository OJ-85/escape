#!/usr/bin/env python3
"""Draws the game's icon: a figure in the light of a watchtower, before the fence of the Line.

  .tools/venv/bin/python tools/icon/draw.py      writes assets/generated/app/icon.png and icon.ico
"""

from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SIZE = 1024
OUT = Path(__file__).resolve().parents[2] / "assets" / "generated" / "app"
NIGHT = (13, 14, 18)
GLOW = (92, 48, 20)
BEAM = (240, 214, 160)
BLACK = (5, 5, 7)


def blank(colour=0, mode="L"):
    return Image.new(mode, (SIZE, SIZE), colour)


def picture():
    image = blank(NIGHT, "RGB")
    # The burning sky behind the Line.
    sky = blank()
    ImageDraw.Draw(sky).ellipse((-200, 560, 1224, 1300), fill=230)
    image.paste(GLOW, mask=sky.filter(ImageFilter.GaussianBlur(120)))
    # The beam, from the tower at the top right to the figure.
    beam = blank()
    ImageDraw.Draw(beam).polygon([(812, 190), (850, 218), (650, 900), (140, 900)], fill=215)
    image.paste(BEAM, mask=beam.filter(ImageFilter.GaussianBlur(10)))
    draw = ImageDraw.Draw(image)
    # Ground.
    draw.rectangle((0, 884, SIZE, SIZE), fill=BLACK)
    # Tower.
    draw.polygon([(742, 120), (930, 120), (910, 76), (762, 76)], fill=BLACK)
    draw.rectangle((756, 120, 916, 262), fill=BLACK)
    draw.ellipse((790, 160, 866, 236), fill=(255, 244, 214))
    for x_top, x_foot in ((772, 736), (900, 936)):
        draw.line((x_top, 250, x_foot, 900), fill=BLACK, width=26)
    draw.line((764, 420, 920, 640), fill=BLACK, width=16)
    draw.line((916, 420, 750, 640), fill=BLACK, width=16)
    # Somebody who runs for it.
    draw.ellipse((352, 392, 448, 496), fill=BLACK)
    draw.line((384, 520, 350, 690), fill=BLACK, width=112)
    draw.line((392, 530, 490, 610), fill=BLACK, width=44)
    draw.line((490, 610, 556, 552), fill=BLACK, width=38)
    draw.line((372, 536, 270, 610), fill=BLACK, width=44)
    draw.line((270, 610, 236, 690), fill=BLACK, width=38)
    draw.line((356, 690, 462, 772), fill=BLACK, width=56)
    draw.line((462, 772, 440, 890), fill=BLACK, width=48)
    draw.line((344, 690, 292, 800), fill=BLACK, width=56)
    draw.line((292, 800, 176, 836), fill=BLACK, width=48)
    for x, y, radius in (
        (490, 610, 21), (556, 552, 24), (270, 610, 21), (236, 690, 24), (462, 772, 26),
        (292, 800, 26), (176, 836, 28), (384, 520, 56), (350, 690, 56),
    ):
        draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=BLACK)
    # Rounded corners.
    shape = blank()
    ImageDraw.Draw(shape).rounded_rectangle((0, 0, SIZE - 1, SIZE - 1), 180, fill=255)
    image.putalpha(ImageChops.multiply(shape, blank(255)))
    return image


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    image = picture()
    image.resize((256, 256), Image.LANCZOS).save(OUT / "icon.png")
    sizes = [(side, side) for side in (16, 24, 32, 48, 64, 128, 256)]
    image.resize((256, 256), Image.LANCZOS).save(OUT / "icon.ico", sizes=sizes)


if __name__ == "__main__":
    main()
