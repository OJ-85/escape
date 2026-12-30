"""What the localisation tools share: reading texts, comparing a translation with its source."""

import csv
import hashlib
import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TEXT = ROOT / "content/text"
FROZEN = ROOT / "tools/loc/frozen"
SOURCE = "_source"
PLACEHOLDER = re.compile(r"\{(\w+)\}")
# {days|day|days}: the word that fits the number `days`.
WORD_FORMS = re.compile(r"\{(\w+)\|([^{}]*)\}")
TAG = re.compile(r"\[/?\w+[^\[\]]*\]")
# A translation may give a length in metres. The game passes both.
METRIC = {"feet": "metres", "yards": "metres", "miles": "km"}


def rows_of(path: Path) -> list[dict[str, str]]:
    with path.open(newline="", encoding="utf-8") as handle:
        return [row for row in csv.DictReader(handle) if row.get("keys")]


def write_rows(path: Path, header: list[str], rows: list[dict[str, str]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, header, lineterminator="\n", extrasaction="ignore")
        writer.writeheader()
        writer.writerows(rows)


def english() -> dict[str, dict[str, str]]:
    """For each file of content/text the texts by key, in their order."""
    return {
        path.stem: {row["keys"]: row["en"] for row in rows_of(path)}
        for path in sorted(TEXT.glob("*.csv"))
    }


def languages() -> list[str]:
    return sorted(file.parent.name for file in TEXT.glob("*/language.json"))


def translation(locale: str) -> dict[str, dict[str, dict[str, str]]]:
    """For each file the rows by key."""
    return {
        path.stem: {row["keys"]: row for row in rows_of(path)}
        for path in sorted((TEXT / locale).glob("*.csv"))
    }


def mark(text: str) -> str:
    """Changes when the text does."""
    return hashlib.sha256(text.encode()).hexdigest()[:8]


def faults(source: str, text: str) -> list[str]:
    """What would show wrongly in the game, whatever the words mean."""
    found = []
    values = set(PLACEHOLDER.findall(source))
    allowed = values | {METRIC[name] for name in values if name in METRIC}
    used = set(PLACEHOLDER.findall(text))
    forms = WORD_FORMS.findall(text)
    for name in sorted((used | {name for name, _ in forms}) - allowed):
        found.append(f"has {{{name}}}, which the game does not fill in")
    for name in sorted(values - used - {name for name, _ in forms}):
        if METRIC.get(name) not in used:
            found.append(f"lacks {{{name}}}")
    if any("|" not in words for _, words in forms):
        found.append("has a word for a number with one form only")
    rest = WORD_FORMS.sub("", PLACEHOLDER.sub("", text))
    if "{" in rest or "}" in rest:
        found.append("has a brace that is not closed or not one of the values")
    if Counter(TAG.findall(source)) != Counter(TAG.findall(text)):
        found.append("has other [tags] than the English text")
    if text != text.strip() and source == source.strip():
        found.append("has a space at its start or end")
    return found
