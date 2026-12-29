"""Writes a blueprint as a Godot scene: a MapLocation with one MapPart per chunk and level."""

from collections import defaultdict

import geometry
from blueprint import LEVELS, NUMBERS, PHYSICS, SWITCHES, Blueprint, Kind
from geometry import CELL, CHUNK, CHUNK_UNITS, CLEARANCE, SEAM_SHIFT
from validate import SIDES, door_axis

SCRIPTS = "res://game/world/"
GROUND = {"below": "tunnel", "street": "floor", "roof": "roof"}
TOPS = ("wall", "edge", "obstacle", "growth")
CORNERS = ((-1, -1), (1, -1), (1, 1), (-1, 1))
NO_TILE = "."
FIRST_TILE = ord("0")
MAX_TILES = ord("[") - FIRST_TILE + 1

Chunk = tuple[int, int]


class Part:
    def __init__(self) -> None:
        self.palette: list[str] = []
        self.ground = [[NO_TILE] * CHUNK for _ in range(CHUNK)]
        self.top = [[NO_TILE] * CHUNK for _ in range(CHUNK)]
        self.cells: dict[str, list[tuple[int, int]]] = defaultdict(list)
        self.walk: list[list[tuple[int, int]]] = []
        self.props: list[tuple[int, int, str, float]] = []
        self.markers: list[str] = []

    def tile(self, name: str) -> str:
        if name not in self.palette:
            self.palette.append(name)
        return chr(FIRST_TILE + self.palette.index(name))

    @property
    def is_empty(self) -> bool:
        return not (self.palette or self.cells or self.markers or self.props)


def emit(blueprint: Blueprint) -> str:
    parts = {level: _build_level(blueprint, level) for level in LEVELS if level in blueprint.grids}
    resources, names = [], []
    for level, chunks in parts.items():
        for chunk, part in sorted(chunks.items(), key=lambda item: (item[0][1], item[0][0])):
            if part.is_empty:
                continue
            if len(part.palette) > MAX_TILES:
                raise ValueError(f"more than {MAX_TILES} different tiles in one chunk")
            names.append(f"{level}_{chunk[0]}_{chunk[1]}")
            resources.append(_part_text(names[-1], level, chunk, part))
    header = [
        f"[gd_scene load_steps={len(names) + 3} format=3]",
        "",
        f"; Compiled from {blueprint.path.name} by tools/mapc. Do not edit.",
        f'[ext_resource type="Script" path="{SCRIPTS}map_location.gd" id="1"]',
        f'[ext_resource type="Script" path="{SCRIPTS}map_part.gd" id="2"]',
        "",
    ]
    node = blueprint.path.stem.title().replace("_", "")
    listed = ", ".join(f'SubResource("{name}")' for name in names)
    footer = [
        f'[node name="{node}" type="Node2D"]',
        'script = ExtResource("1")',
        f'location_id = &"{blueprint.id}"',
        f'name_key = &"{blueprint.name}"',
        f"tags = {_strings(blueprint.tags)}",
        f"size_cells = Vector2i({blueprint.width}, {blueprint.height})",
        f'parts = Array[ExtResource("2")]([{listed}])',
        "",
    ]
    return "\n".join(header + resources + footer)


