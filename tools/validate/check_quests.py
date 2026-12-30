"""Checks quest files: rules, stages that cannot be reached, unknown IDs and unused flags.

The words that conditions, effects and objectives may use come from content/extensions, where
each entry lists its `fields`. The class Story is shared with check_dialogue.py.
"""

import csv
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
COMMON = {
    "condition": {"if", "not"},
    "effect": {"do"},
    "objective": {"id", "type", "text_key", "count", "optional", "on_done", "at"},
}


def read(path: Path) -> object:
    return json.loads(path.read_text(encoding="utf-8"))


class Story:
    """Everything that quests, conversations and schedules may refer to."""

    def __init__(self, root: Path) -> None:
        self.root = root
        self.problems: list[str] = []
        self._defs: dict[str, dict[str, dict]] = {}
        self.rules = {
            "condition": self._slot("story_conditions"),
            "effect": self._slot("story_effects"),
            "objective": self._slot("quest_objectives"),
        }
        self.texts: set[str] = set()
        for path in sorted((root / "content/text").glob("*.csv")):
            with path.open(encoding="utf-8", newline="") as file:
                self.texts |= {row[0] for row in csv.reader(file) if row}
        scenes = [path.read_text(encoding="utf-8") for path in (root / "game").rglob("*.tscn")]
        maps = [path.read_text(encoding="utf-8") for path in (root / "content").rglob("*.map")]
        self.places = set(re.findall(r'^place_id = &"([^"]+)"', "\n".join(scenes), re.M))
        self.places |= set(re.findall(r"^\S marker\b.*?\bid=(\S+)", "\n".join(maps), re.M))
        self.locations = set(re.findall(r"^@location (\S+)", "\n".join(maps), re.M))
        self.code = "\n".join(
            path.read_text(encoding="utf-8") for path in (root / "game").rglob("*.gd")
        )
        self.flags_read: dict[str, str] = {}
        self.flags_set: set[str] = set()
        self.quests_started: set[str] = set()

    def _slot(self, name: str) -> dict[str, dict[str, str]]:
        entries: dict[str, dict[str, str]] = {}
        for path in sorted((self.root / "content/extensions" / name).glob("*.json")):
            for entry in read(path)["entries"]:
                entries[entry["id"]] = entry.get("params", {}).get("fields", {})
        return entries

    def defs(self, kind: str) -> dict[str, dict]:
        if kind not in self._defs:
            folder = self.root / "content" / kind
            self._defs[kind] = {}
            for path in sorted(folder.rglob("*.json")):
                if any(part.startswith("_") for part in path.relative_to(folder).parts):
                    continue
                data = read(path)
                for item in data if isinstance(data, list) else [data]:
                    self._defs[kind][item.get("id", "")] = item
        return self._defs[kind]

    def error(self, where: str, text: str) -> None:
        self.problems.append(f"{where}: {text}")

    def check_rules(self, where: str, group: str, rules: list[dict]) -> None:
        for rule in rules:
            self.check_rule(where, group, rule)

    def check_rule(self, where: str, group: str, rule: dict) -> None:
        word = rule.get({"condition": "if", "effect": "do", "objective": "type"}[group], "")
        fields = self.rules[group].get(word)
        if fields is None:
            self.error(where, f"unknown {group} '{word}'")
            return
        where = f"{where}, {word}"
        for name in rule.keys() - fields.keys() - COMMON[group]:
            self.error(where, f"unknown field '{name}'")
        for name, kind in fields.items():
            if name in rule:
                self._check_value(where, name, kind.removesuffix("?"), rule[name], rule, group)
            elif not kind.endswith("?"):
                self.error(where, f"'{name}' is missing")
        if group == "effect" and word == "start_quest":
            self.quests_started.add(rule.get("quest", ""))

    def _check_value(
        self, where: str, name: str, kind: str, value: object, rule: dict, group: str
    ) -> None:
        kind, _, detail = kind.partition(":")
        if kind == "conditions":
            if isinstance(value, list):
                self.check_rules(where, "condition", value)
            else:
                self.error(where, f"'{name}' must be a list of conditions")
            return
        if kind == "number":
            if isinstance(value, bool) or not isinstance(value, (int, float)):
                self.error(where, f"'{name}' must be a number")
            return
        if kind == "boolean":
            if not isinstance(value, bool):
                self.error(where, f"'{name}' must be true or false")
            return
        if not isinstance(value, str):
            self.error(where, f"'{name}' must be text")
            return
        quest = self.defs("quests").get(rule.get("quest", ""), {})
        stages = quest.get("stages", [])
        known: object = None
        match kind:
            case "ref":
                known = self.defs(detail)
            case "text":
                known = self.texts
            case "place":
                known = self.places
            case "location":
                known = self.locations
            case "one_of":
                known = detail.split("|")
            case "stage":
                known = [stage["id"] for stage in stages]
            case "objective":
                known = [each["id"] for stage in stages for each in stage["objectives"]]
            case "sets_flag":
                self.flags_set.add(value)
            case "flag" if group == "effect":
                self.flags_set.add(value)
            case "flag":
                self.flags_read.setdefault(value, where)
            case "string" | "flag":
                pass
            case _:
                self.error(where, f"the field '{name}' has the unknown kind '{kind}'")
        if known is not None and value not in known:
            self.error(where, f"unknown {detail or kind} '{value}'" if kind == "ref" else
                       f"unknown {kind.replace('_', ' ')} '{value}' in '{name}'")

    def check_quest(self, quest: dict) -> None:
        where = quest["id"]
        for field in ("requires", "fail_when"):
            self.check_rules(f"{where} {field}", "condition", quest.get(field, []))
        for field in ("on_start", "on_complete", "on_fail"):
            self.check_rules(f"{where} {field}", "effect", quest.get(field, []))
        seen: set[str] = set()
        for stage in quest["stages"]:
            at = f"{where} stage {stage['id']}"
            self.check_rules(at, "effect", stage.get("on_done", []))
            for way in stage.get("next", []):
                self.check_rules(f"{at} next", "condition", way.get("when", []))
            for objective in stage["objectives"]:
                if objective["id"] in seen:
                    self.error(at, f"the objective '{objective['id']}' is used twice")
                seen.add(objective["id"])
                for place in placed(objective):
                    self.check_rule(f"{at} objective {objective['id']}", "objective", place)
                    if "text_key" not in place:
                        self.error(at, f"the objective '{objective['id']}' has no text")
                self.check_rules(at, "effect", objective.get("on_done", []))
            if all(objective.get("optional") for objective in stage["objectives"]):
                self.error(at, "every objective is optional, so it would end at once")
        self._check_stages(quest)

    def _check_stages(self, quest: dict) -> None:
        ids = [stage["id"] for stage in quest["stages"]]
        if len(set(ids)) < len(ids) or "end" in ids:
            self.error(quest["id"], "stage IDs must differ, and none may be 'end'")
            return
        ways: dict[str, set[str]] = {}
        for index, stage in enumerate(quest["stages"]):
            following = ids[index + 1] if index + 1 < len(ids) else "end"
            ways[stage["id"]] = {way["to"] for way in stage.get("next", [])}
            if all(way.get("when") for way in stage.get("next", [])):
                ways[stage["id"]].add(following)
        for problem in graph_problems(ways, {ids[0]}, "stage"):
            self.error(quest["id"], problem)

    def check_starts(self) -> None:
        """Call last, when every file has been read."""
        for quest in self.defs("quests").values():
            if quest.get("auto_start") or quest["id"] in self.quests_started:
                continue
            if quest["id"] not in self.code:
                self.error(quest["id"], "nothing starts it")
        for flag, where in self.flags_read.items():
            if flag not in self.flags_set and flag not in self.code:
                self.error(where, f"nothing ever sets the flag '{flag}'")


