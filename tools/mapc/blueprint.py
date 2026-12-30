"""Reads a map blueprint. The format is fixed in docs/contracts/map_blueprints.md."""

import re
from dataclasses import dataclass, field
from pathlib import Path

LEVELS = ("below", "street", "roof")
PHYSICS = ("solid", "low", "veil", "gap")
ID = re.compile(r"^[a-z][a-z0-9_]*(\.[a-z0-9_]+)+$")
WORD = re.compile(r"^[a-z][a-z0-9_]*$")
NUMBER = re.compile(r"^\d+(\.\d+)?$")
COLOUR = re.compile(r"^#[0-9a-f]{6}$")

# Character: (type, physics). Doors and windows bring their own collision at run time.
BASE = {
    ".": ("floor", ""),
    ",": ("void", ""),
    "#": ("wall", "solid"),
    "=": ("window", "low"),
    "+": ("door", ""),
    "_": ("edge", "low"),
    "%": ("obstacle", "low"),
    "~": ("growth", "veil"),
    "E": ("exit", ""),
}

# Keys of the types the contract names: (required, optional). Other types take any keys.
KEYS = {
    "container": ({"kind", "loot"}, set()),
    "spawn": (set(), {"enemy", "npc", "state", "chance", "unless", "only"}),
    "light": (set(), {"colour", "radius_m", "uv", "powered", "flicker"}),
    "link": ({"to", "kind"}, {"line"}),
    "anchor": ({"line"}, set()),
    "door": (set(), {"lock", "key"}),
    "tile": ({"asset"}, {"physics"}),
    "prop": ({"asset"}, {"physics", "angle"}),
    "room": ({"size"}, {"daylight", "sound"}),
    "den_drop": ({"line"}, set()),
    "den_landing": ({"line"}, set()),
}
LINK_KINDS = ("ladder", "pipe", "ledge", "stairs", "hatch", "zipline")
NUMBERS = ("radius_m", "chance", "flicker", "daylight", "angle")
SHARES = ("chance", "flicker", "daylight")
SOUNDS = ("interior", "sewer", "mine")
ROOM_SIZE = re.compile(r"^[1-9]\d*x[1-9]\d*$")
SWITCHES = ("uv", "powered")


@dataclass(frozen=True)
class Problem:
    line: int
    text: str
    is_error: bool = True


@dataclass(frozen=True)
class Kind:
    """What one character means."""

    type: str
    physics: str = ""
    floor: bool = True
    props: dict = field(default_factory=dict, hash=False)

    @property
    def walkable(self) -> bool:
        return self.type != "void" and self.physics in ("", "veil")

    @property
    def is_marker(self) -> bool:
        plain = ("floor", "void", "wall", "edge", "obstacle", "growth", "tile", "prop")
        return self.type not in plain


@dataclass
class Blueprint:
    path: Path
    id: str = ""
    name: str = ""
    width: int = 0
    height: int = 0
    tags: list = field(default_factory=list)
    legend: dict = field(default_factory=dict)
    legend_lines: dict = field(default_factory=dict)
    grids: dict = field(default_factory=dict)
    grid_lines: dict = field(default_factory=dict)
    problems: list = field(default_factory=list)

    def error(self, line: int, text: str) -> None:
        self.problems.append(Problem(line, text))

    def warn(self, line: int, text: str) -> None:
        self.problems.append(Problem(line, text, False))

    @property
    def failed(self) -> bool:
        return any(problem.is_error for problem in self.problems)

    def inside(self, x: int, y: int) -> bool:
        return 0 <= x < self.width and 0 <= y < self.height

    def kind(self, level: str, x: int, y: int) -> Kind:
        """Missing levels and everything outside the grid are empty."""
        if level not in self.grids or not self.inside(x, y):
            return self.legend[","]
        return self.legend[self.grids[level][y][x]]

    def physics(self, level: str, x: int, y: int) -> str:
        kind = self.kind(level, x, y)
        return "gap" if kind.type == "void" and level == "roof" else kind.physics

    def cells(self, level: str):
        if level in self.grids:
            for y in range(self.height):
                for x in range(self.width):
                    yield x, y, self.kind(level, x, y)

    def markers(self):
        for level in LEVELS:
            for x, y, kind in self.cells(level):
                if kind.is_marker:
                    yield level, x, y, kind

    def link_target(self, level: str, x: int, y: int) -> str:
        """The level a link leads to, or "" when that is unclear.

        One legend character may stand for both ends. The end on the target level then leads
        back to the level that the other end is on.
        """
        target = self.kind(level, x, y).props["to"]
        if target != level or self.kind(level, x, y).props["kind"] == "zipline":
            return target
        for other in LEVELS:
            kind = self.kind(other, x, y)
            if other != level and kind.type == "link" and kind.props["to"] == level:
                return other
        return ""

    def zipline_ends(self, level: str, x: int, y: int) -> list[tuple[int, int]]:
        """The anchors that a zipline could lead to. A good map has exactly one."""
        start = self.kind(level, x, y).props
        return [
            (end_x, end_y)
            for end_x, end_y, kind in self.cells(start["to"])
            if kind.type == "anchor" and kind.props["line"] == start.get("line")
        ]

    def line_of(self, level: str, y: int) -> int:
        return self.grid_lines[level] + y


