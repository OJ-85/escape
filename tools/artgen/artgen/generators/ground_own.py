"""Streets, pavements, yards and soil of each region, so that the ground alone says where one is.

A map asks for `tile.world.concrete`, and MapTiles gives it `tile.<region>.concrete` when there is
one. The street draws them shifted, turned and blended (region_ground.gdshader), so they are even:
a crack or a stain that the eye can find would be found again four metres on.
"""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import tile
from ..shapes import box
from .ground import _base, _hollow, soil


def _speck(c, cell, colour, amount, more=0.0, height=0.6):
    """Small stones or grit. `more` leaves out that share of them."""
    near, second, tag = c.cells(cell)
    stone = np.clip((second - near) / (cell * 0.35), 0.0, 1.0) * (tag >= more)
    c.tint(stone, colour, amount)
    c.shade(1.0 + stone * (tag - 0.5) * 0.4)
    c.relief += stone * height * (0.6 + tag)


def _slabs(c, wide, high, offset, gap, tilt, uneven, moss=None, mossy=0.0):
    x, y, tag = _hollow(c, wide, high, offset)
    c.shade(1.0 - uneven / 2 + tag * uneven)
    slab = c.rough(box(x, y, 0, 0, wide - gap * 2, high - gap * 2, 4), 1.4, 10)
    joint = np.clip(slab + 1.0, 0.0, gap) / gap
    c.relief += (tag - 0.5) * tilt - joint * 4.0 + c.noise(5, 2) * 0.8
    c.tint(joint, p.INK, 0.62)
    if moss is not None:
        c.tint(np.clip(1.0 + slab / 9.0, 0.0, 1.0) * smooth((c.noise(60, 4) - 0.50 + mossy) * 5.0), moss, 0.6)
    return slab


def _blades(c, soil, green, dry, share_dry, count, reach, cover_from):
    """Short strokes in every direction over bare soil."""
    _base(c, soil, 0.45)
    c.shade(np.full(c.alpha.shape, 0.74))
    c.relief += c.noise(40, 4) * 4.0
    cover = smooth((c.noise(120, 4) - cover_from) * 3.0)
    turn = smooth((c.noise(90, 3) - 1.0 + share_dry) * 3.0)[..., None]
    colour = np.array(green) * (1 - turn) + np.array(dry) * turn
    random = c.random()
    height, width = c.alpha.shape
    for _ in range(count):
        x, y = random.random_sample() * width, random.random_sample() * height
        dx, dy = random.random_sample() * 2 - 1, random.random_sample() * 2 - 1
        light, length = random.random_sample(), reach + int(random.random_sample() * reach)
        t = np.arange(length) / length
        bend = t * t * 0.35 * length * (light - 0.5)
        column = np.floor(x + dx * t * length * 1.3 + dy * bend).astype(int) % width
        row = np.floor(y + dy * t * length * 1.3 - dx * bend).astype(int) % height
        keep = cover[row, column] > light * 0.8
        row, column, t = row[keep], column[keep], t[keep]
        shade = (0.55 + 0.55 * t + 0.35 * (light - 0.5))[:, None]
        c.colour[row, column] = np.clip(colour[row, column] * shade, 0.0, 1.0)
        c.relief[row, column] = 3.0 + t * 3.0 + light


def _leaves(c, cell, more, colours):
    near, second, tag = c.cells(cell)
    leaf = np.clip((second - near) / 2.2 - 0.6, 0.0, 1.0) * (tag > more)
    step = (1.0 - more) / len(colours)
    for index, colour in enumerate(colours):
        low = more + step * index
        c.tint(leaf * ((tag > low) & (tag <= low + step)), colour, 0.8)
    c.relief += leaf * 2.0


# --- Millrace: a small town in its last autumn. Warm, mossy, full of leaves.

LEAVES = (rgb("7d5a2f"), rgb("6b4027"), rgb("8a7440"))


@tile("millrace.concrete")
def millrace_concrete(c):
    _base(c, rgb("837a68"), 0.24)
    _speck(c, 5.0, rgb("9a917d"), 0.25, 0.4, 0.4)
    _slabs(c, 128, 128, 0, 3.0, 1.2, 0.14, rgb("5a5d36"), 0.12)
    c.grime(0.25, 90)
    c.finish()


