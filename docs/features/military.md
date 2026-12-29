# Military hazards

What the Containment Authority leaves in the ground and in the air of The Buffer. The machines themselves are in [humans.md](humans.md). Try them with `make run ARGS="--sandbox=buffer/minefield"` and `buffer/lights`.

## On a map

| Legend type | Keys |
| --- | --- |
| `mine` | `chance`: the share of runs that have this one, decided by the seed |
| `fuse_box` | none. It feeds every turret and searchlight of its location. |
| `post` | like `spawn`, plus `facing`: the middle of a machine's sweep in degrees, 0 to the right and 90 down |

## Rules

- **Mines are fair.** A mark appears on the display around every mine near the player. It depends only on the distance: not on light, weather or where the player looks. `MilitaryMineRules` holds the rule, and `tests/unit/military/` checks that somebody who sprints straight at a mine has half a second to react and still stops in time. If you make the player faster, that test tells you.
- **The nearest mine ticks,** faster the nearer it is.
- **Stepping on one** makes it click. A sprint in any direction gets clear of the blast. Staying hurts badly but does not kill somebody healthy.
- **Who sets them off:** the player, the infected, and people of other sides. The Authority knows where its mines lie, drones fly, and a jump goes over them. A shot or a bomb sets them off too, but not the blast of another mine.
- **Disarming** takes a while and gives scrap and chemicals.
- **A fuse box** cuts the power of its post until dawn, when crews repair it. Drones have batteries.
- **Patrols:** in the regions listed in the tuning, a drone flies past the player now and then, more often at night, while the Authority is hostile.
- **The line searchlight** (`enemy.line_searchlight`) reaches further and notices faster than the usual one. Walk behind its beam and wait behind a wall when it returns.

## For other features

- `MilitarySystem.current(tree)`: `is_live(location)`, `cut(location)`, `mines_disarmed`, and the signal `power_changed`. Saved as the section `military`.
- Quests and conversations have the conditions `post_dark` with `location`, and `mines_disarmed` with `min`.
- `MilitaryMine.create(save_id)` makes a mine without a map.

## Tuning

`content/tuning/military.json`: `mark` (when a mine shows and ticks), `mine`, `fuse_box` and `patrol`. All numbers are first guesses that nobody has played.

## Debug

`mine` buries one ahead of the player, and `patrol` sends a drone.
