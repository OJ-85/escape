"""The conversation checks catch what they promise. Run by tools/validate/check_dialogue.py."""

import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools/validate"))

import check_dialogue  # noqa: E402

BYE = {"text_key": "t", "to": "end"}


class ConversationChecks(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.folder)
        shutil.copytree(ROOT / "content/extensions", self.folder / "content/extensions")
        (self.folder / "content/dialogue").mkdir()

    def problems(self, *nodes: dict, **more: object) -> str:
        talk = {"id": "dialogue.t", "npc": "npc.t", "start": [{"to": "a"}], "nodes": nodes}
        path = self.folder / "content/dialogue/t.json"
        path.write_text(json.dumps(talk | more), encoding="utf-8")
        return "\n".join(check_dialogue.problems_in(self.folder))

    def test_a_good_conversation_passes(self) -> None:
        nodes = [{"id": "a", "choices": [BYE, {"text_key": "t", "to": "b"}]}, {"id": "b", "next": [{"to": "a"}]}]
        self.assertEqual(self.problems(*nodes), "")

    def test_dead_ends(self) -> None:
        self.assertIn("is a dead end", self.problems({"id": "a"}))
        self.assertIn("is a dead end", self.problems({"id": "a", "choices": [BYE | {"once": True}]}))
        circle = [{"id": "a", "next": [{"to": "b"}]}, {"id": "b", "next": [{"to": "a"}]}]
        self.assertIn("'a' is a dead end", self.problems(*circle))
        maybe = [{"to": "end", "when": [{"if": "day", "min": 2}]}]
        self.assertIn("last way must have no conditions", self.problems({"id": "a", "next": maybe}))

    def test_unknown_and_unreached_nodes(self) -> None:
        found = self.problems({"id": "a", "next": [{"to": "x"}]}, {"id": "b", "choices": [BYE]})
        self.assertIn("unknown 'x'", found)
        self.assertIn("'b' is never reached", found)
        self.assertIn("starts at the unknown", self.problems({"id": "b", "choices": [BYE]}))

    def test_unknown_ids(self) -> None:
        rule = {"if": "quest", "quest": "quest.nope", "state": "active"}
        found = self.problems({"id": "a", "choices": [BYE]}, when=[rule])
        self.assertIn("unknown quests 'quest.nope'", found)

    def test_modes(self) -> None:
        answer = {"id": "a", "choices": [BYE]}
        self.assertIn("nobody can answer", self.problems(answer, mode="radio"))
        self.assertIn("needs a topic_key", self.problems(answer, mode="topic"))
        self.assertIn("has topics", self.problems(answer, mode="topic", topic_key="t"))


if __name__ == "__main__":
    unittest.main()