@tile("millrace.asphalt")
def millrace_asphalt(c):
    """Bleached by forty summers, with the stones showing."""
    _base(c, rgb("585650"), 0.26)
    _speck(c, 6.0, rgb("7f7b70"), 0.42, 0.45, 0.7)
    c.tint(smooth((c.noise(110, 3) - 0.60) * 6.0), rgb("47453f"), 0.45)
    c.grime(0.25, 100)
    c.shine[:] = 0.05
    c.finish()


@tile("millrace.grass")
def millrace_grass(c):
    _blades(c, p.DIRT, rgb("626838"), rgb("94834f"), 0.45, 9500, 8, 0.18)
    _leaves(c, 14.0, 0.86, LEAVES)
    c.finish()


@tile("millrace.dirt")
def millrace_dirt(c):
    soil(c, rgb("64503a"), rgb("857660"), 0.75)
    _leaves(c, 16.0, 0.92, LEAVES)
    c.finish()


# --- Brennock: a city of dark stone. Cold, square, dusted with what fell from above.


@tile("brennock.concrete")
def brennock_concrete(c):
    """Granite slabs of two meters, which also do for a floor indoors."""
    _base(c, rgb("62676d"), 0.20)
    _speck(c, 4.0, rgb("8d9196"), 0.30, 0.55, 0.3)
    _speck(c, 4.0, rgb("34373b"), 0.30, 0.70, 0.0)
    _slabs(c, 256, 128, 128, 2.2, 1.2, 0.17)
    dust = smooth((c.noise(120, 5) - 0.50) * 4.0)
    c.tint(dust, rgb("8a857b"), 0.22)
    c.shine[:] = 0.16 * (1.0 - dust)
    c.grime(0.25, 80)
    c.finish()


@tile("brennock.asphalt")
def brennock_asphalt(c):
    """Black and dense, laid new every spring until this one."""
    _base(c, rgb("393c41"), 0.24)
    _speck(c, 4.5, rgb("5b5f65"), 0.38, 0.45, 0.5)
    _speck(c, 9.0, rgb("8a857b"), 0.40, 0.955, 1.4)
    c.tint(smooth((c.noise(100, 5) - 0.56) * 5.0), rgb("6a675f"), 0.20)
    c.grime(0.2, 90)
    c.shine[:] = 0.14
    c.finish()


@tile("brennock.parking")
def brennock_parking(c):
    """A lot that was patched and patched again, in shades of grey."""
    _base(c, rgb("55575a"), 0.22)
    _speck(c, 5.0, rgb("7b7d7f"), 0.36, 0.45, 0.6)
    c.tint(smooth((c.noise(60, 5) - 0.52) * 4.0), rgb("3c3e42"), 0.40)
    c.grime(0.25, 80)
    c.shine[:] = 0.08
    c.finish()


@tile("brennock.gravel")
def brennock_gravel(c):
    """Broken brick, plaster and glass: what the houses are turning into."""
    _base(c, rgb("66625c"), 0.30)
    near, second, tag = c.cells(11.0)
    edge = np.clip((second - near) / 3.4, 0.0, 1.0)
    for low, colour in ((0.62, p.BRICK), (0.80, rgb("8f8b80")), (0.93, rgb("4d6266"))):
        c.tint((tag > low).astype(float), colour, 0.70)
    c.shade((0.60 + tag * 0.45) * (0.42 + 0.58 * edge))
    c.relief += edge * (2.0 + tag * 5.0)
    c.shine[:] = 0.4 * (tag > 0.93)
    c.grime(0.3, 80)
    c.finish()


@tile("brennock.grass")
def brennock_grass(c):
    """A park that everybody camped in."""
    _blades(c, rgb("4b443c"), rgb("4c553f"), rgb("6e6850"), 0.35, 9500, 6, 0.20)
    c.finish()


# --- The Stacks: rust, oil and coal. Black ground, orange water.


@tile("stacks.gravel")
def stacks_gravel(c):
    """Clinker and coal."""
    _base(c, rgb("46423f"), 0.34)
    near, second, tag = c.cells(9.0)
    edge = np.clip((second - near) / 3.0, 0.0, 1.0)
    c.shade((0.52 + tag * 0.62) * (0.42 + 0.58 * edge))
    c.relief += np.sqrt(edge) * (2.0 + tag * 3.5)
    c.tint(smooth((c.noise(40, 5) - 0.50) * 3.0), p.RUST, 0.30)
    c.shine[:] = 0.30 * edge * (tag > 0.8)
    c.finish()


