"""Tells a translator where a text is shown and who says it, from the data that uses its key."""

import json
import re
from pathlib import Path

from loc_texts import ROOT, english

FIELDS = {
    "topic_key": "answer that the player picks",
    "choices": "answer that the player picks",
    "name_key": "name",
    "title_key": "title",
    "desc_key": "description",
    "summary_key": "summary",
    "hint_key": "hint",
}
KINDS = {
    "caption": "caption of a sound, for deaf players",
    "web": "page of the browser version",
    "photo": "interface: photo mode",
}
ROW = re.compile(r"^\| ([^|]+) \| ([^|]+) \| ([^|]+) \|$", re.M)


def people(root: Path = ROOT) -> dict[str, str]:
    """Names of the story, who they are and how they talk, from the story bible."""
    bible = (root / "docs/features/story_bible.md").read_text(encoding="utf-8")
    names = bible.split("## Names", 1)[1].split("\n## ", 1)[0]
    voices = {who: how for who, how, _ in ROW.findall(bible.split("## Voice sheets", 1)[1])}
    result = {}
    for name, who, where in ROW.findall(names):
        if name in ("Name", "---"):
            continue
        who = re.sub(r" \(`.*?`\)", "", who)
        # The sheets call people by one of their names.
        talks = [voices[word] for word in name.split() if word in voices]
        result[name] = " ".join([f"{who.rstrip('.')} ({where}).", *talks[:1]])
    return result


def _speakers(root: Path) -> dict[str, str]:
    texts = {key: text for file in english().values() for key, text in file.items()}
    result = {}
    for path in (root / "content/npcs").rglob("*.json"):
        if "_schema" in path.parts:
            continue
        data = json.loads(path.read_text(encoding="utf-8"))
        for person in data if isinstance(data, list) else [data]:
            result[person["id"]] = texts.get(person.get("name_key", ""), person["id"])
    return result


def contexts(root: Path = ROOT) -> dict[str, tuple[str, str]]:
    """For each key that data uses: what it is, and who says it."""
    speakers = _speakers(root)
    found: dict[str, tuple[str, str]] = {}

    def walk(value: object, field: str, kind: str, speaker: str) -> None:
        if isinstance(value, dict):
            speaker = value.get("speaker") or value.get("npc") or speaker
            if value.get("narration"):
                field = "narration"
            for key, inner in value.items():
                inside = key if key not in ("text_key", "lines", "nodes") else field
                walk(inner, inside, kind, speaker if isinstance(speaker, str) else "")
        elif isinstance(value, list):
            for inner in value:
                walk(inner, field, kind, speaker)
        elif isinstance(value, str) and "." in value and value not in found:
            what = FIELDS.get(field, field.removesuffix("_key").replace("_", " "))
            says = ""
            if kind == "dialogue" or speaker:
                says = speakers.get(speaker, "")
                if what == "narration":
                    says = ""
                elif what == FIELDS["choices"]:
                    says = "the player"
                elif kind == "dialogue":
                    what = "line"
            found[value] = (f"{kind}: {what}".strip(": "), says)

    for path in sorted((root / "content").rglob("*.json")):
        parts = path.relative_to(root / "content").parts
        if "_schema" not in parts and parts[0] not in ("text", "locations", "extensions"):
            walk(json.loads(path.read_text(encoding="utf-8")), "", parts[0], "")
    return found


def of_key(key: str) -> tuple[str, str]:
    """What a text is that only a script uses."""
    prefix = key.split(".", 1)[0]
    return KINDS.get(prefix, "interface"), ""
