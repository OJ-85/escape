# The river

`game/escape/river/` with maps in `content/routes/river/`. Numbers in `content/tuning/river.json`. Boats: [boat.md](boat.md).

## A trip

`RiverRun` is a world system. `start(course)` builds the maps of a course far away from every region, puts the player aboard and watches the trip. It ends in one of three ways, as a flag for quests and as `RiverEvents.bus().run_ended`:

| Course | Finished | Wrecked | Player died or was moved |
| --- | --- | --- | --- |
| `night`: narrows, bend, boom | `river.out` | `river.wrecked` | `river.wrecked` |
| `trial`: backwater, the hull takes no harm | `river.trialled` | | `river.trial_lost` |

Whoever is wrecked washes up where they set off, hurt and an hour later. Two of the packed cans of fuel sink with the boat (`ashore.fuel_lost`). A trip that was saved half way begins again at its start.

## The night

- **Storm:** one night in every three days, from the seed of the run (`RiverStorms`). Waves push the boat and fog and rain cover it: the engine is heard half as far. All lights are on. It is held through `WeatherSystem`, and in The Stacks it can be seen from dusk on.
- **Blackout:** the flag `river.blackout`. Every searchlight and turret of the course is dark, and three more patrol craft are out.
- **Paid boom:** the flag `river.boom_paid`, from Ruiz. The last map is dark and nobody puts out there, on any night. Upriver nothing changes. See [heists.md](heists.md).
- `RiverRun.has_cover()` is true on such a night. Both can happen together. `river.ran_storm` and `river.ran_dark` remember it for the ending.

- **The shore listens:** `RiverAlarm` fills in about six seconds at full ahead, and a little with every bump. Once full, every craft is told where the boat is, comes faster than the boat can go, and more put out ahead of it. Going slow or drifting calms it. So full ahead is for breaking away. The panel shows it as "Shore".
- **Wreckage** (`Flotsam`) drifts on the water, in other places every night. It costs hull like a bank does and is shoved aside. A marker `river_clear radius_m=` keeps the gap in the boom free of it.
- **The craft** begin at another place of their round every night.

`RiverPatrol` is a `HumanMachine` with a lamp and a gun. It follows its round, comes to look at engines, chases, and loses a boat behind barges and reeds. Everybody on the river counts as provoked, whatever the Authority thinks of the player.

A companion with the skill `repair` makes the hull a quarter stronger.

## The route

`route.river` takes six steps. All its content is in `river.json` files: route, quests, conversations, ending and text.

1. **Seat** (`quest.river.seat`): Brandt sells one to people the Ferrymen trust. He also calls in `main.owes_brandt`.
2. **Engine** (`quest.river.engine`): parts for Magda, then the bolts at the dock.
3. **Fuel:** four cans, packed at the board.
4. **Trial** (`quest.river.trial`): four buoys in the backwater.
5. **Darkness** (`quest.river.dark`, `quest.river.lights`): Tam tells when the next storm comes. Or Magda's timer goes on the boom winch in the Buffer, and it is dark every night from then on.
6. **The run** (`quest.river.finale`): board after dark. It fails when the boat is lost or the night is over without cover, and can be tried again with everything still packed.

Magda is aboard in every ending of this route. Companions come along to the pier and are saved.

## For stories

- Conditions `river_cover`, `river_storm` (`in_days`, 0 for tonight) and `river_night` (`was`: `storm` or `dark`, for the endings), effect `river_start` (`course`: `night` or `trial`).

## Maps

Compile with `python3 tools/mapc/mapc.py content/routes/river/*.map`. `tools/validate/check_river.py` checks that they are up to date and join. Their own markers:

| Marker | Meaning |
| --- | --- |
| `river_start` | where the boat begins, on the first map |
| `river_gate step=` | must be passed in order. With `radius_m` it is a buoy, without it a line across the river |
| `river_patrol craft= when=any\|blackout`, `river_stop craft= step=` | a patrol craft and its round |
| `river_line text=` | what Magda says there |

## Trying it

Sandboxes `river/storm`, `river/blackout`, `river/trial`. Console: `river night`, `river trial`, `river finish`, `river wreck`, `river blackout`, `river paid`, `river storm`.

## Balance

`tools/river/nightly.sh` sends two test pilots down the river: a careful one, and one at full ahead all the way. Both steer around what they see, a metre off the line. The careful one should arrive with 40 to 70 % of the hull on average, and the other should usually lose the boat. Measured over four nights of each kind:

| Night | Careful, hull left | Full ahead |
| --- | --- | --- |
| Storm | 82, 24, 71, 66 % | lost 4 of 4 |
| Blackout | 86, 75, 58, 42 % | lost 4 of 4 |

No person has played it.
