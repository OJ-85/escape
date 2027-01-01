"""Decides which definitions, texts and assets the demo keeps. Used by stage.py.

Later acts are found by name, so new files of theirs stay out without a change here. What the
demo's own content names is always kept, whatever file it is in, so nothing it needs is missing.
"""

import csv
import json
import re
from pathlib import Path

# A file belongs to a later act when a part of its path, without the extension, is one of these.
LATER = {"brennock", "buffer", "coldwater", "stacks", "stacks_jobs", "main", "main_story"}
LATER |= {"under", "paper", "signal", "river", "air", "under_gallery", "samples"}
LATER |= {"brennock_finds", "buffer_finds", "coldwater_finds", "stacks_finds"}
LATER |= {"loading_" + region for region in ("brennock", "stacks", "coldwater", "buffer")}
LATER |= {"dahl", "imani", "kit", "rusk", "thole"}
LATER |= {"strand", "seat", "heists", "aftermath"}
# Steam does not want achievements in a demo.
LATER |= {"achievements"}
LATER |= {"foreman", "gavel", "roost", "caller", "cantor", "deep_choir", "first_playable"}
# The first act, everything it names, and the one route it puts on the board.
NEEDED = {"act1", "millrace"}
ROUTE = "route.signal"
NOT_KINDS = {"text", "extensions", "tuning", "locations"}
SCRIPTS = {".gd", ".tscn", ".tres", ".json", ".map", ".gdshader"}
WORD = re.compile(r"[a-z][a-z0-9_]*(?:\.[a-z0-9_]+)+")


# Text files that hold lines of all acts. Their keys stand in the data as they are, so an unused
# line belongs to something that was cut.
SHARED_TEXTS = {"side", "jobs", "encounters"}
# Later things with everyday names, which can stand in the key of a line that the first act shows.
EVERYDAY = {"air", "kit", "main", "paper", "river", "signal", "stacks", "under"}
PLACE = re.compile(r"location\.([a-z0-9_]+)\.")


def parts_of(path: Path) -> set[str]:
    return {part.split(".")[0] for part in path.parts}


def is_later(path: Path) -> bool:
    # brennock_scenes belongs to brennock.
    parts = {part.removesuffix("_scenes") for part in parts_of(path)}
    return bool(parts & LATER) and not parts & NEEDED


def names_later_place(item: dict) -> bool:
    places = (PLACE.match(text) for text in strings(item))
    return any(place and place[1] in LATER for place in places)


def strings(value) -> set[str]:
    """Every text in a piece of JSON."""
    if isinstance(value, str):
        return {value}
    if isinstance(value, dict):
        value = list(value.values())
    if isinstance(value, list):
        return set().union(*map(strings, value)) if value else set()
    return set()


class Definitions:
    def __init__(self, content: Path):
        self.content = content
        self.files: dict[Path, object] = {}
        self.defs: dict[str, dict] = {}
        self.origin: dict[str, Path] = {}
        for path in sorted(content.rglob("*.json")):
            inside = path.relative_to(content)
            if inside.parts[0] in NOT_KINDS or any(part.startswith("_") for part in inside.parts):
                continue
            data = json.loads(path.read_text())
            self.files[inside] = data
            for item in data if isinstance(data, list) else [data]:
                if isinstance(item, dict) and "id" in item:
                    self.defs[item["id"]] = item
                    self.origin[item["id"]] = inside
        self._close_route(self.defs[ROUTE])
        self.names = {id: (strings(item) & self.defs.keys()) - {id} for id, item in self.defs.items()}

    @staticmethod
    def _close_route(route: dict) -> None:
        """The board shows the route, but the way it ends stays in the full game."""
        route["finale"] = "quest.act1.bridge"
        route["ending"] = "ending.act1"
        route["requirements"].append(
            {
                "id": "full_game",
                "kind": "knowledge",
                "text_key": "demo.route",
                "hint_key": "demo.route_hint",
                "when": [{"if": "region", "region": "region.brennock"}],
            }
        )

    def choose(self) -> tuple[set[str], set[str]]:
        """The definitions to keep, and those of them that are only here because act 1 names them."""
        # No other region may come in this way: without its definition, the bridge ends the demo.
        barred = {i for i in self.defs if i.startswith("region.") and is_later(self.origin[i])}
        later = {id for id in self.defs if is_later(self.origin[id])}
        needed = {id for id in self.defs if parts_of(self.origin[id]) & NEEDED} - later
        needed.add(ROUTE)
        waiting = list(needed)
        while waiting:
            for id in self.names[waiting.pop()] - needed - barred:
                needed.add(id)
                waiting.append(id)
        elsewhere = {id for id, item in self.defs.items() if names_later_place(item)}
        kept = (self.defs.keys() - later - elsewhere) | needed
        while True:
            broken = {id for id in kept - needed if self.names[id] - kept}
            if not broken:
                return kept, needed & later
            kept -= broken

    def write(self, kept: set[str]) -> None:
        for inside, data in self.files.items():
            path = self.content / inside
            if isinstance(data, list):
                left = [item for item in data if item.get("id") in kept]
                if not left:
                    path.unlink()
                elif len(left) < len(data):
                    path.write_text(json.dumps(left, ensure_ascii=False, indent=2) + "\n")
            elif data.get("id") not in kept:
                path.unlink()
            elif data["id"] == ROUTE:
                path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")