def parse(text: str, path: Path) -> Blueprint:
    blueprint = Blueprint(path)
    blueprint.legend = {char: Kind(*meaning) for char, meaning in BASE.items()}
    lines = text.split("\n")
    seen: set[str] = set()
    in_legend = False
    index = 0
    while index < len(lines):
        line, number = lines[index], index + 1
        index += 1
        if "\t" in line:
            blueprint.error(number, "tabs are not allowed")
        if not line.strip() or line.startswith("//"):
            continue
        if not line.startswith("@"):
            if in_legend:
                _read_legend(blueprint, line, number)
            else:
                blueprint.error(number, f"unexpected line: {line.strip()[:40]}")
            continue
        word, _, rest = line[1:].partition(" ")
        rest = rest.strip()
        in_legend = word == "legend"
        if word == "level":
            index = _read_level(blueprint, rest, lines, index)
            continue
        if word in seen:
            blueprint.error(number, f"@{word} is given twice")
        seen.add(word)
        _read_header(blueprint, word, rest, number)
    for word in ("location", "name", "size"):
        if word not in seen:
            blueprint.error(1, f"@{word} is missing")
    if "street" not in blueprint.grids:
        blueprint.error(1, "@level street is missing")
    return blueprint


def _read_header(blueprint: Blueprint, word: str, rest: str, number: int) -> None:
    if word == "location":
        blueprint.id = rest
        if not (ID.match(rest) and rest.startswith("location.") and rest.count(".") == 2):
            blueprint.error(number, "the ID must look like location.<region>.<name>")
        elif rest.rsplit(".", 1)[1] != blueprint.path.stem:
            blueprint.error(number, f"the ID must end with the file name, {blueprint.path.stem}")
    elif word == "name":
        blueprint.name = rest
    elif word == "tags":
        blueprint.tags = rest.split()
        for tag in blueprint.tags:
            if not WORD.match(tag):
                blueprint.error(number, f"{tag} is not a valid tag")
    elif word == "size":
        if match := re.fullmatch(r"([1-9]\d*) ([1-9]\d*)", rest):
            blueprint.width, blueprint.height = int(match[1]), int(match[2])
        else:
            blueprint.error(number, "@size needs a width and a height in cells")
    elif word != "legend":
        blueprint.error(number, f"unknown directive @{word}")


