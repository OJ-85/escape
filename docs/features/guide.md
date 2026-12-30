# Field guide

A page of the pause menu that explains the game while it is played: the basics from the start, enemies once they were met, and items once they were carried. Try it with `make run ARGS="--sandbox=guide"`, then `guide all` in the console.

## Parts

| Part | Job |
| --- | --- |
| `GuideEntryDef` | A written entry, from `content/guide/` |
| `GuideLog` | What was met, brought down and carried in this run. A play system, saved as the section `guide`. |
| `GuidePage` | The page: chapters on the left, the entry in focus on the right |
| `GuidePortrait` | An enemy drawn with its own rig, so new art shows up by itself |
| `GuideRecipes` | What an item is used for, by the recipes that the player knows |

## Rules

- **An enemy is met** when the player sees it within `meet_m`, is hurt by it or kills it. One that lies in wait is not, or the guide would give it away. A notification says that there is something new.
- **Its numbers** appear after `studied.usual` of them were brought down, or `studied.big` for those with the tag `boss` or `heavy`. What to do about it is there from the start, because somebody who has to win first does not need it any more.
- **Numbers come from the definitions,** so they are always the real ones. Speed is told by whether the player can walk, jog or sprint away.
- **Items** need nothing: their entries come from `content/items/`. Recipes that have to be learned stay a secret.
- **Older saves** open with what is in the backpack. Enemies are met anew.

## Adding an entry

Every enemy needs one, and `tests/unit/guide/` fails without it. Add it to a file in `content/guide/`, with the texts in the CSV of your feature or in `guide.csv`:

```json
{"id": "guide.husk", "chapter": "infected", "order": 10, "title_key": "infected.husk.name",
  "text_key": "guide.husk.text", "tip_key": "guide.husk.tip", "enemies": ["enemy.husk"]}
```

Forms that belong together share an entry. The first of `enemies` gives the picture and the numbers. An entry of the chapter `basics` has `actions` instead, which are shown with the buttons of the device in use.

## Debug

`guide`, `guide meet <enemy>`, `guide kill <enemy> [count]`, `guide item <item>` and `guide all`.
