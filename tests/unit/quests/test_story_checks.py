"""The file checks catch what they promise. Run by tools/validate/check_quests.py."""

import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools/validate"))

import check_quests  # noqa: E402


def stage(name: str, **more: object) -> dict:
    when = [{"if": "flag", "flag": "f"}]
    objective = {"id": f"{name}_goal", "type": "meet", "text_key": "t", "when": when}
    return {"id": name, "objectives": [objective], **more}


class QuestChecks(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.folder)
        for part in ("quests", "extensions", "items", "factions"):
            shutil.copytree(ROOT / "content" / part, self.folder / "content" / part)
        for path in (self.folder / "content/quests").rglob("*.json"):
            if "_schema" not in path.parts:
                path.unlink()

    def problems(self, *stages: dict, **more: object) -> str:
        on_start = [{"do": "set_flag", "flag": "f"}]
        quest = {"id": "quest.t", "auto_start": True, "on_start": on_start, "stages": stages}
        path = self.folder / "content/quests/t.json"
        path.write_text(json.dumps(quest | more), encoding="utf-8")
        story = check_quests.read_story(self.folder)
        story.check_starts()
        return "\n".join(story.problems)

    def test_a_good_quest_passes(self) -> None:
        self.assertEqual(self.problems(stage("a"), stage("b")), "")

    def test_dead_end(self) -> None:
        found = self.problems(stage("a"), stage("b", next=[{"to": "a"}]))
        self.assertIn("'b' is a dead end", found)

    def test_unreached_stage_and_unknown_target(self) -> None:
        self.assertIn("'b' is never reached", self.problems(stage("a", next=[{"to": "end"}]), stage("b")))
        self.assertIn("unknown 'x'", self.problems(stage("a", next=[{"to": "x"}])))

    def test_unknown_ids_and_fields(self) -> None:
        effect = {"do": "give_item", "item": "item.unicorn"}
        self.assertIn("unknown items 'item.unicorn'", self.problems(stage("a", on_done=[effect])))
        self.assertIn("unknown effect 'dance'", self.problems(stage("a"), on_fail=[{"do": "dance"}]))
        typo = {"do": "reputation", "faction": "faction.fca", "ammount": 3}
        found = self.problems(stage("a", on_done=[typo]))
        self.assertIn("unknown field 'ammount'", found)
        self.assertIn("'amount' is missing", found)

    def test_flags_and_starts(self) -> None:
        self.assertIn("nothing ever sets the flag 'f'", self.problems(stage("a"), on_start=[]))
        self.assertIn("nothing starts it", self.problems(stage("a"), auto_start=False))


if __name__ == "__main__":
    unittest.main()
