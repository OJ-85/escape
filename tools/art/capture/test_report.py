"""Run with python3 -m unittest discover tools/art/capture."""

import json
import tempfile
import unittest
from pathlib import Path

from capture import report, take


class TestReport(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.page = self.root / "pages" / "compare.html"

    def photos(self, folder, **pictures):
        path = self.root / folder
        path.mkdir()
        data = {}
        for name, content in pictures.items():
            (path / f"{name}.png").write_bytes(content)
            data[name] = {"brightness": 20.25, "black": 0.125}
        (path / "photos.json").write_text(json.dumps(data))
        return path

    def test_pictures_are_paired_by_id_even_if_the_order_or_membership_changes(self):
        left = self.photos("first set", street=b"a", hall=b"b", night=b"c")
        right = self.photos("second", hall=b"d", street=b"a", torch=b"e")
        self.assertEqual(report([left, right], self.page), 3)
        html = self.page.read_text()
        for name, status in [
            ("street", "Identical"), ("hall", "Changed"), ("night", "Removed"), ("torch", "Added")
        ]:
            self.assertIn(f'id="{name}" class="{status}"', html)
        self.assertIn('src="../first%20set/street.png"', html)
        self.assertIn("Near black 12.50%", html)
        self.assertIn("Brightness 20.25", html)

    def test_incomplete_sets_fail_and_a_baseline_cannot_be_overwritten(self):
        path = self.photos("first", street=b"a")
        with self.assertRaises(ValueError):
            take(path)
        (path / "street.png").unlink()
        with self.assertRaises(ValueError):
            report([path], self.page)
