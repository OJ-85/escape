"""Small production-format fixtures. Never write into the game's manifest."""

import hashlib
import io
import json
import struct
import tempfile
import unittest
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

from paint import FOLDER, MANIFEST, RECIPES, ROOT, check, inspect_image, install, settings
from surface import crop, maps, panels, repeat
import web_scenery as web


class PaintTest(unittest.TestCase):
    def setUp(self) -> None:
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        (self.root / "docs/art").mkdir(parents=True)
        inventory = "docs/art/assets.csv"
        (self.root / inventory).write_bytes((ROOT / inventory).read_bytes())
        self.base = self.root / FOLDER / "sprite/world/mailbox"
        self.book = self.root / RECIPES / "art_33.json"
        self.manifest = self.root / MANIFEST / "painted_art_33.json"
        self.recipe = dict(id="sprite.world.mailbox", kind="prop", tool="fixture", allow=[],
                           date="2026-12-31", prompt="box", references=["test"])
        self.source = self.root / "source.png"
        im = Image.new("RGBA", (256, 320))
        ImageDraw.Draw(im).rounded_rectangle((20, 20, 235, 299), 28, (88, 85, 79, 255))
        im.save(self.source)
        install(self.root, "art_33", self.source, self.recipe)

    def test_particle_preserves_soft_alpha_without_prop_lighting(self) -> None:
        recipe = dict(self.recipe, id="sprite.fx.particle_soft", kind="particle", margin=1)
        im = Image.new("RGBA", (256, 256))
        paint = ImageDraw.Draw(im)
        paint.ellipse((4, 4, 250, 250), (96, 95, 98, 97))
        paint.ellipse((90, 90, 166, 166), (90, 92, 96, 255))
        im.save(self.source)
        install(self.root, "art_41", self.source, recipe)
        check(self.root)
        base = self.root / FOLDER / "sprite/fx/particle_soft"
        self.assertFalse(base.with_suffix(".tres").exists())
        with Image.open(base.with_suffix(".png")) as out:
            self.assertEqual(out.size, (64, 64))
            self.assertEqual(out.getpixel((32, 12))[3], 97)
            self.assertEqual(out.getpixel((32, 0))[3], 0)

    def test_particle_requires_cutout_and_cannot_replace_a_prop(self) -> None:
        recipe = dict(self.recipe, kind="particle")
        with self.assertRaisesRegex(ValueError, "incompatible kind"):
            install(self.root, "art_33", self.source, recipe)
        opaque = Image.new("RGBA", (256, 256), "white")
        with self.assertRaisesRegex(ValueError, "transparent background"):
            maps(opaque, recipe, (32, 32))

    def test_panel_repeats_between_unchanged_ends(self) -> None:
        source = Image.new("RGBA", (4, 8))
        for x in range(4):
            source.putpixel((x, 5), (x, 40, 60, 255))
        out = panels(source, dict(panel=[1, 3, 3]))
        self.assertEqual(out.size, (8, 8))
        self.assertEqual([out.getpixel((x, 5))[0] for x in range(8)], [0, 1, 2, 1, 2, 1, 2, 3])
        self.assertEqual(out.getbbox(), (0, 5, 8, 6))

    def test_sector_overlaps_at_the_pivot_without_cutting_the_rim(self) -> None:
        im = Image.new("RGBA", (120, 120))
        ImageDraw.Draw(im).ellipse((-110, -110, 110, 110), (64, 86, 97, 255))
        roof = panels(im, dict(sector=[0, 0, 4]))
        roof = roof.crop(roof.getbbox())
        self.assertEqual(roof.size, (222, 222))
        self.assertEqual(roof.getchannel("A").crop((41, 41, 181, 181)).getextrema(), (255, 255))

    def test_assembly_still_requires_two_samples_per_output_pixel(self) -> None:
        with Image.open(self.source) as im:
            recipe = dict(kind="prop", panel=[84, 172, 2])
            self.assertEqual(crop(im, recipe, (160, 160)).size, (160, 160))
            with self.assertRaisesRegex(ValueError, "double resolution"):
                crop(im, recipe, (320, 320))

    def test_reject_invalid_sections(self) -> None:
        for recipe in (dict(panel=[0, 9, 2]), dict(panel=[4, 4, 2]), dict(sector=[0, 8, 2]),
                       dict(sector=[1, 2, 0]), dict(panel=[0, 1, 2], sector=[0, 0, 4])):
            with self.assertRaises(ValueError):
                panels(Image.new("RGBA", (8, 8)), recipe)

    def test_portrait_with_space_for_dialogue_frame(self) -> None:
        with Image.open(self.source) as im:
            portrait = dict(kind="portrait", margin=25)
            result = crop(im, portrait, (152, 180))
            self.assertEqual(result.size, (152, 180))
            self.assertEqual(result.getpixel((20, 90))[3], 0)
            self.assertEqual(result.getpixel((76, 90))[3], 255)
            with self.assertRaisesRegex(ValueError, "double resolution"):
                crop(im, portrait, (190, 210))

    def test_roundtrip_and_slopes(self) -> None:
        check(self.root)
        with Image.open(str(self.base) + "_n.png") as im:
            self.assertEqual(im.size, (32, 40))
            n = np.asarray(im)
        self.assertLess(n[20, :10, 0].min(), 100)
        self.assertGreater(n[20, -10:, 0].max(), 155)
        self.assertGreater(n[:10, 16, 1].max(), 155)
        self.assertLess(n[-10:, 16, 1].min(), 100)
        with Image.open(self.base.with_suffix(".png")) as im:
            self.assertEqual(im.size, (64, 80))
            self.assertEqual(im.getchannel("A").getextrema(), (0, 255))

    def test_missing_book_and_orphan(self) -> None:
        self.book.unlink()
        with self.assertRaisesRegex(ValueError, "missing recipe"):
            check(self.root)
        self.manifest.unlink()
        with self.assertRaisesRegex(ValueError, "missing recipe"):
            check(self.root)

    def test_changed_map(self) -> None:
        Path(str(self.base) + "_s.png").write_bytes(b"changed")
        with self.assertRaisesRegex(ValueError, "SHA-256"):
            check(self.root)

    def test_opaque_even_with_new_hash(self) -> None:
        path = self.base.with_suffix(".png")
        Image.new("RGBA", (64, 80), (82, 82, 82, 255)).save(path)
        key = str(path.relative_to(self.root))
        self.recipe["sha256"][key] = hashlib.sha256(path.read_bytes()).hexdigest()
        self.book.write_text(json.dumps([self.recipe]))
        with self.assertRaisesRegex(ValueError, "true transparency"):
            check(self.root)

    def test_pivot_and_size(self) -> None:
        for key in ("pivot", "size"):
            entries = json.loads(self.manifest.read_text())
            entries[0][key][0] += 1
            self.manifest.write_text(json.dumps(entries))
            with self.assertRaisesRegex(ValueError, "inventory"):
                check(self.root)

    def test_rejects_small_inputs_and_cleans_key(self) -> None:
        with self.assertRaisesRegex(ValueError, "double"):
            crop(Image.new("RGB", (128, 128)), {"kind": "ground"}, (128, 128))
        im = Image.new("RGB", (256, 320), "#00ff00")
        ImageDraw.Draw(im).rectangle((20, 20, 235, 299), fill="#555555")
        out = crop(im, dict(self.recipe, key=[0, 255, 0]), (64, 80))
        self.assertEqual(out.getpixel((0, 0))[3], 0)
        self.assertEqual(out.getpixel((32, 40)), (85, 85, 85, 255))

    def test_reserved_colours(self) -> None:
        for tag, colour in [("uv", "#8d6bff"), ("damage", "#6e1512"), ("bone", "#d6cfba")]:
            Image.new("RGB", (8, 8), colour).save(self.source)
            data = self.source.read_bytes()
            with self.assertRaisesRegex(ValueError, tag):
                inspect_image(dict(self.recipe, kind="picture"), data, [8, 8])
            inspect_image(dict(self.recipe, kind="picture", allow=[tag]), data, [8, 8])

    def test_even_periodic_ground(self) -> None:
        values = np.indices((128, 128)).sum(axis=0).astype(float)
        tile = repeat(np.repeat(values[..., None], 3, axis=2))
        self.assertLess(tile.std(), values.std() / 4)
        for axis in (0, 1):
            self.assertLess(np.abs(tile.take(0, axis) - tile.take(-1, axis)).max(), 2)

    def test_variants_keep_every_edge_in_all_three_maps(self) -> None:
        pixels = np.random.default_rng(42).integers(50, 130, (512, 768, 3), dtype=np.uint8)
        source = Image.fromarray(pixels)
        base = dict(kind="ground", allow=[], crop=[0, 0, 512, 512], tone=[70, 65, 60], contrast=.9)
        alternate = dict(base, crop=[256, 0, 768, 512], edge_crop=base["crop"])
        first = maps(source, base, (256, 256))
        second = maps(source, alternate, (256, 256))
        for name in ("", "_n", "_s"):
            a = np.asarray(Image.open(io.BytesIO(first[name])))
            b = np.asarray(Image.open(io.BytesIO(second[name])))
            for axis in (0, 1):
                for i in (0, -1):
                    np.testing.assert_array_equal(a.take(i, axis), b.take(i, axis))
            self.assertTrue(np.any(a != b))

    def test_shared_edge_rejects_bad_rim_or_tone(self) -> None:
        source = Image.new("RGBA", (768, 512), (80, 85, 88, 255))
        source.putpixel((750, 200), (0, 0, 0, 0))
        recipe = dict(kind="ground", allow=[], crop=[0, 0, 512, 512])
        for settings, reason in [
            (dict(edge_crop=[257, 0, 768, 512]), "double resolution"),
            (dict(edge_crop=[256, 0, 768, 512]), "ground must cover"),
            (dict(tone=[256, 0, 0]), "RGB ground tone"),
        ]:
            with self.assertRaisesRegex(ValueError, reason):
                maps(source, dict(recipe, **settings), (256, 256))

    def test_import_budget(self) -> None:
        self.assertIn("quality=0.96", settings("car_n.png", 110000))
        self.assertIn("quality=0.86", settings("car.png", 110000))
        self.assertNotIn("mode=1", settings("car_s.png", 110000))
        self.assertNotIn("mode=1", settings("painted/icon/car.png", 110000))

    def test_refuses_an_existing_owner(self) -> None:
        with self.assertRaisesRegex(ValueError, "still belongs"):
            install(self.root, "art_07", self.source, self.recipe)


