# Regions

A region is laid out at the start of a run from its rules and the seed: hand-built locations on a grid of blocks and roads. The same seed always gives the same region.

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

## How it works

| Class | Role |
| --- | --- |
| `RegionDef` | The rules from the file, and the sizes that follow from them. `RegionDef.find(id)` |
| `RegionGenerator` | `generate(def, seed)` gives a `RegionPlan` |
| `RegionPlan` | Which location stands where. Saved with the run. |
| `RegionFill` | The ground between them, cell by cell. Follows from the plan and the seed. |
| `RegionGround` | Turns the ground into a `MapLocation`, with walkable area and collision |
| `RegionBuilder` | Puts the ground and the locations into the world |
| `RegionCheck` | Lists what is wrong with a layout |
| `RegionPlaceInfo` | Size, exits and walls of a location, read from its compiled map |

- **Streaming** is that of the [world feature](world.md). A region is only data until `WorldStreamer` builds the chunks near the player, which includes the ground.
- **Nothing is cut off:** everything that stands in the way keeps a free cell on every side, and fences keep a gap on every side.
- **Paths** cross the seam between the ground and a location because the engine joins sides that touch.

## Checks

- `tools/validate/check_worldgen.py`: markers, rules, sizes, crossings that lead back, overlaps.
- `tests/unit/worldgen/`: 200 seeds of the test region, each with every location reachable on foot. All shipped regions with 20 seeds.
- `tests/scenario/worldgen/`: load time, and real paths from the start to every exit.

## Sandbox

`worldgen/region` is the test region. Change `run_seed` for another layout.
