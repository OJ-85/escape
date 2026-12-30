# Localisation

How the game gets into other languages. The format of a translation is in [the contract](../contracts/content.md).

## The texts are frozen

Each changed English text costs a translation in every language, so `make validate` fails when a text in `content/text/` is not the frozen one. To add or change one on purpose:

```
python3 tools/loc/freeze.py                  # what differs, and how many words it costs
python3 tools/loc/freeze.py --accept ui      # takes over content/text/ui.csv
```

Commit `tools/loc/frozen/ui.txt` with the text. A new key is always fine. Before changing the words of an old one, ask whether it is worth it. After a merge conflict in a frozen file, run `--accept` again.

`tools/validate/check_loc.py` also looks for words that are written into scripts, scenes or data, where nobody can translate them.

## Adding a language

1. `python3 tools/loc/export.py de` writes `build/loc/escape_de.csv`, `glossary.csv` and `guide.md`. Send all three to the translator. With `--open` it holds only what is new or changed since the last import.
2. `python3 tools/loc/import.py de escape_de.csv --name=Deutsch` checks the table and writes `content/text/de/`. A lost `{value}`, a broken word form or an open tag stops it. An unfinished table is fine: the rest stays English.
3. `pip install -r tools/loc/requirements.txt`, then `python3 tools/loc/fonts.py`. German, Polish, Turkish or Vietnamese need nothing. For Russian, Greek, Chinese, Japanese and Korean it adds fonts with just the letters in use: about 0.1 MB for Russian and 2 MB for Chinese. `fonts.json` says which font stands in.
4. `make import`, `make unit FEATURE=loc` (every letter has a font) and `LOC_LANGUAGE=de make scenario FEATURE=loc` (every screen has room). The nightly run does the last one for all languages.

Thai and languages written from right to left are not supported: their line breaks and mirrored screens need work of their own.

**The setting** "Language" shows up in the main menu once there is a translation. "Automatic" takes the language of the computer. A run can go on in another language; only what was already written on the paper map stays as it is.

**Numbers and units:** pass a number as a value and let the text choose the word, `{days} {days|day|days}`. Pass a distance as `feet` and `metres`, or `miles` and `km`, and let the text take one.

## Room for longer texts

German or Finnish needs about a third more room than English, and single words can be twice as long. `tests/scenario/loc/test_loc_room.gd` opens the scenes of **all** golden pictures on the narrowest screen that the game supports (Steam Deck), in a made-up language, and fails when a text is cut off, leaves the picture or its panel, or lies on another text. A new screen is checked as soon as it has a golden picture.

- `LocPseudo` makes the language: accents, brackets around every text, and 30 to 100 % more letters. With `start(true)` every text of a kind, such as the name of an item, becomes the longest of its kind.
- `LocRoom` looks at the layout, not at pixels. Text that a script draws itself (`draw_string`) is not seen by it.
- A golden case with `"longer": true` is drawn in that language, and with `"longest": true` too it shows the longest texts. The cases in `tests/golden/loc/` are for looking at.

What helps a screen to fit: `UiKit.let_wrap(button)` for buttons in a list, `UiColumnHeading` for headings in a narrow column, `autowrap_mode` for every sentence, and an `HFlowContainer` for a row of buttons.
