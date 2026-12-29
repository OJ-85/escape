# Map blueprints

A location is one text file, `content/locations/<region>/<name>.map`. It can be written, compared and reviewed without an editor. Run `python3 tools/mapc/mapc.py` to check it and compile it to a scene, and commit both files.

```text
@location location.millrace.gas_station
@name millrace.gas_station.name
@size 12 7
@tags shop fuel

@legend
C container kind=shelf loot=loot.millrace.shop
S spawn enemy=enemy.husk state=dormant
L light colour=#ffd9a0 radius_m=5
^ link to=roof kind=ladder

@level street
############
#..C..C...#.
#.........+.
#..S...L..#.
#^........#.
####=######.
......E.....

@level roof
____________
_..........,
_..........,
_..........,
_^.........,
____________
,,,,,,,,,,,,
```

## Structure

- `@location` is the ID, `@size` the width and height in cells. One character is one cell of 1 by 1 metre.
- `@name` is a text key and `@tags` are optional words for the region generator.
- `@legend` gives meaning to letters for this file. It adds to the base legend below and may not change it.
- Each `@level` (`below`, `street`, `roof`) is a grid of exactly the stated size. A missing level is empty.
- Lines that start with `//` outside a grid are comments. Files are UTF-8 with no tabs.

## Base legend

| Character | Meaning | Physics |
| --- | --- | --- |
| `.` | floor | - |
| `,` | nothing on this level. Not allowed beside floor below ground. | - on the street, `GAP` on the roof |
| `#` | wall | `SOLID` |
| `=` | window | `LOW`, can be smashed |
| `+` | door, in a wall with a way through | `SOLID` while closed |
| `_` | roof edge or low wall | `LOW` |
| `%` | low obstacle | `LOW` |
| `~` | tall growth | `VEIL` |
| `E` | exit to the road network. At least one on the street. | - |

## Legend entries

`<character> <type> [key=value ...]`. Values have no spaces. Floor is placed under every marker unless `floor=none` is given. A marker or prop beside a `tile` cell takes that floor over, looking at its four sides first and then the corners, so furniture does not cut a hole in a wooden floor.

| Type | Keys |
| --- | --- |
| `container` | `kind`, `loot` |
| `spawn` | `enemy` or `npc`, `state`, `chance` |
| `light` | `colour`, `radius_m`, `uv`, `powered`, `flicker`: 0 for steady to 1 |
| `room` | `size=<width>x<height>` in cells from this cell to the right and down, `daylight`: the share of outside light from 0 to 1, `sound`: how it echoes, one of `interior`, `sewer`, `mine`, `interior` if left out. Makes the area dark and echoing. Do not overlap two. |
| `rest` | a bed. Only the first playable map has a scene for it, until B6. |
| `link` | `to` (level), `kind`: `ladder`, `pipe`, `ledge`, `stairs`, `hatch`, `zipline`. The same cell on the other level needs a link back, except for a zipline. One character can stand for both ends. |
| `link` with `kind=zipline` | also `line`: a word that names the cable. It leads to the one `anchor` with that `line` on the level `to`, which may be the same level but not a higher one. |
| `anchor` | `line`. Where a zipline ends. |
| `door` | `lock`, `key`: the ID of the item that opens it. A `lock=simple` also gives way to a lockpick. |
| `tile` | `asset`, `physics`: a category name in lower case |
| `prop` | `asset`, `physics`, `angle` in degrees |
| `workbench` | `tier`: 1 to 4, 1 if left out |
| `stove` | a place to cook |
| `escape_board` | where the escape routes are planned. Put it against a wall of a hideout. |
| `hideout`, `den` | markers for those features |
| `marker` | `id`, and any other keys. For quests and scripts. |

Features read markers they know and ignore the rest, so a new type does not break the compiler. To place a scene at every marker of a type, register it in the `map_markers` slot. See [world.md](../features/world.md).

## Compiled output

- One node per level in the world, with collision, occluders and navigation on that level's layers.
- Everything placed gets the save ID `<location>.<level>.<x>_<y>`, so moving a thing between releases gives it a new identity.
- `mapc` adds `vault` markers by itself: one along each straight run of `LOW` cells, one cell thick, with open floor on both sides. `axis` is the direction of the vault, and `way` joins the walkable areas. Windows are left out.
- A place counts as reachable when the player gets there on foot, by a link, over one `LOW` cell or over a roof gap of up to 4 cells. Maps for later unlocks need another way in.
- The validator checks sizes, unknown characters, reachability of every marker from an exit, matching links and known IDs.
