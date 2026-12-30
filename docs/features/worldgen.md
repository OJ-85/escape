# Regions

A region is laid out at the start of a run from its rules and the seed: hand-built locations on a drawn ground plan, or on a grid of blocks and roads. The same seed always gives the same region.

## Making a region

1. Build its locations as [map blueprints](../contracts/map_blueprints.md).
2. Write `content/regions/<name>.json`. Every field is described in `content/regions/_schema/schema.json`, and `content/regions/_sandbox/town.json` is a complete example.
3. Run `make validate` and `make unit FEATURE=worldgen`. They check the file and lay the region out with many seeds.

### What a location needs

| Marker | Where |
| --- | --- |
| `E`, an exit | Where a path should lead in. Best on the side that faces a road, with open ground up to the edge of the map. |
| `<letter> start` | In the location named in `start`: where a new run begins |
| `<letter> crossing id=<crossing ID>` | In the location of a crossing: where the player leaves and arrives |
| `<letter> den` | Marks a den. More infected roam around it. |

- A location takes one block, or several if it is larger than one. Larger ones swallow the roads in between.
- It is never turned, so give similar houses different doors.
- It can be used once in the whole game, because the save IDs of its doors and crates come from its ID.
- Its street level goes on outside its edge, so do not close it off with a wall unless that is meant.

### The rules

- **Landmarks** are always there. `zone` says in which part of the grid, and `apart` and `near` how many blocks away from another place. Neighbours are 1 apart.
- **Sites** are drawn from a pool, between `min` and `max` of them.
- **Crossings** stand at the edge of the region, across the outer road. Both regions list the crossing with the same ID.
- If something finds no room, the layout starts again, up to 60 times. A region that fails even once in 200 seeds has rules that are too tight.
- **Ground:** `roads.closed_share` leaves out roads between empty blocks. `yards` are the kinds of ground inside blocks. `per_hectare` counts things on 100 by 100 metres. An odd `road_cells` puts the line in the middle of the road.
- `origin_m` is where the region lies in the state. Regions share one coordinate system and may not overlap.

## Drawn ground plans

A grid makes every region look alike. With `drawn` in the region file, a region uses ground plans that somebody drew: roads that bend and end, water, woods, fences. `content/regions/_plans/<region>/<plan>.json` holds one, and `drawn.plans` lists those a run may use. Millrace is the example.

All points are metres from the north-west corner of the part that can be walked on. That part is `road_cells + blocks * (block_cells + road_cells)` metres wide.

| Field | Meaning |
| --- | --- |
| `roads` | `kind`, the points `at`, and `chance` for a road that only some runs have. The kinds, with width, ground, lamps and wrecks, are in `drawn.roads`. Corners are rounded unless `smooth` is false. |
| `water` | the points `at` and a `width`. Nobody can cross it, except where a road does. |
| `grounds` | a `shape` that is always one `yard`, by its `name` |
| `fences` | a straight line `at`, and the `share` that still stands |
| `spots` | places that may only stand here: the cell `anchor` of the place stands on one of the points `at`. Every crossing needs one, and so does a place with rails or a quay. |
| `lots` | the middles of building lots, for a dense town. Places without a spot then stand only there, in any order. Leave 5 m between two lots, and some lots more than a run needs. |
| `flips` | `"x"`, `"y"`: the plan may be mirrored that way. Leave out `x` when a crossing is in the east or west. |

- All other places find room along the roads, with an exit towards the road when possible. `near` and `apart` count blocks as before, which are now only a measure of distance.
- The region ends in a thicket of the yard `drawn.edge` instead of a wall. A road that leaves the region is closed by `road_ends`.
- `drawn.scenes` is a pool of small places that fill the land between the houses, as far from everything else as they can be.
- `drawn.conditions` are things that have happened to one part of the region, one per run: ground and things turn into others (`tiles`, `assets`), more lies about (`clutter`, `road_clutter`), scenes stand only there, and infected are drawn to it (`pull`). It never covers the start.
- A saved run keeps the name of its plan, its mirroring and its roads. **Never change a plan that players have saves in, or change the number of its roads:** add another plan, or raise `layout`.

Look at the whole of a region with `make golden FEATURE=<region>` or in its sandbox.

## How the ground looks

`RegionGroundLook` draws all open ground of a region with one material, also inside the places. Grounds meet along ragged edges, kerbs follow the road, and no patch of a texture repeats. A ground needs only one texture of 4 by 4 metres. Its ID has to be in `ground.rough` (it grew, so it may be turned) or `ground.built` (slabs, never turned) in `content/tuning/worldgen.json`. Ground that is in neither, such as floors, is drawn tile by tile.

