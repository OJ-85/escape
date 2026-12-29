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
- `or` lists other items it may be instead, each as likely as the first. It saves room in a full container, and leaves the other rolls as they were.
- `condition` and `loaded` are for weapons: how worn they are, and the rounds in them.
- What is left in a container is saved. A table that does not exist leaves it empty.

`content/loot/common.json` has a table for each usual place: `kitchen`, `bedroom`, `bathroom`, `trash`, `garage`, `car`, `shop`, `hardware`, `electronics`, `office`, `pharmacy`, `police`, `hunting`, `workshop`, `night_growth` and `night_cache`. Use them for ordinary containers and write a table of your own for a special one. A new item that should turn up while scavenging has to be added to one of them.

## Tiers and scarcity

The region is the second word of the location's ID, such as `millrace` in `location.millrace.school`. `scarcity` in the tuning says how much is missing there, from 0 to 1. The tier of a roll says how much of that it feels: `common` all of it, `uncommon` less, `rare` little. So food runs out toward the Line, while a gun stays worth looking for.

`night` rolls are only found at night. A container that has them has to be searched again after dark, even if it was searched by day, and gives them once in a run.

## Searching

The first search takes a few seconds and makes noise at intervals, louder for metal. Letting go starts it over. After that the container opens at once, and an empty one says so. Seconds and loudness depend on the `kind` in the blueprint.

`LootContainer.create(table, kind, save_id)` makes one without a map.

## Lockpicking

A lockpick works on doors with `lock=simple`, for a player without the key. Try it with `make run ARGS="--sandbox=loot/picking"`.

- Using the door starts it. A pointer sweeps along a track, and `interact` stops it. Inside the zone the pin sets. Each pin is faster and narrower than the one before.
- A slip is heard further away than a pin that sets. After a few slips the lockpick breaks, and the next one takes over with the pins still set. A lock picked cleanly costs nothing.
- The world goes on. Being hurt, walking away or running out of lockpicks ends it, and the pins fall back.
- **Without the timing:** the setting `setting.accessibility.lock_timing` turns the pointer off. The lock then opens after a while and costs one lockpick.

`LockAttempt` holds the rules, `LockpickSystem` joins them to the door or container and the input, and `LockpickView` draws them.

## Locked doors

Write a door as a letter with `door lock=simple` instead of `+`. Every region has at least six, and what lies behind them is a table better than what stands in the open. `tools/validate/check_locks.py` counts them. It also makes sure that no person, quest mark, way up, crossing or den can only be reached with a lockpick.

## Locked containers

Maps say nothing about them. `LootContainer` decides by the run, its save ID and its kind (`lock.containers`), so 12 to 15 % of all containers are locked in every run, on new maps too. They hold more that is uncommon or rare (`lock.contents`), and never nothing. Never locked are containers in a location with the tag `hideout`, and tables with something promised (a roll without `chance`), a quest item or a roll of the night.

## Tuning

`content/tuning/loot.json`

| Value | Meaning |
| --- | --- |
| `abundance` | factor on every chance, for difficulty modes |
| `scarcity.<region>` | what is missing in a region. One that is not listed is not scarce. |
| `tier_loss.<tier>` | how much of the scarcity a tier feels |
| `search.pace` | factor on the time to search, for perks and gear |
| `search.seconds`, `search.kinds` | time to search, and what differs by kind. `loud` uses the louder noise. |
| `search.reopen_seconds`, `search.noise_every_seconds` | opening it again, and time between noises |
| `lock.pins`, `lock.zone`, `lock.sweep_seconds` | number of pins, width of the first zone as a share of the track, and time from one end to the other |
| `lock.zone_narrower_per_pin`, `lock.sweep_faster_per_pin` | how each pin gets harder |
| `lock.slips_per_pick` | slips until a lockpick breaks |
| `lock.steady_seconds_per_pin` | time for each pin without the timing |
| `lock.containers.<kind>` | share of the containers of a kind that are locked. A kind that is not listed never is. |
| `lock.contents.<tier>` | factor on the chances of a tier behind a lock |
| `lock.leave_m` | how far the player may move before it ends |

The noises are in `content/noise/loot.json`.

## Debug

`loot` lists the tables, and `loot missing` the items that no shared table holds. `loot common.police locker` puts such a container beside the player.
