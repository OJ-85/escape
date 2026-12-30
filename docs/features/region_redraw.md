# Redrawing a region

How Millrace was redrawn, for whoever does the next one. The fields are described in [worldgen.md](worldgen.md), and Millrace is the example for all of it.

## What a redrawn region has

| Goal | How it is checked |
| --- | --- |
| Ground plans of its own that no other region could have | look at the whole region |
| At most 65 % of the places shared between two runs, and a start that moves | `test_millrace_runs.gd` |
| One condition per run | the same test |
| 12 or more scenes in every run, and a find that exists nowhere else in one of three | the same test |
| A sprint to the farthest crossing costs 20 to 40 health by day and is usually fatal at night | `RegionRunTest`, over 20 seeds |
| Every place can be reached on foot | `tests/scenario/walk_<region>/` |

- **Brennock:** dense blocks with alleys, and its roofways, which need places with ports close together.
- **The Stacks:** one long quay with rail lines. The river is on the same side as in Millrace, so that it reads as one river.
- **Coldwater:** one winding road, trails and trees. Done, and the second example besides Millrace: it has twelve landmarks, so it needs a larger pool of scenes to stay under 65 %, and 8 by 8 blocks to find room for them.
- **The Buffer:** open ground cut by trenches and wire.

## In this order

1. **Two or three ground plans** in `content/regions/_plans/<region>/`. Draw the roads first, then the water, then `spots` for crossings and for everything that is larger than a house. Leave the pool of places alone and lower `sites.max`, so that a run shows about half of them.
2. **Raise `layout`** in the region file, in the pull request that brings the first plan. Runs that are under way then move to the new ground. Never change a plan after that, add another one.
3. **Scenes:** maps of 5 to 15 m with an exit on two sides. Each tells one thing that happened, without words where possible. Grass in a scene takes on the ground around it.
4. **Conditions:** three, with one or two scenes each that stand only there.
5. **Packs,** last, because the numbers depend on everything else. Start with those of Millrace and change `on_the_way` first. Measure on the newest main, because a change to the fights can double the numbers.

## What went wrong in Millrace

- A large place that stands on a road in one of the plans fails quietly: the generator tries again, and that plan hardly ever comes up. Count the tries per plan.
- Tests, pictures and quests that count on a place which is no longer always there. Search `content/`, `tests/` and `game/` for its ID. Give a picture a `seed` that has the place.
- A test that climbs everywhere has to go through several runs to see every place.
- Everything that looks for open ground may now end up in a field. Ask `RegionDrawing.has_road_at`.
- `tools/validate/check_senses.py` fails when the street pictures leave the approved brightness.

## Keep in each region

- The IDs and maps of all places, the cells of doors, crates and spawns, and `origin_m`. Saves find things that way.
- The locked doors (`door lock=simple`). `check_locks.py` wants six in each region.
- The shared ground IDs, such as `tile.world.grass`, in plans, maps, region files and conditions. Where a region has a texture of its own, that is drawn instead.
- **The Buffer:** `unless=buffer.list_aired` on one guard of Post Kestrel, and a free cell for the telephone in Wren's room (`content/side/strand.json`).
