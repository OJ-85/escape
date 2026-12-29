# The Stacks

The third region: port, rail yards, refinery and the Ostrander campus, 6 by 6 blocks. The player comes from Brennock through the freight tunnel in the west and leaves by the lock gate in the east. Try it with `make run ARGS="--sandbox=stacks/stacks"`.

## Places

| Kind | Places |
| --- | --- |
| Crossings | `rail_tunnel` (start, to Brennock), `spillway_gate` (to Coldwater) |
| Always there | `ferry_dock` (people and trade, nothing hostile), `rail_yard`, `refinery` (den), `campus`, `container_port`, `substation`, `cold_store` (den), `grain_silos` (den) |
| Hideouts | `pilot_house` near the dock, `signal_box` near the rail yard |
| 10 to 12 of these 13 | `warehouse`, `truck_stop`, `weigh_station`, `customs_house`, `union_hall`, `scrapyard` (scavengers), `tank_farm`, `pump_station`, `machine_shop`, `boat_yard`, `fish_market`, `workers_row`, `canteen` |

The files are `content/locations/stacks/<place>.map`. The rules for where they stand are in `content/regions/stacks.json`, described in [worldgen.md](worldgen.md). To add a place, follow [millrace.md](millrace.md).

## What makes it different

The hazards of [industrial.md](industrial.md) are everywhere. A unit test holds every map to one rule: a leak has its valve, and a floor, spark, shutter or crane has its switch, on the same map.

- **Gas:** `refinery`, `rail_yard`, `tank_farm`, `weigh_station`.
- **Power to route:** `substation` (circuits `harbour`, `lamps`, `store`, `pump`), `campus` (`light`, `cold`, `water`), `container_port`, `rail_yard`, `refinery`, `pump_station`.
- **Cranes:** `container_port` (two, the eastern one drops its load), `rail_yard`, `warehouse`, `scrapyard`.
- **Roofs:** in `container_port` the rows of containers can be walked along the top, with gaps to jump. The three houses of `workers_row` share one roof.

## Dens

| Den | What it asks |
| --- | --- |
| `den.stacks.cold_store` | Melt water that carries current until its switch at the stairs is thrown |
| `den.stacks.grain_silos` | Dust in the belt tunnel that burns like gas. A shot sets it off, the wheel by the stairs clears it. |
| `den.stacks.refinery` | [The Foreman](foreman.md) |

Sandboxes: `stacks/cold_store`, `stacks/grain_silos` and `stacks/refinery`.

## What other work can build on

- **Markers:** `stacks.dock.hall`, `stacks.dock.boat`, `stacks.dock.pier`, `stacks.yard.fuel`, `stacks.yard.manifest`, `stacks.campus.archive`, `stacks.campus.lab`, `stacks.campus.samples`, `stacks.port.beacon` (on the roof), `stacks.crossing.gate`, `stacks.signal_box.track`, and a radio in each hideout.
- **People:** Odile Mercer (`npc.stacks.mercer`) runs the black market and is the region's trader. Carmen Ruiz sends out the boats, Old Tam keeps the lamps, and Emil Voss hides in a hut in the rail yard. Tobias Brandt and Magda Kowal of the [main story](main_story.md) live at the dock. Each has a node with `topics`.
- **Loot:** `content/loot/stacks/` as in Millrace, on top of the `loot.common` tables.

All numbers are first guesses that nobody has played.

## The jobs of the Ferrymen

Ten side jobs in `content/quests/stacks/jobs.json`, with their conversations in `content/dialogue/stacks/jobs.json` and their text in `content/text/stacks_jobs.csv`. All raise the reputation with the Ferrymen, which lowers the prices of the black market.

| From | Jobs, in the order they open |
| --- | --- |
| Old Tam | `beacon` (a lamp on the containers), then `harbour` (route power at the substation) |
| Carmen Ruiz | `manifest` (rail yard), then `fuel` and `silos`, then `foreman` |
| Odile Mercer | `doses`, then `samples` (campus). After the manifest also `cold` and `debt`. |

`debt` has more than one end: collect from Emil Voss, lie for him, or ask Mercer to let it go.
