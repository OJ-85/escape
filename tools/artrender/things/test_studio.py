"""Opt-in integration tests under the ART-04 Blender interpreter."""
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from PIL import Image
from artgen import palette
from things import studio


class StudioTest(unittest.TestCase):
    def setUp(self) -> None:
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        for folder in ("docs/art", "tools/artrender/hashes", "assets/manifest"):
            (self.root / folder).mkdir(parents=True)
        self.start_patch = patch.object(studio, "ROOT", self.root)
        self.start_patch.start()
        self.addCleanup(self.start_patch.stop)

    def test_keeps_both_ends_of_a_wide_bed(self) -> None:
        (self.root / "docs/art/assets.csv").write_text(
            "sprite.world.bed,ART-37,existing,272,152,136,76,\n"
        )

        def bed(v: studio.Studio, name: str) -> None:
            v(0, 0, 9, 250, 140, palette.WOOD)
            for x in (-129, 129):
                v(x, 0, 18, 8, 24, palette.STEEL, shine=43)

        studio.render(37, "hideout", bed)
        for suffix in ("", "_n", "_s"):
            with Image.open(self.root / f"assets/generated/rendered/hideout/bed{suffix}.png") as image:
                self.assertEqual(image.size, (272, 152))
                if suffix == "":
                    for x in (7, 265):
                        self.assertGreater(image.getpixel((x, 76))[3], 240)

    def test_still_rejects_a_model_outside_its_own_canvas(self) -> None:
        view = studio.Studio(self.root / "bad.exr", 280)
        view(0, 0, 9, 250, 142, palette.WOOD)
        with self.assertRaisesRegex(ValueError, "outside canvas"):
            view.photograph("bad", 192, 152)


if __name__ == "__main__":
    unittest.main()
