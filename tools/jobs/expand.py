"""Turns the job templates in content/jobs into quests, conversations and texts.

A template and one of its targets make one quest. The results are checked in, so the game and
every other check see ordinary content. `check_jobs.py` fails when they are out of date.

Run it after every change to a template: python3 tools/jobs/expand.py
"""

import csv
import io
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WIDTH = 110


def layout(value: object, indent: int = 0) -> str:
    """JSON that keeps short things on one line."""
    line = json.dumps(value, ensure_ascii=False)
    if len(line) + indent <= WIDTH or not isinstance(value, (dict, list)) or not value:
        return line
    pad = " " * (indent + 2)
    if isinstance(value, dict):
        rows = [f"{pad}{json.dumps(k)}: {layout(v, indent + 2)}" for k, v in value.items()]
        opening, closing = "{}"
    else:
        rows = [pad + layout(v, indent + 2) for v in value]
        opening, closing = "[]"
    return f"{opening}\n" + ",\n".join(rows) + "\n" + " " * indent + closing


def home_of(npc: str, root: Path = ROOT) -> str:
    """The location where somebody stands, for the map."""
    for path in sorted((root / "content/locations").glob("[!_]*/*.map")):
        text = path.read_text(encoding="utf-8")
        if re.search(rf"^\S spawn\b.*\bnpc={re.escape(npc)}(\s|$)", text, re.M):
            return re.search(r"^@location (\S+)", text, re.M).group(1)
    raise ValueError(f"{npc} stands on no map")


def objective(template: dict, target: dict, text_key: str) -> dict:
    """What has to be done, by the kind of job."""
    kind = template["kind"]
    done = {"id": "work", "text_key": text_key}
    if kind == "bring":
        return done | {
            "type": "deliver",
            "item": target["item"],
            "count": target["count"],
            "npc": template["giver"],
            "at": home_of(template["giver"]),
        }
    if kind == "hunt":
        return done | {
            "type": "kill",
            "enemy": target["enemy"],
            "count": target["count"],
            "at": "anywhere",
        }
    if kind == "scout":
        return done | {"type": "reach", "location": target["location"]}
    if kind == "clear":
        return done | {
            "type": "clear_out",
            "location": target["location"],
            "enemy": target["enemy"],
            "count": target["count"],
        }
    if kind == "handle":
        return done | {
            "type": "handle",
            "location": target["location"],
            "column": target["cell"][0],
            "row": target["cell"][1],
            "use_key": f"jobs.{short(template)}.use",
            "prop": template["prop"],
        }
    raise ValueError(f"{template['id']}: unknown kind {kind}")


def short(template: dict) -> str:
    return template["id"].removeprefix("job.").replace(".", "_")


def first_reward(template: dict) -> list[dict]:
    """What the player gets once in a run, whichever target comes first."""
    if "first_reward" not in template:
        return []
    return [{
        "do": "job_first_reward",
        "flag": f"jobs.{short(template)}.first_reward",
        "item": template["first_reward"],
    }]


