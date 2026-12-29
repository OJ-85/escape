"""The file checks catch what they promise. Run by tools/validate/check_escape.py."""

import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools/validate"))

import check_escape  # noqa: E402


class EscapeChecks(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.folder)
        shutil.copytree(ROOT / "content", self.folder / "content")
        (self.folder / "game").mkdir()
        (self.folder / "game/s.gd").write_text('"samples.escape.known"', encoding="utf-8")

    def problems_with(self, name: str, **changes: object) -> str:
        path = self.folder / "content" / name
        data = json.loads(path.read_text(encoding="utf-8"))
        (data[-1] if isinstance(data, list) else data).update(changes)
        path.write_text(json.dumps(data), encoding="utf-8")
        return "\n".join(check_escape.read_escape(self.folder).problems)

    def test_the_samples_are_fine(self) -> None:
        self.assertEqual(self.problems_with("endings/ash.json"), "")

    def test_a_requirement_is_an_item_or_conditions(self) -> None:
        need = {"id": "a", "kind": "gear", "text_key": "t"}
        text = self.problems_with("routes/samples/culvert.json", requirements=[need, need])
        self.assertIn("either 'item' or 'when'", text)
        self.assertIn("used twice", text)

    def test_unknown_rules_and_flags(self) -> None:
        rules = [{"if": "flag", "flag": "never.set"}, {"if": "nonsense"}]
        text = self.problems_with("routes/samples/culvert.json", known_when=rules)
        self.assertIn("ever sets the flag 'never.set'", text)
        self.assertIn("unknown condition 'nonsense'", text)

    def test_a_finale_starts_itself_and_can_be_repeated(self) -> None:
        text = self.problems_with("quests/samples/escape.json", requires=[], repeat_after_hours=-1)
        self.assertIn("needs auto_start", text)
        self.assertIn("cannot be tried again", text)

    def test_a_route_leads_to_an_ending(self) -> None:
        text = self.problems_with("routes/samples/culvert.json", ending="ending.epilogue")
        self.assertIn("epilogue instead", text)


if __name__ == "__main__":
    unittest.main()
