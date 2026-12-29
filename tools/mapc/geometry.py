"""Turns cells into few, large shapes: collision rectangles, shadow shapes and walkable areas.

Everything here uses whole world units, 32 to a cell, as in game/core/world/units.gd.
"""

from bisect import bisect_left, bisect_right
from collections import defaultdict
from collections.abc import Callable, Hashable, Iterable

CELL = 32
CHUNK = 16
CHUNK_UNITS = CELL * CHUNK

# All levels share one navigation map, and the engine joins areas whose edges coincide, even
# across levels. Different clearances and seams keep the edges of each level apart. The
# clearance is also the largest radius of a body that can follow a path without scraping.
CLEARANCE = {"below": 13, "street": 12, "roof": 14}
SEAM_SHIFT = {"below": -3, "street": 0, "roof": 3}

Rect = tuple[int, int, int, int]


def merge(cells: Iterable[tuple[int, int]]) -> list[Rect]:
    """Covers a set of cells with rectangles (x, y, width, height), growing right, then down."""
    rows: dict[int, list[int]] = defaultdict(list)
    for x, y in cells:
        rows[y].append(x)
    done: list[Rect] = []
    growing: dict[tuple[int, int], tuple[int, int]] = {}
    for y in sorted(rows):
        runs = []
        for x in sorted(rows[y]):
            if runs and runs[-1][1] == x:
                runs[-1][1] = x + 1
            else:
                runs.append([x, x + 1])
        still = {}
        for start, end in runs:
            top, bottom = growing.get((start, end), (y, y))
            if bottom != y:
                top = y
            still[(start, end)] = (top, y + 1)
        for run, (top, bottom) in growing.items():
            if still.get(run, (None,))[0] != top:
                done.append((run[0], top, run[1] - run[0], bottom - top))
        growing = still
    done += [(run[0], top, run[1] - run[0], end - top) for run, (top, end) in growing.items()]
    return sorted(done, key=lambda rect: (rect[1], rect[0]))


def _lines(count: int, margin: int, extra: Iterable[int]) -> list[int]:
    lines = set(extra)
    for index in range(count):
        start = index * CELL
        lines |= {start, start + margin, start + CELL - margin, start + CELL}
    return sorted(line for line in lines if 0 <= line <= count * CELL)


def shrink(
    width: int,
    height: int,
    margin: int,
    is_inside: Callable[[int, int], bool],
    owner_of: Callable[[int, int], Hashable],
    seams: tuple[Iterable[int], Iterable[int]] = ((), ()),
) -> dict[Hashable, list[Rect]]:
    """Pulls the outline of an area of cells in by a margin, and splits it between owners.

    `is_inside` takes a cell and is also asked about cells just outside the grid. `owner_of`
    takes a point in world units. The result is in world units.
    """
    xs, ys = _lines(width, margin, seams[0]), _lines(height, margin, seams[1])

    def near(low: int, high: int) -> range:
        return range((low - margin) // CELL, (high + margin - 1) // CELL + 1)

    columns = [near(xs[i], xs[i + 1]) for i in range(len(xs) - 1)]
    pieces: dict[Hashable, list[tuple[int, int]]] = defaultdict(list)
    for j in range(len(ys) - 1):
        rows = near(ys[j], ys[j + 1])
        for i, column in enumerate(columns):
            if all(is_inside(x, y) for y in rows for x in column):
                pieces[owner_of(xs[i], ys[j])].append((i, j))
    return {
        owner: [
            (xs[x], ys[y], xs[x + w] - xs[x], ys[y + h] - ys[y]) for x, y, w, h in merge(cells)
        ]
        for owner, cells in pieces.items()
    }


def outline(rects: Iterable[Rect]) -> Callable[[Rect], list[tuple[int, int]]]:
    """Returns a function that gives the corners of a rectangle, clockwise.

    The engine only joins two walkable polygons along an edge with the same two ends, so
    every corner of a neighbour that lies on a side becomes a corner of this rectangle too.
    """
    by_x: dict[int, set[int]] = defaultdict(set)
    by_y: dict[int, set[int]] = defaultdict(set)
    for x, y, w, h in rects:
        for corner_x in (x, x + w):
            for corner_y in (y, y + h):
                by_x[corner_x].add(corner_y)
                by_y[corner_y].add(corner_x)
    sorted_x = {key: sorted(values) for key, values in by_x.items()}
    sorted_y = {key: sorted(values) for key, values in by_y.items()}

    def between(values: list[int], low: int, high: int) -> list[int]:
        return values[bisect_left(values, low) : bisect_right(values, high)]

    def corners(rect: Rect) -> list[tuple[int, int]]:
        x, y, w, h = rect
        top = [(at, y) for at in between(sorted_y[y], x, x + w)]
        right = [(x + w, at) for at in between(sorted_x[x + w], y, y + h)]
        bottom = [(at, y + h) for at in reversed(between(sorted_y[y + h], x, x + w))]
        left = [(x, at) for at in reversed(between(sorted_x[x], y, y + h))]
        return top[:-1] + right[:-1] + bottom[:-1] + left[:-1]

    return corners
