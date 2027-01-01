"""ART-44. Render linear light masks, lens dirt and a soft contact shadow.

PYTHONPATH=tools/artgen .tools/artgen/bin/python tools/artrender/lighting/masks.py
"""

import hashlib
import json
from pathlib import Path

import numpy as np
from artgen import noise, png
from artgen.noise import smooth


def grid(size):
    y, x = (np.indices((size, size)) + .5) * (2 / size) - 1
    return x, y, np.sqrt(x*x + y*y)


def beam():
    """64 degree beam with an 18 degree penumbra on either side."""
    x, y, r = grid(1024)
    angle = np.abs(np.arctan2(y, x))
    cone = (1 - smooth((angle - np.deg2rad(14)) / np.deg2rad(18))) * (1 - smooth(r))
    dust = noise.fbm(1024, 1024, 31, 4483, 5)
    grit = noise.fbm(1024, 1024, 6, 4523, 3)
    radial = y / np.maximum(x, 0.02)
    glass = 1.03 - 0.18 * smooth((dust - .64) * 4) + (grit - .5) * .06
    ring = smooth(1 - np.abs(r - .43) / .025) - smooth(1 - np.abs(r - .38) / .045)
    scratches = smooth(1 - np.abs(radial - .22 + .02*dust) / .02)
    return cone * (glass + .09*ring - .09*scratches)


def lamp():
    """A flash or a bare bulb with a bright filament and a dim outer ring."""
    x, y, r = grid(512)
    halo = np.clip(1 - r, 0, 1)
    hot = 1 - smooth(np.abs(x*1.6 + y*.3) / .07)
    return halo**2 * (.35 + .65*halo + .18*hot + .035*smooth(1 - abs(r-.54)/.08))


def cast():
    x, y, r = grid(256)
    base = 1 - smooth(r)
    u, v = .96*x + .28*y, .96*y - .28*x
    soften = .025 + .04*r
    cross = 1 - smooth((np.minimum(abs(u), abs(v)) - .014) / soften)
    blind = 1 - smooth((abs((v + .078) % .156 - .078) - .013) / soften)
    bars = 1 - smooth(abs((u + .125) % .25 - .125) / (.018 + .032*r))
    hoop = 1 - smooth(abs(r - .36) / .04)
    yield "light_window", base * (1.035 - .32 * cross)
    yield "light_slats", base * (1.083 - .23 * blind)
    yield "light_cage", base * (1.035 - .17 * bars - .13 * hoop)


def shade():
    x, y, r = grid(128)
    shadow = np.zeros((128, 128, 4))
    broad = 1 - smooth(r)
    core = 1 - smooth(np.sqrt((x * .91)**2 + (y * 1.35)**2) * 1.9)
    shadow[..., 3] = .63 * broad + .30 * core
    return shadow


def render():
    folder = Path("assets/generated/rendered/lighting")
    folder.mkdir(exist_ok=True, parents=True)
    records, hashes = [], {}
    for name, light in [("light_cone", beam()), ("light_round", lamp()), *cast(), ("shadow_body", shade())]:
        path = folder / (name + ".png")
        size = len(light)
        pixels = light if light.ndim == 3 else light[..., None]
        data = png.encode(png.to_bytes(pixels))
        path.write_bytes(data)
        hashes[str(path)] = hashlib.sha256(data).hexdigest()
        records.append(dict(id="sprite.fx." + name, type="sprite", path=str(path),
                            size=[size]*2, pivot=[size//2]*2, origin="generated", licence="project"))
    Path("assets/manifest/rendered_art_44.json").write_text(json.dumps(records, indent=2) + "\n")
    Path("tools/artrender/hashes/art_44.json").write_text(json.dumps(hashes, indent=2) + "\n")


if __name__ == "__main__":
    render()
