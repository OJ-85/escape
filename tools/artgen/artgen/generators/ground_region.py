"""Ground, floors and wall tops for the regions, and the plain tiles that blueprints fall back on."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import tile
from ..shapes import box
from .ground import _base, _cracks, _hollow

CARPET = rgb("55504d")
TILE_GREEN = rgb("5f7168")
SHINGLE = rgb("4f4a47")
WEED = rgb("6d6a3f")


def _gap(distance, width: float):
    return np.clip(distance + width, 0.0, width * 1.4) / (width * 1.4)


@tile("world.floor")
def floor(c):
    """Bare screed: what is left where nobody chose a floor."""
    _base(c, p.CONCRETE, 0.30)
    c.shade(0.78 + c.noise(9, 3) * 0.14)
    x, y, tag = _hollow(c, 256, 256)
    joint = _gap(box(x, y, 0, 0, 255, 255, 1), 1.2)
    c.relief -= joint * 2.0
    c.tint(joint, p.INK, 0.6)
    worn = smooth((c.noise(130, 4) - 0.52) * 6.0)
    c.tint(worn, p.PLASTER, 0.28)
    # Few marks, because the eye finds what repeats every four metres.
    _cracks(c, 2, 20, 1.3, 1.6)
    c.grime(0.26, 50)
    c.shine[:] = 0.06
    c.finish()


@tile("world.tunnel")
def tunnel(c):
    """Setts under silt and standing water."""
    _base(c, p.STEEL_DARK, 0.35)
    x, y, tag = _hollow(c, 64, 32, 32)
    sett = c.rough(box(x, y, 0, 0, 60, 28, 6), 1.8, 9)
    c.shade(0.62 + tag * 0.28)
    gap = _gap(sett, 2.0)
    c.relief += (tag - 0.5) * 2.0 - gap * 4.0
    c.tint(gap, p.INK, 0.75)
    silt = smooth((c.noise(110, 4) - 0.50) * 6.0)
    c.tint(silt, p.DIRT, 0.5)
    wet = smooth((c.noise(150, 3) - 0.56) * 7.0)
    c.shade(1.0 - wet * 0.35)
    c.shine[:] = 0.10 + wet * 0.7
    c.grime(0.4, 60)
    c.finish()


@tile("world.roof")
def roof(c):
    """Pebbles in tar, worn through in places."""
    _base(c, p.TAR, 0.3)
    near, second, tag = c.cells(6.5)
    bare = smooth((c.noise(140, 4) - 0.60) * 8.0)
    stone = np.clip((second - near) / 2.6, 0.0, 1.0) * (1.0 - bare)
    c.tint(stone, p.GRAVEL, 0.62)
    c.shade(1.0 + stone * (tag - 0.6) * 0.5)
    c.relief += stone * (1.0 + tag * 1.6)
    c.grime(0.35, 80)
    c.shine[:] = bare * 0.35
    c.finish()


@tile("world.wall", colour=p.CONCRETE, dark=0.52)
@tile("world.wall_plaster", colour=p.LINEN, dark=0.46)
def wall_cast(c, colour, dark):
    """The cut top of a cast or plastered wall. Dark, as every wall top is."""
    _base(c, colour, 0.42)
    c.shade(np.full(c.alpha.shape, dark))
    x, y, tag = _hollow(c, 128, 128)
    seam = _gap(c.rough(box(x, y, 0, 0, 127, 127, 1), 0.8, 12), 1.2)
    c.shade(0.92 + tag * 0.16)
    c.relief += c.noise(6, 3) * 1.8 - seam * 2.0
    c.tint(seam, p.INK, 0.5)
    _cracks(c, 6, 18, 1.6, 2.0)
    c.grime(0.5, 60)
    c.finish()


@tile("world.wall_wood")
def wall_wood(c):
    """The top of a timber wall: boards on edge, with studs between them."""
    _base(c, p.WOOD, 0.3)
    c.shade(np.full(c.alpha.shape, 0.52))
    x, y, tag = _hollow(c, 256, 32, 128)
    grain = c.noise(9, 4, stretch=12)
    gap = _gap(box(x, y, 0, 0, 254, 29, 1), 1.4)
    c.shade((0.80 + tag * 0.36) * (0.84 + grain * 0.3))
    c.relief += grain * 1.6 - gap * 3.0
    c.tint(gap, p.INK, 0.7)
    c.grime(0.45, 60)
    c.finish()


@tile("world.wall_metal")
def wall_metal(c):
    """Sheet metal over a frame: sheds, containers, the station."""
    _base(c, p.STEEL, 0.25)
    c.shade(np.full(c.alpha.shape, 0.52))
    ridge = np.abs((c.x + c.width / 2) % 32 - 16) / 16
    c.relief += smooth(ridge * 1.6 - 0.3) * 4.0
    c.shade(0.86 + ridge * 0.22)
    c.tint(smooth((c.noise(60, 5) - 0.52) * 6), p.RUST, 0.6)
    c.grime(0.4, 60)
    c.shine[:] = 0.2
    c.finish()


@tile("world.edge")
def edge(c):
    """Coping stones on the parapet of a roof. Paler than the roof, so that the drop is seen."""
    _base(c, p.CONCRETE, 0.25)
    x, y, tag = _hollow(c, 128, 128)
    c.shade(0.88 + tag * 0.2)
    slab = c.rough(box(x, y, 0, 0, 122, 122, 4), 1.4, 10)
    c.relief += np.clip(-slab / 9.0, 0.0, 1.0) * 7.0
    c.tint(_gap(slab, 2.0), p.INK, 0.7)
    c.carve(box(x, y, 0, 0, 86, 86, 3), 1.5, 0.35, 2.0)
    c.tint(smooth((c.noise(50, 4) - 0.58) * 6), p.GRASS, 0.35)
    c.grime(0.35, 50)
    c.finish()


@tile("world.obstacle")
def obstacle(c):
    """Sandbags, laid like bricks. They run on in every direction."""
    _base(c, p.DIRT, 0.3)
    c.shade(np.full(c.alpha.shape, 0.45))
    x, y, tag = _hollow(c, 64, 32, 32)
    bag = c.rough(box(x, y, 0, 0, 60, 29, 12), 1.6, 14)
    body = np.clip(-bag / 13.0, 0.0, 1.0)
    cover = np.clip(0.5 - bag, 0.0, 1.0)
    c.tint(cover, p.LINEN, 0.72)
    c.shade(1.0 - cover * (0.30 - tag * 0.24))
    c.relief += np.sqrt(np.maximum(1.0 - (1.0 - body) ** 2, 0.0)) * 13.0
    weave = (np.floor(c.x / 2) + np.floor(c.y / 2)) % 2
    c.shade(1.0 - cover * weave * 0.10)
    c.grime(0.4, 50)
    c.finish()


@tile("world.growth")
def growth(c):
    """Weeds as high as a person. They hide whoever stands in them."""
    _base(c, p.DIRT, 0.4)
    c.shade(np.full(c.alpha.shape, 0.35))
    random = c.random()
    height, width = c.alpha.shape
    patch = c.noise(90, 3)
    for index in range(7000):
        x, y = random.random_sample() * width, random.random_sample() * height
        dx, dy = random.random_sample() * 2 - 1, random.random_sample() * 2 - 1
        light, layer = random.random_sample(), index / 7000
        length = 16 + int(random.random_sample() * 22)
        t = np.arange(length * 2) / (length * 2)
        for side in (0, 1):
            column = np.floor(x + dx * t * length + side * (t < 0.7)).astype(int) % width
            row = np.floor(y + dy * t * length + t * t * 6).astype(int) % height
            dry = patch[row, column][:, None]
            colour = np.array(p.GRASS) * (1 - dry) + np.array(WEED) * dry
            c.colour[row, column] = colour * ((0.32 + 0.6 * layer) * (0.7 + 0.5 * light) + 0.25 * t)[:, None]
            c.relief[row, column] = layer * 12.0 + t * 5.0
    c.finish()


@tile("world.mud")
def mud(c):
    _base(c, p.DIRT, 0.5)
    c.shade(np.full(c.alpha.shape, 0.66))
    lumps = c.noise(36, 5)
    c.relief += lumps * 9.0
    wet = smooth((0.46 - lumps) * 9.0)
    c.shade(1.0 - wet * 0.35)
    c.shine[:] = 0.08 + wet * 0.75
    c.finish()


@tile("world.forest")
def forest(c):
    """Needles and fallen leaves."""
    _base(c, p.DIRT, 0.45)
    c.shade(np.full(c.alpha.shape, 0.74))
    near, second, tag = c.cells(13.0)
    leaf = np.clip((second - near) / 2.5, 0.0, 1.0) * (tag > 0.35)
    for low, high, colour in ((0.35, 0.6, p.WOOD), (0.6, 0.85, p.WOOD_DARK), (0.85, 1.1, p.GRASS_DRY)):
        c.tint(leaf * ((tag > low) & (tag <= high)), colour, 0.75)
    c.relief += leaf * (1.0 + tag * 2.5) + c.noise(50, 4) * 5.0
    c.tint(smooth((c.noise(120, 4) - 0.6) * 7), p.GRASS, 0.45)
    c.grime(0.4, 70)
    c.finish()


@tile("world.ballast")
def ballast(c):
    """Broken stone under the rails, brown from iron and oil."""
    _base(c, p.GRAVEL, 0.3)
    near, second, tag = c.cells(13.0)
    edge_ = np.clip((second - near) / 4.5, 0.0, 1.0)
    c.shade((0.50 + tag * 0.5) * (0.40 + 0.6 * edge_))
    c.relief += edge_ * (3.0 + tag * 5.0)
    c.tint(smooth((c.noise(140, 3) - 0.45) * 4), p.RUST, 0.30)
    c.grime(0.35, 70)
    c.finish()


@tile("world.floor_carpet", colour=CARPET, stain=p.INK)
@tile("world.floor_carpet_green", colour=p.CLOTH_GREEN, stain=p.DIRT)
def carpet(c, colour, stain):
    _base(c, colour, 0.22)
    pile = c.noise(3, 2)
    c.shade(0.80 + pile * 0.4)
    c.relief += pile * 1.6
    x, y, tag = _hollow(c, 64, 64)
    c.shade(0.96 + tag * 0.08)
    c.tint(_gap(box(x, y, 0, 0, 63, 63, 0), 0.8), p.INK, 0.35)
    c.tint(smooth((c.noise(95, 4) - 0.60) * 8), stain, 0.4)
    c.grime(0.35, 90)
    c.finish()


@tile("world.floor_school", colour=TILE_GREEN, second=p.LINO)
@tile("world.floor_clinic", colour=p.LINEN, second=p.LINEN)
def floor_tiles(c, colour, second):
    """Tiles of half a metre, polished once. Every so often one is of the second colour."""
    _base(c, colour, 0.14)
    x, y, tag = _hollow(c, 64, 64)
    c.tint((tag > 0.72).astype(float), second, 0.8)
    c.shade(0.82 + tag * 0.12)
    gap = _gap(box(x, y, 0, 0, 62, 62, 1), 1.0)
    lost = (tag > 0.965).astype(float) * (1.0 - gap)
    c.tint(lost, p.DIRT, 0.85)
    c.relief -= gap * 1.2 + lost * 3.0
    c.tint(gap, p.INK, 0.5)
    _cracks(c, 6, 14, 1.3, 1.0)
    c.grime(0.42, 90)
    c.shine[:] = 0.38 * (1.0 - lost)
    c.finish()


@tile("world.floor_gym")
def floor_gym(c):
    """Narrow varnished boards."""
    _base(c, p.WOOD_PALE, 0.16)
    x, y, tag = _hollow(c, 256, 16, 77)
    grain = c.noise(8, 3, stretch=16)
    c.shade((0.74 + tag * 0.20) * (0.88 + grain * 0.2))
    gap = _gap(box(x, y, 0, 0, 255, 15.4, 0), 0.7)
    c.tint(gap, p.INK, 0.6)
    c.relief -= gap * 1.2
    c.grime(0.35, 120)
    c.shine[:] = 0.42
    c.finish()


@tile("world.floor_grate")
def floor_grate(c):
    """A walkway one can see through. Below it is only darkness."""
    _base(c, p.INK, 0.1)
    for value, period in ((c.x, 16), (c.y, 32)):
        bar = np.abs(value % period - period / 2) - 2.2
        cover = np.clip(0.5 - bar, 0.0, 1.0)
        c.tint(cover, p.STEEL, 0.75)
        c.relief = np.maximum(c.relief, cover * 5.0)
    x, y, _ = _hollow(c, 256, 256)
    frame = np.clip(box(x, y, 0, 0, 246, 246, 0) + 1, 0, 1)
    c.tint(frame, p.STEEL_DARK, 1.0)
    c.relief += frame * 3.0
    c.tint(smooth((c.noise(60, 5) - 0.5) * 6), p.RUST, 0.5)
    c.shine[:] = 0.25
    c.finish()


@tile("world.roof_metal")
def roof_metal(c):
    """Standing seams every half metre."""
    _base(c, p.STEEL, 0.2)
    c.shade(np.full(c.alpha.shape, 0.76))
    seam = np.clip(1.0 - np.abs((c.x + c.width / 2) % 64 - 32) / 4.0, 0.0, 1.0)
    c.relief += seam * 5.0 + c.noise(120, 3) * 4.0
    c.tint(smooth((c.noise(80, 5) - 0.50) * 6), p.RUST, 0.72)
    c.grime(0.35, 70)
    c.shine[:] = 0.28
    c.finish()


@tile("world.roof_shingle")
def roof_shingle(c):
    _base(c, SHINGLE, 0.25)
    x, y, tag = _hollow(c, 64, 32, 32)
    c.shade(0.70 + tag * 0.5)
    c.relief += (y + 16) / 32 * 5.0
    c.tint(_gap(box(x, y, 0, 0, 62, 31, 0), 1.2), p.INK, 0.6)
    lost = (tag > 0.95).astype(float)
    c.tint(lost, p.WOOD_DARK, 0.8)
    c.relief -= lost * 4.0
    c.tint(smooth((c.noise(90, 4) - 0.60) * 7), p.GRASS, 0.4)
    c.grime(0.35, 60)
    c.finish()


@tile("world.parking")
def parking(c):
    """Old asphalt, sealed with lines of tar."""
    _base(c, p.ASPHALT, 0.28)
    c.shade(np.full(c.alpha.shape, 1.10))
    near, _, tag = c.cells(7.0)
    stone = np.clip(1.0 - near / 3.4, 0.0, 1.0)
    c.relief += stone * 0.6
    c.shade(1.0 + stone * (tag - 0.4) * 0.35)
    _cracks(c, 9, 44, 3.4, -1.0)
    c.tint(smooth((c.noise(70, 3) - 0.68) * 12), p.TAR, 0.6)
    c.grime(0.35, 90)
    c.finish()