def placed(objective: dict) -> list[dict]:
    """The objective as it is at each of its places."""
    common = {name: value for name, value in objective.items() if name != "places"}
    return [common | place for place in objective.get("places", [{}])]


def graph_problems(ways: dict[str, set[str]], starts: set[str], noun: str) -> list[str]:
    """Unknown targets, parts that are never reached, and parts that never reach the end."""
    problems = [
        f"the {noun} '{name}' leads to the unknown '{target}'"
        for name, targets in ways.items()
        for target in sorted(targets - ways.keys() - {"end"})
    ]
    reached, waiting = set(starts), list(starts)
    while waiting:
        for target in ways.get(waiting.pop(), set()) - reached:
            reached.add(target)
            waiting.append(target)
    problems += [f"the {noun} '{name}' is never reached" for name in ways if name not in reached]
    ending = {"end"}
    while grown := {name for name in ways if name not in ending and ways[name] & ending}:
        ending |= grown
    problems += [
        f"the {noun} '{name}' is a dead end: nothing leads from it to the end"
        for name in ways
        if name not in ending
    ]
    return problems


def read_story(root: Path) -> Story:
    """Reads every file with rules in it, so flags and starts are known across all of them."""
    story = Story(root)
    for quest in story.defs("quests").values():
        story.check_quest(quest)
    return story


def run_tests(feature: str) -> int:
    """The checks have tests of their own, which no other stage runs."""
    folder = ROOT / "tests/unit" / feature
    command = [sys.executable, "-B", "-m", "unittest", "discover", "-q", "-s", str(folder)]
    return subprocess.run(command, check=False).returncode


def main() -> int:
    story = read_story(ROOT)
    # Conversations also start quests and set flags. Their own mistakes are check_dialogue's.
    before = len(story.problems)
    for conversation in story.defs("dialogue").values():
        for node in conversation.get("nodes", []):
            for part in [node, *node.get("choices", [])]:
                story.check_rules(conversation["id"], "effect", part.get("effects", []))
    del story.problems[before:]
    story.check_starts()
    for problem in story.problems:
        print(f"ERROR: {problem}")
    print(f"Quests: {len(story.defs('quests'))} quests, {len(story.problems)} problems")
    return 1 if run_tests("quests") or story.problems else 0


if __name__ == "__main__":
    sys.exit(main())
