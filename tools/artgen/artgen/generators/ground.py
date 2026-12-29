"""Ground and floors. Every texture covers 4 by 4 metres and repeats without a seam."""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..registry import tile
from ..shapes import box, segment


def _base(c, colour, contrast: float, cell: float = 128.0):
    """A surface with broad patches and fine grain."""
    c.alpha[:] = 1.0
    c.colour[:] = colour
    c.shade(1.0 + (c.noise(cell, 6) - 0.5) * contrast)


def _hollow(c, period_x: float, period_y: float, offset: float = 0.0):
    """Distance to the edge of repeated slabs, negative inside. Rows can be staggered."""
    row = np.floor((c.y + c.height / 2) / period_y)
    x = (c.x + c.width / 2 + row * offset) % period_x - period_x / 2
    y = (c.y + c.height / 2) % period_y - period_y / 2
    column = np.floor((c.x + c.width / 2 + row * offset) / period_x) % round(c.width / period_x)
    tag = c.random().random_sample((64, 64))[row.astype(int) % 64, column.astype(int) % 64]
    return x, y, tag


def _cracks(c, count: int, length: int, width: float, depth: float):
    """Lines that wander and thin out. They leave one side and come back on the other."""
    random = c.random()
    height, wide = c.alpha.shape
    line = np.zeros((height, wide))
    window = np.arange(-14, 15)
    for _ in range(count):
        x, y = random.random_sample(2) * (wide, height)
        dx, dy = random.random_sample(2) * 2 - 1
        for step in range(length):
            dx, dy = np.array([dx, dy]) + (random.random_sample(2) - 0.5) * 1.1
            size = float(np.sqrt(dx * dx + dy * dy)) + 1e-6
            dx, dy = dx / size, dy / size
            row, column = int(y), int(x)
            px, py = (column + window + 0.5)[None, :], (row + window + 0.5)[:, None]
            thick = width * (1.0 - step / length)
            mark = np.clip(thick - segment(px, py, x, y, x + dx * 8, y + dy * 8, 0.0), 0.0, 1.0)
            place = np.ix_((row + window) % height, (column + window) % wide)
            line[place] = np.maximum(line[place], mark)
            x, y = x + dx * 8, y + dy * 8
    c.relief -= line * depth
    c.tint(line, p.INK, 0.75)


def soil(c, colour, stones, more, wet=0.0):
    """Trodden earth. Its stones have many sizes and lie in drifts, so that they form no pattern."""
    _base(c, colour, 0.50)
    lumps = c.noise(30, 5)
    c.relief += lumps * 7.0 + c.noise(7, 3) * 2.0
    c.shade(0.86 + lumps * 0.28)
    drift = smooth((c.noise(70, 4) - 0.44) * 5.0)
    for cell in (5.0, 8.0, 13.0):
        near, second, tag = c.cells(cell)
        stone = np.clip((second - near) / (cell * 0.3) - 0.5, 0.0, 1.0) * (tag > more) * drift
        c.tint(stone, stones, 0.6)
        c.relief += stone * cell * 0.22
    if wet:
        low = smooth((0.44 - lumps) * 8.0) * wet
        c.shade(1.0 - low * 0.35)
        c.shine[:] = 0.04 + low * 0.6
    c.grime(0.35, 80)


@tile("world.asphalt")
def asphalt(c):
    _base(c, p.ASPHALT, 0.34)
    near, _, tag = c.cells(6.0)
    stone = np.clip(1.0 - near / 3.2, 0.0, 1.0)
    c.relief += stone * 0.7
    c.shade(1.0 + stone * (tag - 0.35) * 0.45)
    patch = smooth((c.noise(170, 2) - 0.66) * 18.0)
    c.tint(patch, p.TAR, 0.55)
    _cracks(c, 5, 30, 1.8, 2.5)
    c.grime(0.35, 90)
    c.shine[:] = 0.05 + 0.15 * patch
    c.finish()


@tile("world.concrete")
def concrete(c):
    """Pavement slabs of one metre."""
    _base(c, p.CONCRETE, 0.26)
    x, y, tag = _hollow(c, 128, 128)
    c.shade(0.90 + tag * 0.2)
    slab = c.rough(box(x, y, 0, 0, 122, 122, 5), 1.6, 10)
    gap = np.clip(slab + 1.0, 0.0, 3.0) / 3.0
    c.relief += (tag - 0.5) * 1.5 - gap * 4.0 + c.noise(5, 2) * 0.9
    c.tint(gap, p.INK, 0.6)
    moss = gap * smooth((c.noise(70, 3) - 0.45) * 5.0)
    c.tint(moss, p.GRASS, 0.7)
    _cracks(c, 5, 22, 1.7, 2.5)
    c.grime(0.32, 60)
    c.finish()


@tile("world.dirt")
def dirt(c):
    """Trodden earth. Its stones have many sizes and lie in drifts, so that they form no pattern."""
    soil(c, p.DIRT, p.GRAVEL, 0.72)
    c.finish()