def _build_level(blueprint: Blueprint, level: str) -> dict[Chunk, Part]:
    parts: dict[Chunk, Part] = defaultdict(Part)
    for x, y, kind in blueprint.cells(level):
        part = parts[(x // CHUNK, y // CHUNK)]
        _add_tiles(part, x % CHUNK, y % CHUNK, kind, _ground(blueprint, level, x, y))
        physics = blueprint.physics(level, x, y)
        # Windows and containers are things with a body of their own.
        if physics and not kind.is_marker:
            part.cells[physics].append((x % CHUNK, y % CHUNK))
        if kind.type == "prop":
            part.props.append((x % CHUNK, y % CHUNK, kind.props["asset"], float(kind.props.get("angle", 0))))
    door_ways = _add_navigation(blueprint, level, parts)
    for x, y, kind in blueprint.cells(level):
        if kind.is_marker:
            props = dict(kind.props)
            if kind.type == "door":
                props["axis"] = door_axis(blueprint, level, x, y)
            if kind.type == "link":
                props["to"] = blueprint.link_target(level, x, y)
                if kind.props["kind"] == "zipline":
                    props["land"] = "{} {}".format(*blueprint.zipline_ends(level, x, y)[0])
            way = door_ways.get((x, y), [])
            parts[(x // CHUNK, y // CHUNK)].markers.append(_marker_text(x, y, kind.type, props, way))
    _add_vaults(blueprint, level, parts)
    return parts


def _ground(blueprint: Blueprint, level: str, x: int, y: int) -> str:
    """The ground tile of a cell. Things that stand on the floor take over the floor beside them."""
    kind = blueprint.kind(level, x, y)
    if kind.type == "tile":
        return kind.props["asset"]
    if kind.is_marker or kind.type == "prop":
        for dx, dy in SIDES + CORNERS:
            beside = blueprint.kind(level, x + dx, y + dy)
            if beside.type == "floor":
                break
            if beside.type == "tile" and beside.walkable:
                return beside.props["asset"]
    return GROUND[level]


def _add_tiles(part: Part, x: int, y: int, kind: Kind, ground: str) -> None:
    if kind.type == "void":
        return
    if kind.floor:
        part.ground[y][x] = part.tile(ground)
    if kind.type in TOPS:
        part.top[y][x] = part.tile(kind.type)


def _add_navigation(blueprint: Blueprint, level: str, parts: dict[Chunk, Part]) -> dict:
    """Fills in the walkable polygons. Doorways are returned apart, because doors own them."""
    shift = SEAM_SHIFT[level]

    def is_open(x: int, y: int) -> bool:
        # Whatever lies outside is somebody else's, but the way out must not be pinched.
        return not blueprint.inside(x, y) or blueprint.kind(level, x, y).walkable

    def chunk_at(at: int, cells: int) -> int:
        return min(max((at - shift) // CHUNK_UNITS, 0), (cells - 1) // CHUNK)

    def owner(x: int, y: int) -> tuple:
        if blueprint.kind(level, x // CELL, y // CELL).type == "door":
            return ("door", x // CELL, y // CELL)
        return ("chunk", chunk_at(x, blueprint.width), chunk_at(y, blueprint.height))

    def seams(cells: int) -> list[int]:
        return [at + shift for at in range(CHUNK_UNITS, cells * CELL, CHUNK_UNITS)]

    areas = geometry.shrink(
        blueprint.width,
        blueprint.height,
        CLEARANCE[level],
        is_open,
        owner,
        (seams(blueprint.width), seams(blueprint.height)),
    )
    corners = geometry.outline(rect for rects in areas.values() for rect in rects)
    door_ways = {}
    for (kind, x, y), rects in areas.items():
        size = CELL if kind == "door" else CHUNK_UNITS
        polygons = [[(px - x * size, py - y * size) for px, py in corners(rect)] for rect in rects]
        if kind == "chunk":
            parts[(x, y)].walk = polygons
        else:
            door_ways[(x, y)] = polygons[0]
    return door_ways


def _add_vaults(blueprint: Blueprint, level: str, parts: dict[Chunk, Part]) -> None:
    """Marks where a low thing one cell thick can be vaulted, for characters that find their way.

    One marker covers a straight run. Its way joins the walkable areas on both sides, a little
    narrower than they are, because the engine drops edges that coincide.
    """

    def is_open(x: int, y: int) -> bool:
        kind = blueprint.kind(level, x, y)
        return kind.walkable and kind.type != "door"

    def crossed(x: int, y: int, dx: int, dy: int) -> bool:
        # A window is only a way through once it is smashed.
        if blueprint.physics(level, x, y) != "low" or blueprint.kind(level, x, y).type == "window":
            return False
        return is_open(x - dx, y - dy) and is_open(x + dx, y + dy)

    reach = CLEARANCE[level]
    for axis, (dx, dy) in {"x": (1, 0), "y": (0, 1)}.items():
        cells = [(x, y) for x, y, _ in blueprint.cells(level) if crossed(x, y, dx, dy)]
        # The run goes along the obstacle, so across the direction of the vault.
        cells.sort(key=lambda cell: (cell[0], cell[1]) if axis == "x" else (cell[1], cell[0]))
        runs: list[list[tuple[int, int]]] = []
        for x, y in cells:
            before = (x - dy, y - dx)
            if runs and runs[-1][-1] == before and (x * dy + y * dx) % CHUNK:
                runs[-1].append((x, y))
            else:
                runs.append([(x, y)])
        for run in runs:
            x, y = run[0]
            low, high = reach + 1, len(run) * CELL - reach - 1
            way = [(low, -reach), (high, -reach), (high, CELL + reach), (low, CELL + reach)]
            if axis == "x":
                way = [(b, a) for a, b in reversed(way)]
            text = _marker_text(x, y, "vault", {"axis": axis}, way)
            parts[(x // CHUNK, y // CHUNK)].markers.append(text)


# --- Text


def _part_text(name: str, level: str, chunk: Chunk, part: Part) -> str:
    lines = [
        f'[sub_resource type="Resource" id="{name}"]',
        'script = ExtResource("2")',
        f"level = {LEVELS.index(level)}",
        f"chunk = Vector2i({chunk[0]}, {chunk[1]})",
        f"palette = {_strings(part.palette)}",
        f"ground = {_strings(''.join(row) for row in part.ground)}",
        f"top = {_strings(''.join(row) for row in part.top)}",
    ]
    for physics in PHYSICS:
        if part.cells[physics]:
            lines.append(f"{physics} = {_rects(geometry.merge(part.cells[physics]))}")
    if part.walk:
        points = sorted({point for polygon in part.walk for point in polygon})
        index = {point: at for at, point in enumerate(points)}
        polygons = ", ".join(
            f"PackedInt32Array({', '.join(str(index[point]) for point in polygon)})"
            for polygon in part.walk
        )
        lines.append(f"walk_points = {_points(points)}")
        lines.append(f"walk_polygons = Array[PackedInt32Array]([{polygons}])")
    if part.props:
        cells = ", ".join(f"Vector2i({x}, {y})" for x, y, _, _ in part.props)
        lines.append(f"prop_cells = Array[Vector2i]([{cells}])")
        lines.append(f"prop_assets = {_strings(asset for _, _, asset, _ in part.props)}")
        if any(angle for _, _, _, angle in part.props):
            angles = ", ".join(f"{angle:g}" for _, _, _, angle in part.props)
            lines.append(f"prop_angles = PackedFloat32Array({angles})")
    if part.markers:
        lines.append("markers = Array[Dictionary]([" + ", ".join(part.markers) + "])")
    return "\n".join(lines) + "\n"


def _marker_text(x: int, y: int, type_name: str, props: dict, way: list) -> str:
    """The cell counts from the corner of the location, because the save ID is made from it."""
    pairs = ", ".join(f'"{key}": {_value(key, props[key])}' for key in sorted(props))
    text = f'{{"type": &"{type_name}", "cell": Vector2i({x}, {y}), "props": {{{pairs}}}'
    return text + (f', "way": {_points(way)}}}' if way else "}")


def _value(key: str, value: str) -> str:
    if key in NUMBERS:
        return repr(float(value))
    if key in SWITCHES:
        return value
    return _quoted(value)


def _quoted(text: str) -> str:
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def _strings(texts) -> str:
    return f"PackedStringArray({', '.join(_quoted(text) for text in texts)})"


def _rects(rects: list[geometry.Rect]) -> str:
    return f"PackedInt32Array({', '.join(str(number) for rect in rects for number in rect)})"


def _points(points) -> str:
    return f"PackedVector2Array({', '.join(f'{x}, {y}' for x, y in points)})"