In a drawn region the land reaches into the rim of every place (`RegionFill`, 1 to 10 m), so none looks like a square cut out of it. That holds for the ground that makes up most of the rim, if it is `rough`. It is only a picture: nothing moves, and nobody walks differently.

**Each region has ground of its own.** Region files and maps name the shared kinds, such as `tile.world.grass`. Where `tile.<region>.grass` exists, that is drawn instead, so adding a texture is all it takes. The textures are drawn in `tools/artgen/artgen/generators/ground_own.py`. The mild color tone of a region is under `post.regions` in `content/tuning/art.json`.

## What is left of what happened

`RegionTraces` lays the dead, dried blood, broken barricades and nests on a finished region: in the open, at doors, along walls and under windows. The scenes and how many a region gets are in `content/tuning/traces.json`. There are more around dens, and in the part of a region that a condition has struck. Traces lie flat, block nothing, and follow from the seed, so they are not saved. Places with a tag of `quiet.tags` get none, because people live there.

**Cost:** the ground covers the whole picture, and without a graphics card, as in some browsers, every texture the shader names is read for every pixel, also in a branch that is not taken. It names four pictures of ground and seven lookups of cells. With eight and thirteen, a frame in a browser took half as long again. Measure in a web build before adding one.

### Changing a region that players have saves in

Raise `layout` in the region file. A run with another number gets the new ground plan when it is opened, and `RegionMove` takes everything along: what was inside a place moves with it, the player and dropped things from a street go to the nearest place that still exists, notes on the paper map move with their place, and explored squares and roaming infected are forgotten. Keep `origin_m`, the IDs of locations and the cells of doors, crates and spawns, because the save finds them that way.

## Ways between the roofs

With `roofways` in the region file, neighbours are joined from roof to roof across the street: by a catwalk, by a catwalk with a piece missing that takes a jump, or by a pair of ziplines. Which ones there are follows from the seed, but every place that takes part can always be reached from every other one by roof. Leave `roofways` out and nothing changes.

- A place takes part when its roof has ports: `<letter> roof_port`, on two cells side by side at the edge of the map. It is the only floor that `mapc` allows at the edge of a roof. Give a place a port on each side, or it can only be joined on some.
- Every step from port to port has to be possible: no floor of the roof may be cut off, except by a jump, a vault or a zipline.
- Catwalks run over the road between two facing places, from port to port. Ports at the same height give a straight one.
- On a drawn ground plan two places are joined when a catwalk of at most `reach_m` can run between them without passing over a third one. They need at least 4 m between them. Scenes keep clear of every possible catwalk.
- A place without ports is left out and can cut others off, so a region like this needs few of those and few empty blocks. The generator tries again until all are joined.
- `RoofRunner` in `tests/scenario/worldgen/` takes the bot over the roofs. Try it by hand in the sandbox `worldgen/roofs`.

## Playing a region

Register the play scene with a higher order than the current one, and new runs start there:

```json
{"entries": [{"id": "play", "scene": "res://game/worldgen/region_play.tscn", "order": 20, "params": {"region": "region.millrace"}}]}
```

- `RegionPlay.current(tree)` has the `plan`, the `fill` and the `crowd` of the open region. It is null in sandboxes and other maps.
- `RegionService.current()` remembers the regions of the run. `open_crossing(id)` is for story gates: the crossing stays open from both sides. `travel(id)` takes the player across.
- `RegionService.current().has_place(id)` says whether a location is part of this run, also in regions that nobody has been to. Quests ask with the condition `place_stands`, and a running quest whose place is gone after a new layout is forgotten, so that it can be taken again.
- Travelling writes the autosave and opens it again on the other side. Things dropped in a region stay there.
- `Events.domain(&"regions") as RegionEvents` has `region_entered` and `crossing_opened`.

## Infected that roam

`population` in the region file says how many infected roam the streets, apart from those that locations place.

- **Far away** they are only numbers per block (`RegionPopulation`). They drift between blocks, prefer dens, and follow loud noises for a while. Every morning some of the dead are replaced.
- **Near the player** `RegionCrowd` puts them on open ground, outside the picture, and turns them back into numbers once they are far behind. By day only a share is outdoors, asleep.
- The night director adds its own infected and does not need to know about these.

### Packs

`population.packs` puts groups on the roads that are awake by day too. They make crossing a region a decision: whoever sprints is heard from afar and cut off, whoever walks or goes around is not.

| Field | Meaning |
| --- | --- |
| `count`, `apart_m`, `members` | how many, how far apart, and the fewest and most of each enemy |
| `on_the_way` | how many of them stand on the shortest ways from the start to the crossings. **This matters most:** one more costs a runner about 15 health by day. Millrace has none there by day and leaves them to `more_at_night`. |
| `hear_runner_m` | how far away they hear somebody sprint, by `day` and at `night` |
| `more_at_night`, `at_night`, `night_speed` | packs on the shortest ways, members of every pack, and speed that only the dark adds |

