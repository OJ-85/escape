"""Tests of the map compiler. Run by tools/mapc/check.sh."""

import random
import unittest
from pathlib import Path

import geometry
from blueprint import parse
from emit import emit
from mapc import build
from validate import Known, validate

ROOT = Path(__file__).resolve().parents[2]
HEAD = "@location location.test.house\n@name world.sandbox.corner_shop\n"
HOUSE = ["#####", "#...#", "##+##", ".....", "E...."]


class FakeKnown:
    text_keys = {"world.sandbox.corner_shop"}

    def ids(self, kind: str) -> set[str]:
        return {"enemy.husk"} if kind == "enemies" else set()


def read(street: list[str], legend: str = "", **levels: list[str]):
    text = HEAD + f"@size {len(street[0])} {len(street)}\n@legend\n{legend}\n"
    for name, rows in {"street": street, **levels}.items():
        text += f"@level {name}\n" + "\n".join(rows) + "\n"
    blueprint = parse(text, Path("test/house.map"))
    if not blueprint.failed:
        validate(blueprint, FakeKnown())
    return blueprint


def errors(*args, **levels) -> str:
    return "\n".join(p.text for p in read(*args, **levels).problems if p.is_error)


class ParserTest(unittest.TestCase):
    def test_the_example_in_the_contract_compiles(self) -> None:
        page = (ROOT / "docs/contracts/map_blueprints.md").read_text(encoding="utf-8")
        text = page.split("```text\n")[1].split("```")[0]
        blueprint = parse(text, Path("millrace/gas_station.map"))
        self.assertEqual([p.text for p in blueprint.problems], [])
        known = FakeKnown()
        known.text_keys = {"millrace.gas_station.name"}
        validate(blueprint, known)
        self.assertEqual([p.text for p in blueprint.problems if p.is_error], [])

    def test_a_good_map_has_no_errors(self) -> None:
        self.assertEqual(errors(HOUSE), "")

    def test_mistakes_in_the_grid_are_found(self) -> None:
        self.assertIn("4 cells, not 5", errors(HOUSE[:3] + ["....", "E...."]))
        self.assertIn("unknown character 'Q'", errors(HOUSE[:3] + ["..Q..", "E...."]))

    def test_mistakes_in_the_legend_are_found(self) -> None:
        for legend, expected in {
            "# marker id=a": "cannot be changed",
            "S spawn state=idle": "either enemy or npc",
            "C container kind=shelf": "loot is missing",
            "L light radius_m=big": "must be a number",
            "L light brightness=2": "unknown key brightness",
            "T tile asset=tile.a physics=hard": "physics is one of",
            "S spawn enemy=enemy.nobody": "enemy.nobody is not in content/enemies",
            "S spawn enemy=enemy.husk chance=2": "chance is at most 1",
            "R room size=big": "size looks like 6x4",
        }.items():
            with self.subTest(legend):
                self.assertIn(expected, errors(HOUSE, legend))

    def test_unknown_types_do_not_break_the_compiler(self) -> None:
        self.assertEqual(errors(HOUSE[:3] + ["..Z..", "E...."], "Z shrine mood=grim"), "")


class GroundTest(unittest.TestCase):
    def test_things_take_over_the_floor_beside_them(self) -> None:
        legend = "w tile asset=tile.a.wood\nM marker id=a\nP prop asset=sprite.a angle=30"
        scene = emit(read(["#####", "#wMP#", "##+##", ".....", "E...."], legend))
        rows = scene.split("ground = PackedStringArray(")[1].split(")")[0]
        # Tile 0 is the usual floor, 1 the wall on top and 2 the wood. The prop touches no wood.
        self.assertIn('"02200', rows)
        self.assertIn("prop_angles = PackedFloat32Array(30)", scene)