@tile("world.grass")
def grass(c):
    """Dying lawn: many short blades over soil, some of them still green."""
    _base(c, p.DIRT, 0.5)
    c.shade(np.full(c.alpha.shape, 0.72))
    cover = smooth((c.noise(130, 4) - 0.25) * 3.0)
    dry = smooth((c.noise(100, 3) - 0.4) * 3.0)
    colour = np.array(p.GRASS) * (1 - dry[..., None]) + np.array(p.GRASS_DRY) * dry[..., None]
    random = c.random()
    height, width = c.alpha.shape
    for _ in range(9000):
        x, y = random.random_sample() * width, random.random_sample() * height
        # A direction from two plain random numbers, so no trigonometry is needed.
        dx, dy = random.random_sample() * 2 - 1, random.random_sample() * 2 - 1
        light, length = random.random_sample(), 7 + int(random.random_sample() * 9)
        t = np.arange(length) / length
        bend = t * t * 5.0 * (light - 0.5)
        column = np.floor(x + dx * t * 12 + dy * bend).astype(int) % width
        row = np.floor(y + dy * t * 12 - dx * bend).astype(int) % height
        keep = cover[row, column] > light * 0.8
        row, column, t = row[keep], column[keep], t[keep]
        shade = (0.55 + 0.55 * t + 0.35 * (light - 0.5))[:, None]
        c.colour[row, column] = np.clip(colour[row, column] * shade, 0.0, 1.0)
        c.relief[row, column] = 1.0 + t * 3.0 + light
    c.shade(1.0 - (1.0 - cover) * 0.15)
    c.finish()


@tile("world.gravel")
def gravel(c):
    _base(c, p.GRAVEL, 0.3)
    near, second, tag = c.cells(8.5)
    edge = np.clip((second - near) / 3.0, 0.0, 1.0)
    c.shade((0.62 + tag * 0.55) * (0.45 + 0.55 * edge))
    c.relief += np.sqrt(edge) * (2.0 + tag * 3.0)
    c.grime(0.3, 80)
    c.finish()


@tile("world.roof_tar")
def roof_tar(c):
    """Flat roof: felt sheets with patched seams and standing damp."""
    _base(c, p.TAR, 0.35)
    c.shade(1.0 + (c.noise(3, 1) - 0.5) * 0.30)
    x, _, tag = _hollow(c, 128, 512)
    c.shade(0.88 + tag * 0.24)
    seam = np.clip(1.0 - np.abs(c.rough(np.abs(x) - 60, 2.0, 24)) / 5.0, 0.0, 1.0)
    c.relief += seam * 2.0
    c.tint(seam, p.INK, 0.45)
    damp = smooth((c.noise(150, 4) - 0.60) * 8.0)
    c.tint(damp, p.INK, 0.45)
    c.shine[:] = 0.06 + damp * 0.5
    c.grime(0.25, 60)
    c.finish()


@tile("world.floor_wood")
def floor_wood(c):
    """Boards 16 centimetres wide, worn and gapped."""
    _base(c, p.WOOD, 0.22)
    x, y, tag = _hollow(c, 256, 512 / 25, 91)
    grain = c.noise(10, 4, stretch=14)
    c.shade((0.74 + tag * 0.46) * (0.80 + grain * 0.36))
    board = box(x, y, 0, 0, 255, 19.5, 1)
    gap = np.clip(board + 1.2, 0.0, 1.6) / 1.6
    c.relief += (tag - 0.5) * 1.2 + grain * 1.0 - gap * 3.0
    c.tint(gap, p.INK, 0.8)
    worn = smooth((c.noise(120, 4) - 0.55) * 5.0)
    c.tint(worn, p.WOOD_PALE, 0.22)
    c.grime(0.42, 70)
    c.shine[:] = 0.10
    c.finish()


@tile("world.floor_lino")
def floor_lino(c):
    """A kitchen or shop floor in two faded colours."""
    _base(c, p.LINO, 0.16)
    x, y, tag = _hollow(c, 64, 64)
    column = np.floor((c.x + c.width / 2) / 64)
    row = np.floor((c.y + c.height / 2) / 64)
    c.tint(((column + row) % 2).astype(float), p.LINO_DARK, 0.85)
    c.shade(0.92 + tag * 0.16)
    gap = np.clip(box(x, y, 0, 0, 63, 63, 1) + 1.0, 0.0, 1.5) / 1.5
    lost = (tag > 0.93).astype(float) * (1.0 - gap)
    c.tint(lost, p.DIRT, 0.9)
    c.relief -= gap * 1.2 + lost * 3.0
    c.tint(gap, p.INK, 0.6)
    _cracks(c, 5, 16, 1.4, 1.0)
    c.grime(0.45, 80)
    c.shine[:] = 0.30 * (1.0 - lost)
    c.finish()


@tile("world.wall_brick", colour=p.BRICK, pale=0.10)
@tile("world.wall_block", colour=p.PLASTER, pale=0.0)
def wall(c, colour, pale):
    """The cut top of a wall, seen from above. Dark, so that rooms read at a glance."""
    _base(c, colour, 0.35)
    x, y, tag = _hollow(c, 64, 32, 32)
    c.shade((0.42 + tag * 0.16) * np.ones(c.alpha.shape))
    c.tint((tag > 0.86).astype(float), p.CONCRETE, pale)
    gap = np.clip(c.rough(box(x, y, 0, 0, 60, 28, 3), 1.5, 9) + 1.0, 0.0, 2.5) / 2.5
    c.relief += c.noise(7, 3) * 1.6 - gap * 2.5
    c.tint(gap, p.INK, 0.6)
    c.grime(0.5, 50)
    c.finish()