They are dealt anew every morning, never within 60 m of the start. A pack member that sees or hears a runner goes to where the runner will be and strikes on the run (`Infected.cuts_off_runners`). Against somebody who walks it fights like any other.

**How to tune:** `RegionRunTest.cost_of_running` in `tests/scenario/_harness/` sprints from the start to the farthest crossing without gear or fighting. Aim for 20 to 40 health by day, with nobody dead, and for most runs to be fatal at night, over 20 seeds or more. Millrace has 29 by day, and 87 at night with 15 of 20 dead. Coldwater Valley has 29 by day, where one run of 20 dies because its straight line leads through the infected at Tanner Field, and 85 at night with 14 of 20 dead. `tests/scenario/run_<region>/` keeps watch with three seeds.

## How it works

| Class | Role |
| --- | --- |
| `RegionDef` | The rules from the file, and the sizes that follow from them. `RegionDef.find(id)` |
| `RegionGenerator` | `generate(def, seed)` gives a `RegionPlan` |
| `RegionPlan` | Which location stands where. Saved with the run. |
| `RegionFill` | The ground between them, cell by cell. Follows from the plan and the seed. |
| `RegionGround` | Turns the ground into a `MapLocation`, with walkable area and collision |
| `RegionDrawing` | A drawn ground plan as one run uses it: lines, and what lies on each cell |
| `RegionSiting` | Finds room for places and scenes on a drawn ground plan |
| `RegionDrawnGround`, `RegionDrawnThings` | Fill the cells of a drawn region, and put things on them |
| `RegionGroundLook` | The material of the open ground |
| `RegionRoofways` | The ways between the roofs. Follows from the plan and the seed. |
| `RegionBuilder` | Puts the ground and the locations into the world |
| `RegionCheck` | Lists what is wrong with a layout |
| `RegionService`, `RegionPlay`, `RegionCrossing` | Regions in a run, see above |
| `RegionPopulation`, `RegionPacks`, `RegionCrowd` | The infected that roam, the packs on the roads, and both as characters |
| `RegionPlaceInfo` | Size, exits and walls of a location, read from its compiled map |

- **Streaming** is that of the [world feature](world.md). A region is only data until `WorldStreamer` builds the chunks near the player, which includes the ground.
- **`RegionStock`** loads the pictures, marker scenes and enemies of the region behind the loading screen and holds them until the region is left. Loading one of them during play costs 10 to 30 ms, which is a visible stop. Pictures named `sprite.<region>.*` are found by themselves.
- **`ShaderWarmup`** then draws every shader of the world once, because the driver builds a shader when it is first drawn. A new `.gdshader` for the world goes into its list; a unit test reminds you.
- **Nothing is cut off:** everything that stands in the way keeps a free cell on every side, and fences keep a gap on every side.
- **Paths** cross the seam between the ground and a location because the engine joins sides that touch.

## Tuning

`content/tuning/worldgen.json`

| Value | Meaning |
| --- | --- |
| `crossing.hold_seconds` | how long to hold `interact` |
| `population.step_minutes`, `move_share`, `stay_weight` | how often they drift, how many of them, and how much they like to stay |
| `population.lure_min_m`, `lure_per_metre`, `lure_kept` | which noises draw them, how strongly, and how much is left after each step |
| `population.refill_share` | share of the missing that returns each morning |
| `crowd.outdoors_by_day` | share that is outdoors in daylight |
| `crowd.appear_min_m`, `appear_max_m`, `vanish_m` | where they appear and vanish. Keep them inside the streaming distances in `world.json`. |
| `crowd.most` | the most roaming characters at once |

## Debug

`region new sandbox.town [seed]` starts a run in the test region, in a slot of its own. `region` describes the open region, `region visit <location>` goes to a place, `region open` opens its crossings and `region cross` uses the first one.

## Checks

- `tools/validate/check_worldgen.py`: markers, rules, sizes, crossings that lead back, overlaps.
- `tools/validate/check_region_plans.py`: kinds of road, yards and spots in the drawn ground plans.
- `tests/unit/worldgen/`: 200 seeds of the test region, each with every location reachable on foot. All shipped regions with 20 seeds.
- `tests/scenario/worldgen/`: load time, and real paths from the start to every exit, and a run that crosses to another region and back.

- `tests/scenario/walk_<region>/`: a bot walks from the start to every crossing, den door, person, hideout board and story marker, with three seeds per region. The base is `RegionWalkTest` in `tests/scenario/_harness/`. A new region adds a folder with a test of three lines.

## Sandbox

`worldgen/region` is the test region. Change `run_seed` for another layout.
