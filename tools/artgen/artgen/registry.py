"""Generators register what they draw here. Files in generators/ are found by scanning."""

import importlib
import pkgutil
import zlib
from collections.abc import Callable
from dataclasses import dataclass

from .canvas import Canvas
from .shapes import turned

PIXELS_PER_METRE = 128


@dataclass(frozen=True)
class Asset:
    kind: str  # sprite, tile or icon
    name: str  # feature.name
    width: int
    height: int
    pivot: tuple[int, int]
    seed: int
    draw: Callable[[Canvas], None]
    lit: bool = True
    module: str = ""  # the file in generators/ that draws it

    @property
    def id(self) -> str:
        return f"{self.kind}.{self.name}"

    def paint(self) -> Canvas:
        canvas = Canvas(self.width, self.height, self.seed, wrap=self.kind == "tile")
        self.draw(canvas)
        return canvas


ASSETS: dict[str, Asset] = {}


def _add(kind, name, width, height, pivot, lit, draw, source):
    module = source.__module__.rpartition(".")[2]
    asset = Asset(kind, name, width, height, pivot, zlib.crc32(name.encode()), draw, lit, module)
    if asset.id in ASSETS:
        raise ValueError(f"{asset.id} is drawn twice")
    if width % 2 or height % 2:
        raise ValueError(f"{asset.id} needs an even size, not {width} x {height}")
    ASSETS[asset.id] = asset


def sprite(name: str, width: int, height: int, pivot=None, lit=True, **options):
    """Registers a sprite. Extra options go to the function, so one can draw several."""

    def register(draw):
        at = pivot or (width // 2, height // 2)
        _add("sprite", name, width, height, at, lit, lambda canvas: draw(canvas, **options), draw)
        return draw

    return register


def tile(name: str, metres: int = 4, **options):
    """Registers a square texture that repeats without a seam."""

    def register(draw):
        size = metres * PIXELS_PER_METRE
        _add("tile", name, size, size, (0, 0), True, lambda canvas: draw(canvas, **options), draw)
        return draw

    return register


def icon(name: str, turn: float = 0.0, zoom: float = 1.0, shift=(0, 0), **options):
    """Registers a picture for the inventory: 128 pixels square, with the light painted in.

    `turn`, `zoom` and `shift` fit in a drawing that was made for something else.
    """

    def register(draw):
        def paint(canvas):
            x, y = turned(canvas.x - shift[0], canvas.y - shift[1], turn)
            canvas.x, canvas.y = x / zoom, y / zoom
            draw(canvas, **options)
            canvas.bake()

        _add("icon", name, 128, 128, (64, 64), False, paint, draw)
        return draw

    return register


def load_all() -> dict[str, Asset]:
    from . import generators

    for module in pkgutil.iter_modules(generators.__path__):
        importlib.import_module(f"{generators.__name__}.{module.name}")
    return dict(sorted(ASSETS.items()))
