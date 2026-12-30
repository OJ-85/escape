"""What the Steam scripts share: steam.json, the texts and the achievements."""

import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
CONFIG = Path(__file__).resolve().parent / "steam.json"
PREFIX = "achievement."


def read() -> dict:
    return json.loads(CONFIG.read_text())


def missing_numbers(config: dict) -> list[str]:
    """The numbers that only a Steamworks account can give, as far as they are not filled in."""
    names = [] if config["app_id"] else ["app_id"]
    return names + [f"depots.{name}" for name, number in config["depots"].items() if not number]


def texts() -> dict[str, str]:
    found = {}
    for path in sorted((ROOT / "content/text").glob("*.csv")):
        with path.open(newline="", encoding="utf-8") as file:
            found.update({row[0]: row[1] for row in csv.reader(file) if len(row) > 1})
    return found


def definitions(kind: str) -> list[dict]:
    found = []
    for path in sorted((ROOT / "content" / kind).rglob("*.json")):
        if any(part.startswith("_") for part in path.relative_to(ROOT).parts):
            continue
        data = json.loads(path.read_text())
        found += data if isinstance(data, list) else [data]
    return found


def achievements() -> list[dict]:
    return sorted(definitions("achievements"), key=lambda item: item["order"])


def api_name(id: str) -> str:
    """The same as AchievementDef.api_name in the game."""
    return id.removeprefix(PREFIX).upper()


def token(key: str) -> str:
    """The same as SteamPlatform.token in the game."""
    return key.replace(".", "_")


def quoted(text: str) -> str:
    return '"%s"' % text.replace("\\", "\\\\").replace('"', '\\"')


def vdf(name: str, value, depth: int = 0) -> str:
    """Valve's text format: every name and value in quotes, tables in braces."""
    tab = "\t" * depth
    if isinstance(value, dict):
        inside = "".join(vdf(key, item, depth + 1) for key, item in value.items())
        return f"{tab}{quoted(name)}\n{tab}{{\n{inside}{tab}}}\n"
    return f"{tab}{quoted(name)}\t{quoted(str(value))}\n"
