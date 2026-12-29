# World and maps

Locations are text files. `mapc` checks and compiles them, and the game builds them in chunks around the player.

## Making a map

1. Write `content/locations/<region>/<name>.map`. The format is in [map_blueprints.md](../contracts/map_blueprints.md).
2. Run `python3 tools/mapc/mapc.py`. It writes `<name>.tscn` beside the map, or lists the mistakes with file and line. Commit both files.
3. Put the scene anywhere in a world, unrotated and unscaled.

`make validate` runs `mapc.py --check`, which fails when a map has a mistake or its scene is out of date. Only Python's standard library is needed.

### What is checked

- Size, characters, legend entries, and known keys and values.
- At least one exit, and every marker reachable from one. Doors count as open and links as usable. A container or window needs one reachable side.
- Doors sit in a wall with a way through. Links have a link back.
- `below` and `roof` are closed off: no floor at the edge of the map, and no floor beside `,` below ground.
- Counts, from `tools/mapc/limits.json`.
- IDs of enemies, characters, loot and items. An unknown ID is an error, but only a note while its content folder has no definitions, or in region folders that start with `_`.

A location can only be placed once, because save IDs come from its ID.

## At run time

| Class | Role |
| --- | --- |
| `MapLocation` | Root of a compiled scene. Holds data only, so it is cheap. `markers(type)`, `bounds()`, `cell_to_world(cell)` |
| `MapPart` | The data of one chunk of 16 by 16 cells on one level |
| `MapChunk` | The nodes built from a part, under that level's container in `WorldRoot` |
| `WorldStreamer` | A `world_systems` node that loads and drops chunks. `load_now(position)` finishes at once, for loading screens |
| `MapMarker` | One placed thing: `type`, `props`, `cell`, `level`, `save_id` |

Building is cut into steps and stops for the frame when `stream.budget_ms` is spent. The chunk under the player is always finished at once. Only the player's level is shown, and from a roof also the street.

## Adding your own marker

Register a scene for a legend type in `content/extensions/map_markers/<feature>.json`:

```json
{"entries": [{"id": "spawn", "scene": "res://game/infected/spawn_point.tscn", "order": 10}]}
```

One is created at each marker of that type when its chunk loads. Its `LevelBody` and `Saveable` are filled in, then `map_setup(marker: MapMarker)` is called if it exists, all before it enters the tree. The things below are registered with order 0, so a higher order replaces them. A type nobody registered stays data: read it from `chunk.markers` on `chunk_loaded`, or from `MapLocation.markers(type)`.

| Type | Scene | Behaviour |
| --- | --- | --- |
| `door` | `MapDoor` | Opens, closes, locks, breaks. A locked door emits `unlock_requested`; call `door.unlock()` in the handler to let the actor in. |
| `window` | `MapWindow` | `LOW` frame. Smashed by hand or damage. Check `is_smashed` before climbing through. |
| `container` | `MapContainer` | A shell that emits `Events.items.container_opened`. `kind()` and `loot()`. Replaced by `LootContainer`, see [loot.md](loot.md). |
| `link` | `MapLink` | Moves the actor to the same place on the other level. Ziplines are left to traversal. |

`Events.domain(&"world_map") as WorldMapEvents` has `chunk_loaded`, `chunk_unloading`, `unlock_requested`, `door_broken`, `window_smashed` and `link_used`.

## Tiles

`wall` on a map shows `tile.<region>.wall` if that asset exists, otherwise `tile.world.wall`. The names are `floor`, `tunnel`, `roof`, `wall`, `edge`, `obstacle` and `growth`. A picture larger than a cell is cut into pieces and repeats over the location without seams. Containers use `sprite.world.container_<kind>`, or `sprite.world.container`.

## Finding a way

- Every level shares one navigation map. Query with `Layers.nav_bit(WALK, level)`.
- The walkable area keeps 12 to 14 units from walls, so it suits bodies of up to 12 units radius.
- Each level uses a different distance and seam. The engine joins edges that coincide, even across levels, and that breaks paths. Anything else that adds walkable areas must avoid coinciding edges too.
- A `NavigationLink2D` snaps to the nearest polygon of any level, so do not use one where levels overlap. No path crosses levels; go to a `link` marker and use it.
- Closed doors can be crossed at a cost, more when locked. Characters must open or break them.
- The engine updates the map on another thread. Headless tests run faster than real time, so wait as `tests/scenario/world/test_paths.gd` does.

## Tuning

`content/tuning/world.json`: `stream.*` (distances, time budget), `door.*` (health, path costs), `window.*`, `container.search_seconds`, `link.hold_seconds`. Noises are in `content/noise/world.json`.

## Debug

`chunks` shows what is loaded. `level <below|street|roof>` moves the player. Sandboxes: `world/corner_shop`, `world/pump_house` (three levels), `world/town_block` (streaming).

## Known gaps

- Loading a save into an open world leaves things alone that were first met after that save, such as a door. Building the world after `load_game`, as [saves.md](../contracts/saves.md) advises, avoids it.
- Closed doors cannot be locked by the player yet.
