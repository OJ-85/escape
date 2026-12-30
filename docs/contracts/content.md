# Content

Everything the designers tune is a data file in `content/`, found by scanning folders. Adding content means adding a file.

## Definitions

`content/<kind>/` holds the definitions of one kind, as JSON objects or arrays of objects, in any subfolders. Folders that start with `_` are skipped.

```gdscript
var def: ItemDef = Content.items.get_def(&"item.bandage") as ItemDef
var recipes: Array[ContentDef] = Content.registry(&"recipes").with_tag(&"field")
```

Definitions are shared. Never change one at run time.

### Adding a kind

1. `content/<kind>/_schema/kind.json`: `{"id_prefix": "item", "def": "res://game/items/item_def.gd"}`
2. `content/<kind>/_schema/schema.json`: the schema every definition is checked against.
3. The `def` script extends `ContentDef` and declares typed variables named like the JSON fields. They are filled in automatically. `[x, y]` becomes a `Vector2` and `"#rrggbb"` a `Color`. Override `_loaded()` to compute more.

A feature with its own file format sets `{"custom": true}` in `kind.json` and loads the folder itself. The folders `text`, `extensions`, `tuning` and `locations` are not kinds.

`items` and `enemies` have starter definitions. Their features (A6, A5) own and extend them.

### Schema keywords

A strict subset of JSON Schema: `type`, `description`, `properties`, `required`, `additionalProperties`, `items`, `minItems`, `maxItems`, `enum`, `pattern`, `minimum`, `maximum`. Any other keyword is an error. Set `additionalProperties` to `false`, so typing mistakes are caught.

Three more check references:

| Keyword | The string must be |
| --- | --- |
| `"x-ref": "items"` | the ID of a definition of that kind |
| `"x-text": true` | a text key |
| `"x-asset": true` | an asset ID. A missing one is counted, not an error, because art comes later. |

Invalid content is reported at start and fails `test_all_shipped_content_is_valid`.

## Tuning values

Numbers that belong to a system go in `content/tuning/<feature>.json`:

```gdscript
var tuning: TuningTable = Content.tuning(&"player")
var speed: float = Units.m(tuning.number("sprint.speed_mps"))
```

A missing key is an error. `override(key, value)` changes a value until `clear_overrides()`, for difficulty modes, debug commands and tests. Overrides only work if you read values when you use them, so do not copy them into variables that live long.

## Text

Player-facing text lives in `content/text/<feature>.csv` with the header `keys,en`. Placeholders are named.

```gdscript
Localization.text(&"items.full", {"item": "Rope"})
```

`Label` and `Button` translate a key by themselves when it is set as their text. Run `make import` after changing a CSV.

A text depends on nothing but its key and its values: never build a sentence from pieces, because other languages order them differently. Where a text has a distance, pass it in feet and in metres, so a translation can use either.

### Translations

English is the source. A translation is a folder `content/text/<locale>/` with the same file names, the header `keys,<locale>,_source`, and a `language.json`:

```json
{"name": "Suomi", "fonts": {"font.ui.body": ["font.loc.body"]}}
```

`name` is what the player picks from, and `fonts` says which fonts stand in for letters that ours do not have. A text without a translation stays English. `Localization.use(locale)` shows the game in a language, `Localization.languages()` lists them.

A text can choose a word by a number: `{days} {days|day|days}`. The forms come in the order that gettext uses for the language, so Russian and Polish take three.

Never edit these folders by hand. `tools/loc/` writes them, see [the localisation page](../features/loc.md).
