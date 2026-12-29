# Paper map

A folded road map of the region the player is in. Roads and landmarks are printed on it, the rest appears where the player has been, and the player can write on it. Look at it with `make run ARGS="--sandbox=worldmap"` and press M.

## Playing

- **M** unfolds the map and pauses the game. A gamepad has no free button for it, so it is also a tab of the pause menu.
- Walking uncovers what is near. A roof uncovers much more, a cellar almost nothing.
- Landmarks have printed names from the start, and are underlined after a visit. Other places get a handwritten name after a visit. Overgrown roads are crossed out once seen.
- The places that the running quests lead to are circled in pencil, with a double line for the quest that is followed, and get their name. If the place is in another region, the crossing on the way there is circled. The circle is around the whole place, so the player still has to search it.
- Claimed hideouts have a house, and dens that were entered a warning sign, crossed out once cleared.
- Arrows show the crossings to other regions. A closed one says so once the player has been there.
- **Notes:** a mark (danger, supplies, locked, safe spot, look into it) and up to 28 letters. A gamepad can set marks but not type. Choosing a note again changes or removes it.
- Places without a region, such as the first playable map, have no map. M says so.

## Parts

| Class | Does |
| --- | --- |
| `WorldMapService` | The service `world_map`. Uncovers the map while the player walks, and saves all maps in the section `world_map`. |
| `WorldMapRecord` | What is known of one region: explored squares of 4 m, visited places and notes |
| `WorldMapLayer` | A world system that opens the screen on the `map` action |
| `WorldMapScreen`, `WorldMapNotePanel` | The unfolded map, and the panel to write a note |
| `WorldMapTab` | The tab in the pause menu |
| `WorldMapView` | A window onto the map that can be moved and zoomed. Draws names, notes and the player. |
| `WorldMapGoals` | Finds what to mark: goals of quests, homes and dens |
| `WorldMapSheet` | The paper, the printed roads and what has been explored |

## For other features

- **Uncover part of the map**, for example when an NPC tells of a place: `WorldMapService.current().record_of(RegionDef.find(id)).explore(cell, radius_cells)`, and `.visit(location_id)` to write its name.
- **Write a note for the player:** `add_note(cell, stamp, text)` on the same record. The text is what the player reads, so translate it first.
- Regions need nothing extra. The map follows from the `RegionPlan` and the walls of the locations.

## How it works

The sheet is drawn once in cells of the region, and then only moved and scaled. A shader lays the paper over it again wherever the player has not been, with a rough edge. Names and notes are drawn on top at a fixed size.

If a region changes size in an update, its explored squares are forgotten and the notes stay.

Tests of the first minutes after launch need a process of their own, see `tests/scenario/worldmap/test_fresh_start.gd`. In a shared one, an earlier test has already started everything.

## Tuning

`content/tuning/worldmap.json`: how far the player sees on each level, zoom, panning, and the limits for notes. Colours and fonts are in `game/worldmap/world_map_theme.tres`.

## Debug

`map` tells how much is explored, `map reveal` uncovers everything and `map clear` forgets all maps.
