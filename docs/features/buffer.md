# The Buffer

The fourth region: the strip that the Containment Authority burned and cleared inside its wall. Open ground, few infected, and machines that watch. The player arrives on the logging road from Coldwater in the west. Checkpoint 9 stands in the east.

![One layout of the region](buffer/region.jpg)

## Places

| Kind | Places |
| --- | --- |
| Crossings | `treeline` (from Coldwater, start), `checkpoint_9` (the wall) |
| Always there | `gavel_field` (boss), `relay_station`, `pump_station` (hideout), `last_house` (hideout), `post_kestrel`, `post_osprey`, `field_hospital`, `river_boom`, `culvert_camp` (deserters), `burnt_post` (neutral ground) |
| Always there, anywhere | `razed_street`, `motor_pool`, `fuel_dump`, `supply_drop`, `burn_pit`, `drone_shed`, `searchlight_row`, `turret_line`, `mine_belt`, `mine_road`, `trench_line`, `quarantine_pens`, `convoy_wreck` |

![The places from above](buffer/places.jpg)

The files are `content/locations/buffer/<place>.map`, the rules `content/regions/buffer.json`, the loot `content/loot/buffer/`. Mines, fuse boxes and posts are described in [military.md](military.md), the boss in [gavel.md](gavel.md).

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
| Sergeant Sorrel, deserter | `culvert_camp` | `job_tags`, then `job_drones` and `job_lights` |
| Pike, deserter, once a sapper | `culvert_camp` | `job_mines`, then `job_gavel` |
| Doyle, quartermaster and trader | `culvert_camp` | `job_manifest` |
| Dr. Okafor, medic of the Authority | `field_hospital` | `job_records`, then `job_samples` |
| Amsel, clerk of the Authority | `field_hospital` | `job_letters`, then `job_list` |

- None of them has a faction in the data, so they talk while the Authority is hostile.
- Jobs for the deserters cost standing with the Authority, and jobs for its people win it. All four of theirs together make its troops stop shooting on sight.
- `job_list` ends in one of two ways: `buffer.list_filed` or `buffer.list_read` is set.
- `buffer.gavel_dead` is set when Gavel dies, whether anybody asked for it or not. If it is dead before Pike asks, the job is done as soon as it is taken.

The files are `content/quests/buffer/jobs.json`, `content/dialogue/buffer/` and `buffer.json` in `content/npcs/` and `content/traders/`.

## Checks

`make unit FEATURE=buffer` deals 200 seeds. `make scenario FEATURE=buffer` walks from the start to the checkpoint in one of them, claims both hideouts, cuts a post's power and waits in Wren's room. A bot also takes and finishes all ten jobs.

The sandbox `buffer/region` opens the region without the menus.

## Known gaps

- There is no den here. The backlog asks for none.
- All numbers are first guesses that nobody has played.
