"""Compares the game with the tables in docs/features/story_bible.md.

Two people with one name, or a date that moved in one place only, are mistakes that no test of
a single feature can see.
"""

import csv
import json
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BIBLE = ROOT / "docs/features/story_bible.md"
TITLES = {
    "Brother", "Captain", "Corporal", "Dr.", "Lieutenant", "Mother", "Mr.", "Mrs.", "Ms.",
    "Old", "Private", "Sergeant", "Sister", "Deputy", "Director",
}
# People without a name are called by what they are.
NAMELESS = {
    "Ambulance", "Authority", "Boy's", "Choir", "Concierge", "Contractor", "Ferryman", "Flight",
    "Hunter", "Lookout,", "Man", "Neighbour", "Neighbor", "Pedlar", "Peddler", "Pilgrim", "Quiet",
    "Radio", "Second", "Short", "Stowaway", "Tall", "The", "Traveller", "Traveler", "Voice",
    "Woman", "You", "Trader",
}


def table(text: str, heading: str) -> list[list[str]]:
    """The rows of the first table below a heading, without its head."""
    part = text.split(f"\n{heading}\n", 1)[1]
    rows = []
    for line in part.splitlines():
        if line.startswith("|"):
            rows.append([cell.strip() for cell in line.strip("|").split("|")])
        elif rows:
            break
    return rows[2:]


def words(name: str) -> list[str]:
    return [word for word in name.split() if word not in TITLES]


def repeated(names: list[str], families: set[str]) -> list[str]:
    owners = defaultdict(list)
    for name in names:
        for word in words(name):
            owners[word].append(name)
    return [
        f"the name {word} belongs to {' and '.join(owner)}"
        for word, owner in owners.items()
        if len(owner) > 1 and word not in families
    ]


def people(root: Path) -> dict[str, str]:
    """The names of everybody who can speak, by ID, without those who have none."""
    texts = {}
    for path in (root / "content/text").glob("*.csv"):
        with path.open(newline="", encoding="utf-8") as handle:
            texts.update({row[0]: row[1] for row in csv.reader(handle) if len(row) > 1})
    found = {}
    for path in (root / "content/npcs").glob("*.json"):
        for npc in json.loads(path.read_text(encoding="utf-8")):
            name = texts.get(npc["name_key"], "").split(" from ")[0]
            if words(name) and words(name)[0] not in NAMELESS and "samples" not in npc["id"]:
                found[npc["id"]] = name
    return found


def delays(root: Path) -> Counter:
    found = Counter()

    def walk(value: object) -> None:
        if isinstance(value, dict):
            if value.get("do") == "delay_cauterize":
                found[value["action"]] = max(found[value["action"]], int(value["days"]))
            value = list(value.values())
        if isinstance(value, list):
            for each in value:
                walk(each)

    for folder in ("quests", "dialogue"):
        for path in (root / "content" / folder).rglob("*.json"):
            if "samples" not in path.parts and "_schema" not in path.parts:
                walk(json.loads(path.read_text(encoding="utf-8")))
    return found


def main() -> int:
    bible = BIBLE.read_text(encoding="utf-8")
    listed = [row[0] for row in table(bible, "## Names")]
    families = set(re.search(r"\nFamilies: (.+)\.\n", bible).group(1).split(", "))
    problems = repeated(listed, families)
    known = {frozenset(words(name)) for name in listed}
    for npc, name in sorted(people(ROOT).items()):
        if not any(set(words(name)) <= entry for entry in known):
            problems.append(f"{npc} is called {name}, who is not in the story bible")
    promised = {row[0].strip("`"): int(row[2]) for row in table(bible, "### Delays")}
    if dict(delays(ROOT)) != promised:
        problems.append(f"the delays are {dict(delays(ROOT))}, the story bible says {promised}")
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Story: {len(listed)} names, {len(promised)} delays, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