def _read_legend(blueprint: Blueprint, line: str, number: int) -> None:
    char, _, rest = line.partition(" ")
    words = rest.split()
    if len(char) != 1 or not words:
        blueprint.error(number, "a legend entry is <character> <type> [key=value ...]")
        return
    if char in BASE:
        blueprint.error(number, f"{char} is in the base legend and cannot be changed")
        return
    if char in blueprint.legend:
        blueprint.error(number, f"{char} is already in the legend")
        return
    type_name, props = words[0], {}
    if not WORD.match(type_name) or (type_name != "door" and type_name in _base_types()):
        blueprint.error(number, f"{type_name} cannot be used as a type")
    for word in words[1:]:
        key, equals, value = word.partition("=")
        if not equals or not value or not WORD.match(key) or key in props:
            blueprint.error(number, f"{word} is not a key=value pair, or its key is repeated")
        else:
            props[key] = value
    floor = props.pop("floor", "") != "none"
    _check_props(blueprint, type_name, props, number)
    physics = props.pop("physics", "") if type_name in ("tile", "prop") else ""
    if type_name == "container":
        physics = "low"
    blueprint.legend[char] = Kind(type_name, physics, floor, props)
    blueprint.legend_lines[char] = number


def _base_types() -> set[str]:
    return {meaning[0] for meaning in BASE.values()}


def _check_props(blueprint: Blueprint, type_name: str, props: dict, number: int) -> None:
    def expect(is_good: bool, text: str) -> None:
        if not is_good:
            blueprint.error(number, f"{type_name}: {text}")

    if type_name in KEYS:
        required, optional = KEYS[type_name]
        for key in sorted(required - props.keys()):
            expect(False, f"{key} is missing")
        for key in sorted(props.keys() - required - optional):
            expect(False, f"unknown key {key}")
    if type_name == "spawn":
        expect(("enemy" in props) != ("npc" in props), "give either enemy or npc")
    if type_name == "link":
        expect(props.get("to", "street") in LEVELS, "to must be below, street or roof")
        is_zipline = props.get("kind") == "zipline"
        expect(is_zipline == ("line" in props), "a zipline, and nothing else, has a line")
        expect(props.get("kind", "ladder") in LINK_KINDS, f"kind is one of {', '.join(LINK_KINDS)}")
    if type_name in ("tile", "prop") and "physics" in props:
        expect(props["physics"] in PHYSICS, f"physics is one of {', '.join(PHYSICS)}")
    for key in NUMBERS:
        if type_name in KEYS and key in props:
            is_number = bool(NUMBER.match(props[key]))
            expect(is_number, f"{key} must be a number")
            if is_number and key in SHARES:
                expect(float(props[key]) <= 1, f"{key} is at most 1")
    if type_name == "room":
        expect(bool(ROOM_SIZE.match(props.get("size", "1x1"))), "size looks like 6x4")
        expect(props.get("sound", "interior") in SOUNDS, f"sound is one of {', '.join(SOUNDS)}")
    if type_name == "light":
        for key in SWITCHES:
            expect(props.get(key, "true") in ("true", "false"), f"{key} is true or false")
        expect(bool(COLOUR.match(props.get("colour", "#ffffff"))), "colour looks like #ffd9a0")


def _read_level(blueprint: Blueprint, name: str, lines: list[str], index: int) -> int:
    """Reads exactly as many rows as @size says, so any character may start a row."""
    number = index
    if name not in LEVELS or name in blueprint.grids:
        blueprint.error(number, f"@level {name} is unknown or given twice")
    if not blueprint.height:
        blueprint.error(number, "@size must come before the first @level")
        return len(lines)
    rows = lines[index : index + blueprint.height]
    grid = []
    for offset, row in enumerate(rows):
        if len(row) != blueprint.width:
            blueprint.error(
                index + offset + 1, f"the row has {len(row)} cells, not {blueprint.width}"
            )
        for column, char in enumerate(row):
            if char not in blueprint.legend:
                blueprint.error(
                    index + offset + 1, f"unknown character {char!r} in column {column + 1}"
                )
        known = "".join(char if char in blueprint.legend else "," for char in row)
        grid.append(known[: blueprint.width].ljust(blueprint.width, ","))
    if len(rows) < blueprint.height:
        blueprint.error(len(lines), f"level {name} has too few rows")
        grid += ["," * blueprint.width] * (blueprint.height - len(rows))
    if name in LEVELS:
        blueprint.grids[name] = grid
        blueprint.grid_lines[name] = index + 1
    return index + blueprint.height
