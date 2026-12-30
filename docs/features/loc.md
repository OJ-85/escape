# Localisation

How the game gets into other languages. The format of a translation is in [the contract](../contracts/content.md).

## Room for longer texts

German or Finnish needs about a third more room than English, and single words can be twice as long. `tests/scenario/loc/test_loc_room.gd` opens the scenes of **all** golden pictures on the narrowest screen that the game supports (Steam Deck), in a made-up language, and fails when a text is cut off, leaves the picture or its panel, or lies on another text. A new screen is checked as soon as it has a golden picture.

- `LocPseudo` makes the language: accents, brackets around every text, and 30 to 100 % more letters. With `start(true)` every text of a kind, such as the name of an item, becomes the longest of its kind.
- `LocRoom` looks at the layout, not at pixels. Text that a script draws itself (`draw_string`) is not seen by it.
- A golden case with `"longer": true` is drawn in that language, and with `"longest": true` too it shows the longest texts. The cases in `tests/golden/loc/` are for looking at.

What helps a screen to fit: `UiKit.let_wrap(button)` for buttons in a list, `UiColumnHeading` for headings in a narrow column, `autowrap_mode` for every sentence, and an `HFlowContainer` for a row of buttons.
