"""Generators register what they draw here. Files in generators/ are found by scanning."""

import importlib
import pkgutil
import zlib
from collections.abc import Callable
from dataclasses import dataclass

from .canvas import Canvas

PIXELS_PER_METRE = 128


@dataclass(frozen=True)
class Asset:
    kind: str  # sprite or tile
    name: str  # feature.name
    width: int
    height: int
    pivot: tuple[int, int]
    seed: int
    draw: Callable[[Canvas], None]
    lit: bool = True

    @property
    def id(self) -> str:
        return f"{self.kind}.{self.name}"

    def paint(self) -> Canvas:
        canvas = Canvas(self.width, self.height, self.seed, wrap=self.kind == "tile")
        self.draw(canvas)
        return canvas


ASSETS: dict[str, Asset] = {}


def _add(kind, name, width, height, pivot, lit, draw):
    asset = Asset(kind, name, width, height, pivot, zlib.crc32(name.encode()), draw, lit)
    if asset.id in ASSETS:
        raise ValueError(f"{asset.id} is drawn twice")
    if width % 2 or height % 2:
        raise ValueError(f"{asset.id} needs an even size, not {width} x {height}")
    ASSETS[asset.id] = asset


def sprite(name: str, width: int, height: int, pivot=None, lit=True, **options):
    """Registers a sprite. Extra options go to the function, so one can draw several."""

    def register(draw):
        at = pivot or (width // 2, height // 2)
        _add("sprite", name, width, height, at, lit, lambda canvas: draw(canvas, **options))
        return draw

    return register


def tile(name: str, metres: int = 4, **options):
    """Registers a square texture that repeats without a seam."""

    def register(draw):
        size = metres * PIXELS_PER_METRE
        _add("tile", name, size, size, (0, 0), True, lambda canvas: draw(canvas, **options))
        return draw

    return register


def load_all() -> dict[str, Asset]:
    from . import generators

    for module in pkgutil.iter_modules(generators.__path__):
        importlib.import_module(f"{generators.__name__}.{module.name}")
    return dict(sorted(ASSETS.items()))
