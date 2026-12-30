"""Finds words for the player that are written into code or data, where nobody can translate them."""

import json
import re
from pathlib import Path

from loc_texts import ROOT

# What only developers see.
SKIPPED_FILES = re.compile(
    r"/sandbox/|_commands\.gd$|overlay\.gd$|/core/(debug|sandbox|content)/"
    r"|/benchmark/|/region_check\.gd$|content/tuning/accessibility\.json$"
)
# Names, and an answer of a graphics driver.
ALLOWED = {"Godot Engine", "basic render"}
SKIPPED_CALLS = re.compile(
    r"\b(push_error|push_warning|print|printerr|print_rich|prints|assert|expect)\s*\("
    r"|JavaScriptBridge|WEBGL|RegEx|Expression|_problem\(|OS\.get_cmdline"
)
LITERAL = re.compile(r'[&^]?"((?:[^"\\]|\\.)*)"')
WORDS = re.compile(r"[A-Za-z]{2,}[,.!?']? +[A-Za-z]{2,}")
# A single word counts too where it goes straight to the screen.
SHOWN = re.compile(
    r"(?:\.(?:text|title|placeholder_text|tooltip_text) = "
    r"|(?:label|button|UiColumnHeading\.create)\()"
    r'"([^"]*)"'
)
KEY = re.compile(r"^[\w%]+(\.[\w%]*)+$")
SKIPPED_DATA = {
    "jobs": "tools/jobs writes their texts into content/text/jobs.csv",
    "text": "the texts themselves",
}
# Fields that no player sees, or that are names which stay as they are.
SKIPPED_FIELDS = {"names", "name", "author", "comment", "note", "description", "silent"}


def without_comments(line: str) -> str:
    quote = False
    for index, letter in enumerate(line):
        if letter == '"' and (index == 0 or line[index - 1] != "\\"):
            quote = not quote
        elif letter == "#" and not quote:
            return line[:index]
    return line


def statements(source: str) -> list[tuple[int, str]]:
    """Whole statements, because a call may go over several lines."""
    result: list[tuple[int, str]] = []
    depth = 0
    for number, raw in enumerate(source.splitlines(), 1):
        line = without_comments(raw)
        bare = LITERAL.sub("", line)
        if depth > 0 and result:
            result[-1] = (result[-1][0], result[-1][1] + " " + line.strip())
        else:
            result.append((number, line.strip()))
        depth = max(depth + sum(bare.count(c) for c in "([{") - sum(bare.count(c) for c in ")]}"), 0)
    return result


def in_scripts(root: Path = ROOT) -> list[str]:
    found = []
    for path in sorted((root / "game").rglob("*.gd")):
        name = path.relative_to(root).as_posix()
        if SKIPPED_FILES.search("/" + name):
            continue
        for number, statement in statements(path.read_text(encoding="utf-8")):
            if SKIPPED_CALLS.search(statement):
                continue
            shown = [text for text in SHOWN.findall(statement) if re.search("[A-Za-z]{2,}", text)]
            shown = [text for text in shown if not KEY.match(text)]
            spoken = [text for text in LITERAL.findall(statement) if WORDS.search(text)]
            spoken = [text for text in spoken if text not in ALLOWED]
            for text in dict.fromkeys(shown + spoken):
                found.append(f'{name}:{number}: "{text}"')
    for path in sorted((root / "game").rglob("*.tscn")):
        name = path.relative_to(root).as_posix()
        if SKIPPED_FILES.search("/" + name):
            continue
        for text in re.findall(r'^(?:text|title|placeholder_text) = "([^"]*)"', path.read_text(), re.M):
            if re.search("[A-Za-z]{2,}", text) and not KEY.match(text):
                found.append(f'{name}: "{text}"')
    return found


def in_data(root: Path = ROOT) -> list[str]:
    found = []

    def walk(value: object, field: str, name: str) -> None:
        if isinstance(value, dict):
            for key, inner in value.items():
                if key not in SKIPPED_FIELDS:
                    walk(inner, key, name)
        elif isinstance(value, list):
            for inner in value:
                walk(inner, field, name)
        elif isinstance(value, str) and WORDS.search(value):
            found.append(f'{name}: {field} is "{value}"')

    for path in sorted((root / "content").rglob("*.json")):
        parts = path.relative_to(root / "content").parts
        name = "/" + path.relative_to(root).as_posix()
        if parts[0] in SKIPPED_DATA or "_schema" in parts or SKIPPED_FILES.search(name):
            continue
        walk(json.loads(path.read_text(encoding="utf-8")), "", path.relative_to(root).as_posix())
    return found


def all_found(root: Path = ROOT) -> list[str]:
    return in_scripts(root) + in_data(root)
