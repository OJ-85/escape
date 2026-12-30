# Coldwater Valley

The fourth region: farms, forest and mining towns, about 400 m across. The player comes up from the Stacks at the dam in the west and leaves for the Buffer by the logging road in the east. The valley is flat, sight is short and sound decides.

There is no grid of streets. One dirt road winds from the dam to the gate, lanes branch off it and end, trails lead through the woods, and a creek stops whoever walks straight on. It has three ground plans, and each may be mirrored from north to south:

| Plan | What it is |
| --- | --- |
| `switchback` | The road doubles back on itself in two long bends. One creek cuts the valley in half, and only the road crosses it, and in half of the runs a trail. |
| `pond` | The road goes around a lake in the middle. A lane takes the other side, and an ore railway ends at the mine. |
| `two_creeks` | Two creeks cut off two corners. The road weaves between them. |

![One dealing of the valley](coldwater/region.jpg)

## Places

| Kind | Places |
| --- | --- |
| Crossings | `spillway` (west, `crossing.stacks_coldwater`), `logging_gate` (east, `crossing.coldwater_buffer`) |
| Hideouts | `ranger_station` (also the start of a run that begins here), `orchard_farm` |
| Dens | `mine` (No. 6), `sawmill`, `creamery` |
| Always there | `tanner_field` (the airfield, two blocks), `choir_hall`, `fire_tower`, `assay_office`, `old_chapel`, `beekeeper`, `company_row` |
| 5 of these 11 | `barn_farm`, `silo_farm`, `lake_cabin`, `hunters_cabin`, `trailer_park`, `country_store`, `feed_store`, `miners_bar`, `clearcut`, `campground`, `quarry` |

The files are `content/locations/coldwater/<place>.map`. The rules for where they may stand are in `content/regions/coldwater.json`, described in [worldgen.md](worldgen.md).

## Scenes and what has happened

- **Scenes:** 13 to 15 small ones from a pool of 37 fill the woods and fields: a corn maze, a school under the trees, a rowing boat far from any water. Of these, 15 hold something that exists nowhere else (`content/items/coldwater_finds.json`, found through `content/loot/coldwater/scenes.json`).
- **Conditions:** in every run something has happened to one part of the valley. A storm has laid the trees flat (`blowdown`), a plane has covered it in white dust that killed what grew and what walked (`dusting`), or the Choir has passed through and left effigies and shoes (`procession`). Each has two scenes that stand only there.
- **Shared between two runs:** about 64 % of the places, scenes included, because twelve places carry the story and are always there. `test_coldwater_runs.gd` allows 65 %.
- **Packs** stand on the road and wander off it. The numbers and how to tune them are in [worldgen.md](worldgen.md).

No quest, job or person may count on a place that is not always there.

## What other work can build on

Every marker below is in a place that is always there and starts with `coldwater.`.

| Marker | Where |
| --- | --- |
| `choir.aurel`, `choir.solvay`, `choir.hall` | in the grange hall of the Choir |
| `choir.yard`, `choir.fire` | outside it |
| `solvay.notes` | the cabin at the fire tower |
| `fire_tower.foot`, `fire_tower.top` | below the tower and on it, the only high ground |
| `crossing.gate`, `spillway.gate` | at the two crossings |
| `tanner.plane`, `tanner.hangar`, `tanner.office` | Tanner Field, for the Air route ([air.md](air.md)): the helicopter, its hangar, and the office where the pilot waits |
| `mine.gate` | in front of the pithead, for the mine route |
| `assay.surveyor` | the assay office, where Ruth Lindqvist lives |
| `chapel.altar`, `chapel.graves`, `beekeeper.hives`, `company_row.graves` | as they say |
| `ranger.radio`, `orchard.radio` | a radio set in each hideout |

- **Trader:** Sister Wick of the Choir, in the hall. She pays nothing for suppressant and well for bloom.
- **Nothing infected** and nobody armed is placed in the settlement.
- **Infected of the valley:** the [Caller](caller.md) and the [Cantor](cantor.md).

## The Choir and its jobs

Three more people live in the settlement, besides Wick and the people of the main story. All ten jobs are in `content/quests/coldwater/jobs.json` as `quest.coldwater.job_<name>`. They change only what the Choir thinks of the player, which is -20 at the start of a run, and touch nothing of the main story. `test_coldwater_jobs.gd` does them all.

| Person | Jobs, in the order they open |
| --- | --- |
| Brother Loam, in the garden | `food`, then `hives` and `creamery` |
| Edda, in the hall | `graves`, `altar`, `sawmill` |
| Tobin, by the fire | `tower`, `callers`, `mine` (the [Deep Choir](deep_choir.md)) |
| Sister Wick, in the hall | `bloom` |

To give one of them something new to talk about, add a conversation with `"mode": "topic"` for `npc.coldwater.loam`, `.edda`, `.tobin` or `.wick`.

## Dens

| Den | Below | What is there |
| --- | --- | --- |
| `den.coldwater.mine` | the No. 6 mine | the [Deep Choir](deep_choir.md), so no heart |
| `den.coldwater.sawmill` | the sawmill cellar | a heart, sleepers between the saws |
| `den.coldwater.creamery` | the cold store | a heart, husks between the vats |

The two with a heart can be cleared without a fight by going slowly, and `test_coldwater_dens.gd` does so. The maps are in `content/dens/coldwater/`, a sandbox for each is `coldwater/den_<name>`.

## Weather and forest

`ColdwaterWeather` is a play system that sets the fog and rain of `LightingSystem` while the region is open. The sky follows from the seed and the hour. It is foggy at dawn, and thicker between the trees (blocks with `tile.world.forest`). Fog and rain shorten sight, and rain covers noise. It draws nothing: listen to `LightingSystem.weather_changed` for the picture.

The numbers are in `content/tuning/coldwater.json`.

## Loot

`content/loot/coldwater/`: `landmarks.json`, `caches.json` for homes and out-of-the-way places, `locked.json` for what is behind a lock. Everything else uses `loot.common`.

## Art

`tools/artgen/artgen/generators/coldwater.py`: corn, stubble and bracken; silo, hay bale, tractor, airplane, headframe, mine cart, log pile, tent, beehive, saw bench, campfire, boat, and the effigies of the Choir. Walls in the region are timber (`tile.coldwater.wall`).

The sandbox `coldwater` opens the region without the menus. All numbers are first guesses that nobody has played.
