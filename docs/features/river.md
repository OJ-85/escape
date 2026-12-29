# The river

`game/escape/river/` with maps in `content/routes/river/`. Numbers in `content/tuning/river.json`. Boats: [boat.md](boat.md).

## A trip

`RiverRun` is a world system. `start(course)` builds the maps of a course far away from every region, puts the player aboard and watches the trip. It ends in one of three ways, as a flag for quests and as `RiverEvents.bus().run_ended`:

| Course | Finished | Wrecked | Player died or was moved |
| --- | --- | --- | --- |
| `night`: narrows, bend, boom | `river.out` | `river.wrecked` | `river.wrecked` |
| `trial`: backwater, the hull takes no harm | `river.trialled` | | `river.trial_lost` |

Whoever is wrecked washes up where they set off, hurt and an hour later. A trip that was saved half way begins again at its start.

## The night

- **Storm:** one night in every three days, from the seed of the run (`RiverStorms`). Waves push the boat and fog and rain cover it: the engine is heard half as far. All lights are on. It is held through `WeatherSystem`, and in The Stacks it can be seen from dusk on.
- **Blackout:** the flag `river.blackout`. Every searchlight and turret of the course is dark, and three more patrol craft are out.
- `RiverRun.has_cover()` is true on such a night. Both can happen together. `river.ran_storm` and `river.ran_dark` remember it for the ending.

`RiverPatrol` is a `HumanMachine` with a lamp and a gun. It follows its round, comes to look at engines, chases, and loses a boat behind barges and reeds. Everybody on the river counts as provoked, whatever the Authority thinks of the player.

A companion with the skill `repair` makes the hull a quarter stronger.

## For stories

- Conditions `river_cover` and `river_storm` (`in_days`, 0 for tonight), effect `river_start` (`course`: `night` or `trial`).

## Maps

Compile with `python3 tools/mapc/mapc.py content/routes/river/*.map`. `tools/validate/check_river.py` checks that they are up to date and join. Their own markers:

| Marker | Meaning |
| --- | --- |
| `river_start` | where the boat begins, on the first map |
| `river_gate step=` | must be passed in order. With `radius_m` it is a buoy, without it a line across the river |
| `river_patrol craft= when=any\|blackout`, `river_stop craft= step=` | a patrol craft and its round |
| `river_line text=` | what Magda says there |

## Trying it

Sandboxes `river/storm`, `river/blackout`, `river/trial`. Console: `river night`, `river trial`, `river finish`, `river wreck`, `river blackout`, `river storm`.

No person has played it. The numbers are first guesses that a bot gets through.
