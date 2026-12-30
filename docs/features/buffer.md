# The Buffer

The fourth region: the strip that the Containment Authority burned and cleared inside its wall. Open ground, few infected, and machines that watch. The player arrives on the logging road from Coldwater in the west. Checkpoint 9 stands in the east.

![One layout of the region](buffer/region.jpg)

## The ground

Three plans in `content/regions/_plans/buffer/`, each also mirrored north to south, so a run starts in one of six corners of the west side. How plans work is in [worldgen.md](worldgen.md).

| Plan | What it is like |
| --- | --- |
| `front` | two trench lines across the way, and a road loop over two bridges |
| `salient` | the impact range in the middle, a road around it, and a trench that bulges to the west |
| `causeway` | the road follows the river, and the side roads end at the wire |

- **The ditch:** a flooded anti-tank ditch runs from north to south, and the bridge of the main road is gone. So the straight way to Checkpoint 9 always ends at water. The ways over it are the track in the north, the track in the south, and in half of the runs a trail.
- **Trenches** are roads of mud with duckboards. No place stands on them, and a vehicle does not fit.
- **Conditions,** one in each run: `barrage` (fresh craters, few infected), `breach` (they came through the wire here, more infected), `washout` (mud and standing water).

## Places

| Kind | Places |
| --- | --- |
| Crossings | `treeline` (from Coldwater, start), `checkpoint_9` (the wall) |
| Always there | `gavel_field` (boss), `relay_station`, `pump_station` (hideout), `last_house` (hideout), `post_kestrel`, `field_hospital`, `river_boom`, `culvert_camp` (deserters), `burnt_post` (neutral ground), `trench_line`, `quarantine_pens`, `motor_pool`, `drone_shed` |
| Three or four of these | `post_osprey`, `razed_street`, `fuel_dump`, `supply_drop`, `burn_pit`, `searchlight_row`, `turret_line`, `mine_belt`, `mine_road`, `convoy_wreck` |
| 15 or 16 scenes of 46, and 2 of the condition | small maps tagged `scene`, one in three with a thing that is found nowhere else (`content/items/buffer_finds.json`) |

A job or a side story whose place is missing is not offered. It asks with the condition `place_stands`, see [quests.md](quests.md). A place that a route or the main story needs belongs in the second row.

![The places from above](buffer/places.jpg)

The files are `content/locations/buffer/<place>.map`, the rules `content/regions/buffer.json`, the loot `content/loot/buffer/`. Mines, fuse boxes and posts are described in [military.md](military.md), the boss in [gavel.md](gavel.md).

## Dens

Three places that every run has lead down into one: `quarantine_pens`, `trench_line` and `river_boom`. What each is like stands in [dens.md](dens.md). The region's boss, Gavel, stands in the open and has none.

## What other work can build on

- **Motor pool:** `buffer.motor_pool.uniform`, a locker in the workshop, for the Paper route.
- **Checkpoint 9:** `buffer.checkpoint.gate`, `buffer.checkpoint.blood_test`, `buffer.checkpoint.office`, where the Paper route stamps its sheet. The crossing `crossing.buffer_line` leads to `region.line`, which does not exist, so it stays shut. An escape route may use the marker instead.
- **Relay station:** `buffer.relay.radio`, `buffer.relay.beacon`, `buffer.relay.wren`. Wren's room has a door to the west that the troops on the road do not see.
- **Neutral ground:** `buffer.parley` in `burnt_post`. No post or trooper stands in `burnt_post`, `culvert_camp`, `field_hospital` or `treeline`, and a test keeps it that way.
- **River:** `buffer.river.jetty` and `buffer.river.winch` in `river_boom`, for an escape by water.
- **Radio sets** to Wren: `buffer.pump_station.radio` and `buffer.last_house.radio`.
- `crossing.coldwater_buffer` is shut until the story opens it. Coldwater must list it on its east side.

## People and jobs

| Who | Where | Jobs |
| --- | --- | --- |
| Sergeant Sorrel, deserter | `culvert_camp` | `job_tags` (needs the burn pit), then `job_drones` and `job_lights` |
| Pike, deserter, once a sapper | `culvert_camp` | `job_mines`, then `job_gavel` |
| Doyle, quartermaster and trader | `culvert_camp` | `job_manifest` (needs the lost convoy) |
| Dr. Okafor, medic of the Authority | `field_hospital` | `job_records`, then `job_samples` |
| Amsel, clerk of the Authority | `field_hospital` | `job_letters`, then `job_list` |

- None of them has a faction in the data, so they talk while the Authority is hostile.
- Jobs for the deserters cost standing with the Authority, and jobs for its people win it. All four of theirs together make its troops stop shooting on sight.
- `job_list` ends in one of two ways: `buffer.list_filed` or `buffer.list_read` is set.
- `buffer.gavel_dead` is set when Gavel dies, whether anybody asked for it or not. If it is dead before Pike asks, the job is done as soon as it is taken.

The files are `content/quests/buffer/jobs.json`, `content/dialogue/buffer/` and `buffer.json` in `content/npcs/` and `content/traders/`.

## Checks

`make unit FEATURE=buffer` deals 200 seeds, and checks that two runs share at most 65 % of their places. `make scenario FEATURE=buffer` walks from the start to the checkpoint in one of them, claims both hideouts, cuts a post's power and waits in Wren's room. A bot also takes and finishes all ten jobs.

`make scenario FEATURE=run_buffer` sprints from the start to the gate without gear. Over 20 seeds that costs 39 health by day and 93 at night, when 17 of 20 die. By day 3 of 20 die, all by rifle fire: the shortest way leads past the relay station or straight up to the gate. A person who sees the soldiers can go around.

The sandbox `buffer/region` opens the region without the menus.

## Known gaps

- All numbers are first guesses that nobody has played.