def expand(faction: str, templates: list[dict]) -> tuple[list, list, list]:
    """The quests, conversations and texts of the one who gives the jobs of a faction."""
    board = next(each for each in templates if each["kind"] == "board")
    giver = board["giver"]
    quests: list[dict] = []
    texts = [(f"jobs.{faction}.{key}", words) for key, words in board["words"].items()]
    choices: list[dict] = []
    nodes: list[dict] = []
    finished: list[dict] = []
    for template in templates:
        if template["kind"] == "board":
            continue
        if template["kind"] == "handle":
            texts.append((f"jobs.{short(template)}.use", template["words"]["use"]))
        for target in template["targets"]:
            name = f"{short(template)}_{target['key']}"
            quest = f"quest.jobs.{name}"
            for part in ("title", "summary", "offer", "work"):
                words = target["offer"] if part == "offer" else template["words"][part]
                words = words.replace("{name}", target["name"])
                texts.append((f"jobs.{name}.{part}", capitalized(words)))
            stages = [{"id": "work", "objectives": [
                objective(template | {"giver": giver}, target, f"jobs.{name}.work")
            ]}]
            if template["kind"] == "bring":
                finished.append({"quest": quest, "stage": "work", "target": target})
            else:
                finished.append({"quest": quest, "stage": "report"})
                stages.append({"id": "report", "objectives": [{
                    "id": "report", "type": "talk", "npc": giver,
                    "text_key": f"jobs.{faction}.report", "at": home_of(giver),
                }]})
            quests.append({
                "id": quest,
                "title_key": f"jobs.{name}.title",
                "summary_key": f"jobs.{name}.summary",
                "faction": board["faction"],
                "repeat_after_hours": template["rest_hours"],
                "on_complete": [
                    {
                        "do": "reputation",
                        "faction": board["faction"],
                        "amount": template["reputation"],
                    },
                    *target.get("rewards", template["rewards"]),
                    *first_reward(template),
                ],
                "stages": stages,
            })
            choices.append({
                "text_key": f"jobs.{name}.title",
                "when": [{"if": "job_offered", "quest": quest}],
                "to": target_node(name),
            })
            nodes.append({
                "id": target_node(name),
                "lines": [{"text_key": f"jobs.{name}.offer"}],
                "choices": [
                    {
                        "text_key": f"jobs.{faction}.accept",
                        "to": "end",
                        "effects": [{"do": "start_quest", "quest": quest}],
                    },
                    {"text_key": f"jobs.{faction}.other", "to": "list"},
                ],
            })
    choices.append({"text_key": f"jobs.{faction}.leave", "to": "end"})
    talks = [{
        "id": f"dialogue.jobs.{faction}_offer", "npc": giver, "mode": "topic",
        "topic_key": f"jobs.{faction}.topic", "start": [{"to": "list"}],
        "nodes": [
            {"id": "list", "lines": [{"text_key": f"jobs.{faction}.hello"}], "choices": choices},
            *nodes,
        ],
    }]
    for each in finished:
        when = [{"if": "stage", "quest": each["quest"], "stage": each["stage"]}]
        if "target" in each:
            target = each["target"]
            when.append({"if": "item", "item": target["item"], "count": target["count"]})
        talks.append({
            "id": "dialogue.jobs." + each["quest"].split(".")[-1] + "_done",
            "npc": giver, "when": when, "priority": 12, "start": [{"to": "a"}],
            "nodes": [{
                "id": "a",
                "lines": [{"text_key": f"jobs.{faction}.thanks"}],
                "next": [{"to": "end"}],
            }],
        })
    return quests, talks, texts


def capitalized(words: str) -> str:
    """The names of targets are in lower case, and some sentences begin with one."""
    return re.sub(r"(^|[.!?] )([a-z])", lambda match: match[1] + match[2].upper(), words)


def target_node(name: str) -> str:
    return "job_" + name


def results(root: Path = ROOT) -> dict[Path, str]:
    """Every file that the templates make, with what belongs into it."""
    files: dict[Path, str] = {}
    texts: list[tuple[str, str]] = []
    for path in sorted((root / "content/jobs").glob("*.json")):
        templates = json.loads(path.read_text(encoding="utf-8"))
        quests, talks, more = expand(path.stem, templates)
        files[root / f"content/quests/jobs/{path.stem}.json"] = layout(quests) + "\n"
        files[root / f"content/dialogue/jobs/{path.stem}.json"] = layout(talks) + "\n"
        texts += more
    table = io.StringIO()
    writer = csv.writer(table, lineterminator="\n")
    writer.writerow(["keys", "en"])
    writer.writerows(texts)
    files[root / "content/text/jobs.csv"] = table.getvalue()
    return files


def main() -> int:
    for path, text in results().items():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
        print(path.relative_to(ROOT))
    return 0


if __name__ == "__main__":
    sys.exit(main())