class ValidatorTest(unittest.TestCase):
    def test_a_map_needs_an_exit(self) -> None:
        self.assertIn("no exit", errors(HOUSE[:4] + ["....."]))

    def test_a_marker_behind_walls_is_reported(self) -> None:
        sealed = ["#####", "#.M.#", "#####", ".....", "E...."]
        self.assertIn("marker cannot be reached", errors(sealed, "M marker id=a"))

    def test_a_door_needs_a_wall_to_sit_in(self) -> None:
        self.assertIn("a door needs walls", errors(HOUSE[:3] + ["..+..", "E...."]))

    def test_links_must_lead_back(self) -> None:
        legend = "A link to=roof kind=ladder\nB link to=street kind=ladder"
        street = ["#####", "#.A.#", "##+##", ".....", "E...."]
        roof = ["_____", "_.B._", "_____", ",,,,,", ",,,,,"]
        self.assertEqual(errors(street, legend, roof=roof), "")
        roof[1] = "_B.._"
        self.assertIn("no link back", errors(street, legend, roof=roof))

    def test_one_character_can_be_both_ends_of_a_link(self) -> None:
        legend = "A link to=roof kind=ladder"
        street = ["#####", "#.A.#", "##+##", ".....", "E...."]
        roof = ["_____", "_.A._", "_____", ",,,,,", ",,,,,"]
        self.assertEqual(errors(street, legend, roof=roof), "")
        scene = emit(read(street, legend, roof=roof))
        self.assertIn('"to": "roof"', scene)
        self.assertIn('"to": "street"', scene)

    def test_a_zipline_needs_one_anchor_further_down(self) -> None:
        legend = "A link to=roof kind=ladder\nZ link to=street kind=zipline line=a\nz anchor line=a"
        street = ["#####", "#.A.#", "##+##", "....z", "E...."]
        roof = ["_____", "_.AZ_", "_____", ",,,,,", ",,,,,"]
        self.assertEqual(errors(street, legend, roof=roof), "")
        self.assertIn('"land": "4 3"', emit(read(street, legend, roof=roof)))
        self.assertIn("needs one anchor", errors([*street[:4], "E...z"], legend, roof=roof))
        upwards = "Z link to=roof kind=zipline line=a\nz anchor line=a"
        self.assertIn("cannot lead upwards", errors(["Z....", "E...."], upwards))
        self.assertIn("has a line", errors(street, legend.replace(" line=a\nz", "\nz"), roof=roof))

    def test_a_roof_only_opens_to_the_outside_at_a_port(self) -> None:
        legend = "A link to=roof kind=ladder\nP roof_port"
        street = ["#####", "#.A.#", "##+##", ".....", "E...."]
        roof = ["_____", "_.A.P", "_____", ",,,,,", ",,,,,"]
        self.assertEqual(errors(street, legend, roof=roof), "")
        roof[1] = "_.A.."
        self.assertIn("open at the edge", errors(street, legend, roof=roof))
        roof[1] = "_.AP_"
        self.assertIn("belongs at the edge", errors(street, legend, roof=roof))

    def test_a_place_behind_a_gap_counts_as_reached_when_a_jump_gets_there(self) -> None:
        legend = "A link to=roof kind=pipe\nM marker id=a"
        for gap, expected in {4: "", 5: "marker cannot be reached"}.items():
            width = gap + 9
            street = ["." * width, ".A" + "." * (width - 2), "E" + "." * (width - 1)]
            low = "____" + "," * gap + "_____"
            roof = [low, "_A._" + "," * gap + "_.M._", low]
            with self.subTest(gap):
                found = errors(street, legend, roof=roof)
                self.assertIn(expected, found) if expected else self.assertEqual(found, "")

    def test_a_place_behind_a_fence_counts_as_reached(self) -> None:
        yard = ["#####", "#.M.#", "%%%%%", ".....", "E...."]
        self.assertEqual(errors(yard, "M marker id=a"), "")
        thick = ["#####", "#.M.#", "%%%%%", "%%%%%", "E...."]
        self.assertIn("marker cannot be reached", errors(thick, "M marker id=a"))

    def test_other_levels_must_be_closed(self) -> None:
        roof = ["_____", "_...,", "_____", ",,,,,", ",,,,,"]
        self.assertEqual(errors(HOUSE, roof=roof), "")
        roof[1] = "_...."
        self.assertIn("open at the edge", errors(HOUSE, roof=roof))
        below = ["#####", "#..,#", "#####", ",,,,,", ",,,,,"]
        self.assertIn("a wall is missing", errors(HOUSE, below=below))

    def test_too_many_lights_on_one_screen(self) -> None:
        street = ["L" * 13, "E" + "." * 12]
        self.assertIn("13 lights on one screen", errors(street, "L light radius_m=5"))


class GeometryTest(unittest.TestCase):
    def test_rectangles_cover_every_cell_once(self) -> None:
        source = random.Random(4)
        cells = {(x, y) for x in range(20) for y in range(20) if source.random() < 0.6}
        covered = [
            (cx, cy)
            for x, y, w, h in geometry.merge(cells)
            for cx in range(x, x + w)
            for cy in range(y, y + h)
        ]
        self.assertEqual(len(covered), len(set(covered)))
        self.assertEqual(set(covered), cells)

    def test_walkable_area_keeps_its_distance_from_walls(self) -> None:
        rects = geometry.shrink(3, 3, 12, lambda x, y: (x, y) != (1, 1), lambda x, y: 0)[0]
        for x, y, w, h in rects:
            is_clear = x >= 64 + 12 or x + w <= 32 - 12 or y >= 64 + 12 or y + h <= 32 - 12
            self.assertTrue(is_clear, (x, y, w, h))
        self.assertEqual(sum(w * h for _, _, w, h in rects), 96 * 96 - 56 * 56)

    def test_neighbours_share_whole_edges(self) -> None:
        rects = [(0, 0, 100, 50), (0, 50, 40, 50), (40, 50, 60, 50)]
        corners = geometry.outline(rects)
        self.assertIn((40, 50), corners(rects[0]))


class EmitTest(unittest.TestCase):
    def test_output_is_stable_and_names_every_thing(self) -> None:
        blueprint = read(HOUSE)
        scene = emit(blueprint)
        self.assertEqual(scene, emit(read(HOUSE)))
        self.assertIn('{"type": &"door", "cell": Vector2i(2, 2), "props": {"axis": "x"}', scene)
        self.assertIn('{"type": &"exit", "cell": Vector2i(0, 4)', scene)

    def test_a_fence_is_marked_where_it_can_be_vaulted(self) -> None:
        scene = emit(read(["#####", "#...#", "%%%%#", ".....", "E...."]))
        self.assertEqual(scene.count('&"vault"'), 1)
        self.assertIn('&"vault", "cell": Vector2i(1, 2), "props": {"axis": "y"}', scene)
        self.assertIn("PackedVector2Array(13, -12, 83, -12, 83, 44, 13, 44)", scene)

    def test_vaults_end_at_the_border_of_a_chunk(self) -> None:
        rows = ["." * 20, "%" * 20, "E" + "." * 19]
        self.assertEqual(emit(read(rows)).count('&"vault"'), 2)
        columns = [".%."] * 19 + ["E%."]
        self.assertEqual(emit(read(columns)).count('&"vault"'), 2)

    def test_all_shipped_maps_are_valid(self) -> None:
        known = Known(ROOT)
        for path in sorted((ROOT / "content/locations").rglob("*.map")):
            with self.subTest(path.name):
                self.assertFalse(build(path, known)[0].failed)


if __name__ == "__main__":
    unittest.main()