@tile("stacks.dirt")
def stacks_dirt(c):
    soil(c, rgb("57402f"), rgb("6d6660"), 0.72, 0.8)
    c.tint(smooth((c.noise(40, 5) - 0.52) * 3.5), rgb("7a4524"), 0.36)
    c.finish()


@tile("stacks.grass")
def stacks_grass(c):
    """Weeds that have found something to live on in the slag."""
    _blades(c, rgb("45403b"), rgb("5d5f3a"), rgb("86753f"), 0.50, 8500, 10, 0.20)
    c.tint(smooth((c.noise(40, 5) - 0.54) * 3.5), p.RUST, 0.22)
    c.finish()


# --- Coldwater: high pasture and pine. Pale straw, red earth, deep shade.


@tile("coldwater.grass")
def coldwater_grass(c):
    """Uncut since the spring, and gone to straw."""
    _blades(c, rgb("584a35"), rgb("767445"), rgb("a99a66"), 0.58, 13000, 13, -0.12)
    c.finish()


@tile("coldwater.dirt")
def coldwater_dirt(c):
    soil(c, rgb("66513f"), rgb("8c8474"), 0.66, 0.35)
    c.finish()


@tile("coldwater.gravel")
def coldwater_gravel(c):
    """Round stones out of the river."""
    _base(c, rgb("85847b"), 0.26)
    near, second, tag = c.cells(11.0)
    edge = np.clip((second - near) / 5.5, 0.0, 1.0)
    c.tint((tag > 0.7).astype(float), rgb("8f7a66"), 0.5)
    c.tint((tag < 0.2).astype(float), rgb("596168"), 0.6)
    c.shade((0.66 + tag * 0.42) * (0.40 + 0.60 * np.sqrt(edge)))
    c.relief += np.sqrt(edge) * (3.0 + tag * 3.0)
    c.tint(smooth((c.noise(70, 4) - 0.60) * 6.0), rgb("6a6a42"), 0.35)
    c.finish()


@tile("coldwater.forest")
def coldwater_forest(c):
    """A brown floor of needles, where little light comes down."""
    _blades(c, rgb("33291f"), rgb("5d4229"), rgb("74583a"), 0.40, 12000, 5, 0.05)
    c.tint(smooth((c.noise(34, 5) - 0.52) * 3.5), rgb("49552f"), 0.50)
    c.finish()


# --- The Buffer: burnt twice and driven over. Ash on everything.


@tile("buffer.concrete")
def buffer_concrete(c):
    """Panels laid in a week, black where the fire stood on them."""
    _base(c, rgb("77736d"), 0.24)
    _slabs(c, 256, 128, 0, 3.0, 1.0, 0.10)
    c.tint(smooth((c.noise(90, 5) - 0.50) * 4.0), rgb("2a2826"), 0.50)
    c.tint(smooth((c.noise(60, 4) - 0.56) * 5.0), rgb("a5a19a"), 0.30)
    c.finish()


@tile("buffer.asphalt")
def buffer_asphalt(c):
    """It melted, and set again."""
    _base(c, rgb("454341"), 0.26)
    ripple = c.noise(26, 3)
    c.relief += ripple * 6.0
    c.shade(0.84 + ripple * 0.32)
    _speck(c, 5.0, rgb("6d6964"), 0.30, 0.6, 0.4)
    c.tint(smooth((c.noise(75, 5) - 0.52) * 5.0), rgb("99958e"), 0.32)
    c.shine[:] = 0.10
    c.finish()


@tile("buffer.gravel")
def buffer_gravel(c):
    _base(c, rgb("6f6c67"), 0.28)
    _speck(c, 8.0, rgb("8b8781"), 0.45, 0.25, 3.0)
    c.tint(smooth((c.noise(60, 5) - 0.50) * 5.0), rgb("35322f"), 0.42)
    c.finish()


@tile("buffer.dirt")
def buffer_dirt(c):
    """Earth and ash, turned over by tracks and rain."""
    soil(c, rgb("534c44"), rgb("7d7872"), 0.70, 0.5)
    c.tint(smooth((c.noise(50, 5) - 0.50) * 4.5), rgb("9b968e"), 0.36)
    c.finish()