class WebSceneryTest(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = "assets/generated/painted/sprite/world/"
        self.files = {}
        material = b'[gd_resource type="CanvasTexture"]\n'
        for part in ("bed", "bed_n", "bed_s", "unused"):
            path = self.folder + part + ".png"
            if part != "unused":
                material += f'[ext_resource path="res://{path}"]\n'.encode()
            target = f".godot/imported/{part}.ctex"
            self.files[path + ".import"] = f'path="res://{target}"'.encode()
            self.files[target] = self.texture()
        self.files[self.folder + "bed.tres"] = material
        self.files["assets/generated/painted/sprite/portraits/a.png.import"] = b""

    @staticmethod
    def texture() -> bytes:
        # Distinct dummy payloads with the same framing as Godot's WebP levels.
        header = web.HEADER.pack(b"GST2", 1, 7, 4, web.WEBP, 7, 4, 2, 5)
        return header + b"".join(struct.pack("<I4sI4sI", 16, b"RIFF", 8, b"WEBP", i)
                                 for i in range(3))

    def test_artwork_keeps_its_size_and_remaining_levels(self) -> None:
        data = self.texture()
        reduced = web.half(data)
        self.assertEqual(web.HEADER.unpack_from(reduced), (b"GST2", 1, 7, 4, 2, 3, 2, 1, 5))
        self.assertEqual(reduced[web.HEADER.size:], data[web.HEADER.size + 20:])
        with self.assertRaisesRegex(ValueError, "already reduced"):
            web.half(reduced)

    def test_refuses_a_broken_chain_or_unknown_format(self) -> None:
        data = self.texture()
        for bad in (data[:40], data[:60], data[:-1], data + b"x",
                    data.replace(b"WEBP", b"XXXX"), data.replace(b"GST2", b"GST3")):
            with self.subTest(bad=bad), self.assertRaises(ValueError):
                web.half(bad)

    def test_only_follows_painted_materials(self) -> None:
        self.assertEqual(web.scenery(self.files), {
            ".godot/imported/bed.ctex", ".godot/imported/bed_n.ctex", ".godot/imported/bed_s.ctex",
        })
        del self.files[".godot/imported/bed_n.ctex"]
        with self.assertRaisesRegex(ValueError, "bed_n"):
            web.scenery(self.files)

    def test_failed_conversion_keeps_original_pack(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            pack = Path(folder) / "game.pck"
            self.files[".godot/imported/bed_s.ctex"] = b"broken"
            head = struct.pack("<4sI12xI", b"GDPC", 4, 2) + bytes(88)
            original = web.write(head, [(k, v, bytes(16), 0) for k, v in self.files.items()])
            pack.write_bytes(original)
            with self.assertRaisesRegex(ValueError, "bed_s"):
                web.reduce_pack(pack)
            self.assertEqual(pack.read_bytes(), original)

    def test_pack_replaces_only_the_three_imports_and_refreshes_digests(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            pack = Path(folder) / "game.pck"
            head = struct.pack("<4sI12xI", b"GDPC", 4, 2) + bytes(88)
            entries = [(k, v, bytes(16), 0) for k, v in self.files.items()]
            pack.write_bytes(web.write(head, entries))
            web.reduce_pack(pack)
            after = web.read(pack.read_bytes())
            self.assertEqual(len(entries), len(after))
            for before, saved in zip(entries, after, strict=True):
                name, data, digest, flags = saved
                if name in web.scenery(self.files):
                    self.assertEqual(data, web.half(before[1]))
                    self.assertEqual(digest, hashlib.md5(data, usedforsecurity=False).digest())
                    self.assertEqual(flags, before[3])
                else:
                    self.assertEqual(saved, before)
