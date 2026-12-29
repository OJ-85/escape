# Loot

What containers on a map hold, and what it takes to get it. Try it with `make run ARGS="--sandbox=loot"`. A blueprint names a table, `loot=loot.common.kitchen`, and `LootContainer` fills itself from it. It replaces the plain container of the world feature.

## Tables

`content/loot/<name>.json`:

```json
[{"id": "loot.millrace.shop", "rolls": [
  {"item": "item.canned_food", "chance": 0.6, "min": 1, "max": 3},
  {"item": "item.pistol", "chance": 0.05, "tier": "rare", "condition": [0.3, 0.8], "loaded": [0, 4]},
  {"item": "item.bloom", "chance": 0.4, "tier": "night"}
]}]
```

- Each roll is drawn on its own. Without a `chance` the item is always there, whatever the scarcity. Use that for keys.
- The same run seed and container always give the same loot, in whatever order they are searched.
- `condition` and `loaded` are for weapons: how worn they are, and the rounds in them.
- What is left in a container is saved. A table that does not exist leaves it empty.

`content/loot/common.json` has a table for each usual place: `kitchen`, `bedroom`, `bathroom`, `trash`, `garage`, `car`, `shop`, `hardware`, `electronics`, `office`, `pharmacy`, `police`, `hunting`, `workshop`, `night_growth` and `night_cache`. Use them for ordinary containers and write a table of your own for a special one. A new item that should turn up while scavenging has to be added to one of them.

## Tiers and scarcity

The region is the second word of the location's ID, such as `millrace` in `location.millrace.school`. `scarcity` in the tuning says how much is missing there, from 0 to 1. The tier of a roll says how much of that it feels: `common` all of it, `uncommon` less, `rare` little. So food runs out toward the Line, while a gun stays worth looking for.

`night` rolls are only found at night. A container that has them has to be searched again after dark, even if it was searched by day, and gives them once in a run.

## Searching

The first search takes a few seconds and makes noise at intervals, louder for metal. Letting go starts it over. After that the container opens at once, and an empty one says so. Seconds and loudness depend on the `kind` in the blueprint.

`LootContainer.create(table, kind, save_id)` makes one without a map.

## Tuning

`content/tuning/loot.json`

| Value | Meaning |
| --- | --- |
| `abundance` | factor on every chance, for difficulty modes |
| `scarcity.<region>` | what is missing in a region. One that is not listed is not scarce. |
| `tier_loss.<tier>` | how much of the scarcity a tier feels |
| `search.seconds`, `search.kinds` | time to search, and what differs by kind. `loud` uses the louder noise. |
| `search.reopen_seconds`, `search.noise_every_seconds` | opening it again, and time between noises |

The noises are in `content/noise/loot.json`.

## Debug

`loot` lists the tables, and `loot missing` the items that no shared table holds. `loot common.police locker` puts such a container beside the player.
