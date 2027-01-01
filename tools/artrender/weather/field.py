"""ART-43. Render a repeating data texture for puddles, wind and foam.

Run from the root with PYTHONPATH=tools/artgen .tools/artgen/bin/python tools/artrender/weather/field.py
"""

import hashlib
import json
from pathlib import Path

import numpy as np
from artgen import noise, png


def weather():
    # Keep red and green registered to the original ground wear and depressions.
    rgb = np.empty((256, 256, 3))
    for channel, (cell, octaves) in enumerate(((64, 4), (32, 5))):
        field = noise.fbm(256, 256, cell, 5011 + channel * 97, octaves)
        order = np.argsort(field, axis=None, kind="stable")
        ranks = np.empty(order.size)
        ranks[order] = np.arange(order.size) / (order.size - 1)
        rgb[..., channel] = ranks.reshape(256, 256) * 0.6 + field * 0.4

    # Warp the ridges of the foam cells along long bands of current.
    y, x = np.indices((256, 256))
    wave = noise.fbm(256, 256, 27, 672, stretch=2.7)
    a, b, weight = noise.cells(256, 256, 19, 1846)
    froth = (1 - noise.smooth((b - a) / 5)) * (0.4 + weight * 0.6)
    rgb[..., 2] = 0.74 * froth[(y + (wave * 24).astype(int)) % 256, x] + 0.26 * wave
    return png.encode(png.to_bytes(rgb))


if __name__ == "__main__":
    path = Path("assets/generated/rendered/weather/weather_noise.png")
    path.parent.mkdir(parents=True, exist_ok=True)
    pixels = weather()
    path.write_bytes(pixels)
    record = dict(id="sprite.fx.weather_noise", type="sprite", path=str(path),
                  size=[256, 256], pivot=[128, 128], origin="generated", licence="project")
    hashes = {str(path): hashlib.sha256(pixels).hexdigest()}
    Path("assets/manifest/rendered_art_43.json").write_text(json.dumps([record], indent=2) + "\n")
    Path("tools/artrender/hashes/art_43.json").write_text(json.dumps(hashes, indent=2) + "\n")
