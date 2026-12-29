# Millrace

The first region: a small mill town between a creek and the river: a main street, loops of houses with cul-de-sacs, a railway in the south and woods all around. New game opens it. A run starts in the line depot, which lies in another part of the town each time, and the way on to Brennock is the river bridge in the east. It has three ground plans, `creek`, `millpond` and `ridge`, and every seed deals the town anew on one of them.

![One dealing of the town](millrace/region.jpg)

## Places

| Kind | Places |
| --- | --- |
| Landmarks, always there | `line_depot` (start), `firehouse` (hideout), `school` (den), `strip_mall`, `water_tower`, `station` (den), `church`, `river_bridge` (crossing) |
| Always there | `radio_shop` (hideout), `clinic` (den) |
| 7 or 8 of these 15 | `house_alder`, `house_birch`, `house_cedar`, `house_dogwood`, `duplex`, `gas_station`, `diner`, `laundromat`, `auto_shop`, `pharmacy`, `police_post`, `park`, `allotments`, `storage`, `construction` |

The files are `content/locations/millrace/<place>.map`. A picture of each is in `docs/features/millrace/`. The rules for where they may stand are in `content/regions/millrace.json`, described in [worldgen.md](worldgen.md).

## Scenes and what has happened

- **Scenes:** 12 to 14 small ones from a pool of 31 fill the land between the houses, such as a birthday picnic nobody cleared, a hunting blind or a school run that ended in a ditch. More than a third hold something that exists nowhere else (`content/items/millrace_finds.json`, found through `content/loot/millrace/scenes.json`).
- **Conditions:** in every run one quarter is flooded, burnt or swept by the Authority, with its own ground, wreckage and two scenes that stand only there.
- **Shared between two runs:** about 60 % of the places, scenes included. `test_millrace_runs.gd` allows 65 %.
- **Packs** stand on the way to the bridge. See [worldgen.md](worldgen.md).

No quest, job or person may count on a place that is not always there.

## What other work can build on

- **Story markers:** `millrace.depot.radio`, `millrace.firehouse.radio`, `millrace.school.roof` (on the roof), `millrace.tower.top` (on the roof), `millrace.church.hall`, `millrace.church.yard`, `millrace.bridge.gate` and `millrace.radio_shop.set`.
- **Den shells:** the school, the station and the clinic have one `den` marker each at street level and no level below. The den itself is a map of its own that is entered there.
- **The crossing:** `crossing.millrace_brennock` is shut until something calls `RegionService.open_crossing`. The Brennock region must list the same crossing on its west side.
- **Trader:** Ada Pruitt of the Holdouts, in the church. The files are `millrace.json` in `content/npcs/` and `content/traders/`, and `content/dialogue/millrace/pruitt.json`.
- **People who attack:** scavengers camp in `storage`.

There is no goal or story yet. That is backlog item C2.

## Loot

Ordinary containers use the `loot.common` tables. `content/loot/millrace/` holds the rest: `landmarks.json` for what a landmark is known for, `caches.json` for roofs and other places that take a climb, and `locked.json` for what lies behind a lock.

## Add a place

1. Draw `content/locations/millrace/<place>.map`. Up to 40 by 40 cells it finds room anywhere along a road. A larger one should get a spot in the ground plans.
2. Run `python3 tools/mapc/mapc.py content/locations/millrace/<place>.map` and `make import`.
3. Add its name to `content/text/millrace.csv` and its ID to the pool in the region file.
4. Run `make unit FEATURE=millrace` and `make scenario FEATURE=millrace`. The first deals 200 seeds, the second walks from the start to the bridge and up and down every ladder, pipe and stair.

The sandbox `millrace` opens the region without the menus.

All the numbers, such as how many infected there are and what lies where, are first guesses that nobody has played.