def words_in(folders: list[Path]) -> set[str]:
    """Everything that looks like an ID or a text key in scripts and data."""
    found: set[str] = set()
    for folder in folders:
        for path in folder.rglob("*"):
            if path.suffix in SCRIPTS and path.is_file():
                found.update(WORD.findall(path.read_text(errors="replace")))
    return found


def later_key(key: str) -> bool:
    """A line about a companion, a place or a boss that comes later, in a file that others share."""
    return bool(set(key.split(".")) & (LATER - EVERYDAY))


def cut_texts(text: Path, used: set[str]) -> int:
    """Takes unused lines out of the text files of later acts, so that nobody reads them early."""
    removed = 0
    # Translations lie in folders of their own, with the same file names.
    for path in sorted(text.rglob("*.csv")):
        whole_file = is_later(Path(path.name)) or path.stem in SHARED_TEXTS
        with path.open(newline="", encoding="utf-8") as file:
            header, *rows = csv.reader(file)
        left = [row for row in rows if row and (row[0] in used or not (whole_file or later_key(row[0])))]
        removed += len(rows) - len(left)
        if left:
            if len(left) < len(rows):
                write_csv(path, [header, *left])
        else:
            for file in path.parent.glob(path.stem + ".*"):
                file.unlink()
    return removed


def write_csv(path: Path, rows: list[list[str]]) -> None:
    with path.open("w", newline="", encoding="utf-8") as file:
        csv.writer(file, lineterminator="\n").writerows(rows)


def is_named(asset: str, used: set[str]) -> bool:
    """A sound may be named without the number of its version, so a longer ID counts too."""
    parts = asset.split(".")
    return any(".".join(parts[:count]) in used for count in range(2, len(parts) + 1))


def picture_of(entry: dict) -> str:
    """A lit picture is a .tres that joins images beside it, which have entries of their own."""
    path = Path(entry["path"])
    return str(path.parent / re.sub(r"_[ns]$", "", path.stem))


def cut_assets(root: Path, used: set[str]) -> int:
    """Takes out art and sound of later acts that nothing left names. Returns the bytes saved."""
    saved = 0
    for manifest in sorted((root / "assets/manifest").glob("*.json")):
        entries = json.loads(manifest.read_text())
        needed = {picture_of(entry) for entry in entries if is_named(entry["id"], used)}
        left = []
        for entry in entries:
            # Item-specific icons share a folder across acts. Keep only the ones
            # named by the surviving items, including evidence pulled into act one.
            own_icon = entry["id"].startswith("icon.own.")
            if picture_of(entry) in needed or (not own_icon and not is_later(Path(entry["path"]))):
                left.append(entry)
                continue
            for file in (root / entry["path"], root / (entry["path"] + ".import")):
                if file.exists():
                    saved += file.stat().st_size
                    file.unlink()
        for entry in left:
            if not (root / entry["path"]).exists():
                raise SystemExit(f"{entry['id']} lost its file {entry['path']}")
        if len(left) < len(entries):
            manifest.write_text(json.dumps(left, indent=1) + "\n")
    return saved
