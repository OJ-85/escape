import importlib
import tempfile
import unittest
from pathlib import Path

import loc_scan
import loc_texts
from loc_context import contexts, people

importer = importlib.import_module("import")


class Faults(unittest.TestCase):
    def test_a_translation_may_move_values_and_use_metres(self):
        self.assertEqual(loc_texts.faults("{feet} ft from {place}", "{place}: {metres} m"), [])

    def test_a_word_form_counts_as_the_value(self):
        self.assertEqual(loc_texts.faults("Day {days}", "{days} {days|день|дня|дней}"), [])

    def test_what_would_show_wrongly_is_found(self):
        for text in ("Tag", "Tag {dayz}", "Tag {days", "Tag {days|Tage}", "Tag {days} "):
            self.assertTrue(loc_texts.faults("Day {days}", text), text)
        self.assertTrue(loc_texts.faults("[b]Run[/b]", "[b]Lauf"))


class Import(unittest.TestCase):
    def row(self, **changes):
        text = loc_texts.english()["ui"]["ui.on"]
        return {"key": "ui.on", "english": text, "translation": "An"} | changes

    def test_a_text_goes_to_the_file_of_its_key(self):
        files, wrong, notes = importer.merge("xx", [self.row()])
        mark = loc_texts.mark(self.row()["english"])
        self.assertEqual(files["ui"]["ui.on"], {"keys": "ui.on", "xx": "An", "_source": mark})
        self.assertEqual((wrong, notes), ([], []))

    def test_an_older_english_text_keeps_its_mark(self):
        files, _, notes = importer.merge("xx", [self.row(english="Once")])
        self.assertEqual(files["ui"]["ui.on"]["_source"], loc_texts.mark("Once"))
        self.assertEqual(len(notes), 1)

    def test_empty_and_removed_texts_are_left_out(self):
        rows = [self.row(translation=" "), self.row(key="ui.never")]
        files, wrong, notes = importer.merge("xx", rows)
        self.assertEqual((files, wrong, len(notes)), ({}, [], 1))

    def test_a_table_from_a_spreadsheet_is_read(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "table.csv"
            path.write_text('\ufeffkey;english;translation\r\nui.on;On;"A;n"\r\n', "utf-8")
            self.assertEqual(importer.read(path)[0]["translation"], "A;n")


class Context(unittest.TestCase):
    def test_a_translator_learns_who_speaks(self):
        found = contexts()
        self.assertEqual(found["act1.calloway.hub_1"], ("dialogue: line", "Ines Calloway"))
        self.assertEqual(found["act1.calloway.hub_c1"][1], "the player")
        self.assertIn("they", people()["Ellis Wren"])


class Scan(unittest.TestCase):
    def test_words_in_a_script_are_found(self):
        with tempfile.TemporaryDirectory() as folder:
            script = Path(folder) / "game/some/some.gd"
            script.parent.mkdir(parents=True)
            script.write_text('func a() -> void:\n\tlabel.text = "Open the door"\n', "utf-8")
            self.assertEqual(len(loc_scan.in_scripts(Path(folder))), 1)


if __name__ == "__main__":
    unittest.main()
