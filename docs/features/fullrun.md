# Full runs

A bot that plays the whole game, from the first morning to an escape by any of the five routes, through the real regions. It continues the [Act 1 bot](playthrough.md): it follows the main story, earns what its route needs, crafts, trades, sleeps, dies, walks back, and plays the finale.

```bash
tests/fullrun/run.sh --route=river --seed=2                 # by the rules, 20 to 60 minutes
tests/fullrun/run.sh --route=river --seed=2 --unhurt=yes    # nothing hurts the bot, to look for dead ends
tests/fullrun/run.sh --route=river --from=build/fullrun/river_2/stacks.save   # goes on from a checkpoint
tests/fullrun/run.sh --unhurt=yes --soak=35 --from=...      # wanders up and down the regions until day 35
tests/fullrun/all.sh                                        # every route on five seeds, without damage
```

A run prints what the bot does and ends with `PASSED`, or with `FAILED` and the reason. Any script error or engine warning fails it too. Each morning it notes the memory in use. Saves of every part lie in `build/fullrun/<route>_<seed>/`: `act1`, `brennock`, `stacks`, `coldwater`, `buffer` and `ready`, and a `-last` one of the newest step.

| File | Does |
| --- | --- |
| `full_run_main.gd` | the main story from Brennock to the Buffer, and the long session |
| `full_run_region.gd` | travel, homes, heists, searching for a list of things, workbench and escape board |
| `full_run_bot.gd` | guns, what to keep in the backpack, which weapon to hold |
| `full_run_trader.gd` | buys what is missing from the trader of a region |
| `full_run_route.gd`, `routes/` | the steps of each route and its finale |

Copy the working tree before starting many runs. A merge or an import while they play makes them worthless.

To play only the finale by the rules, start from the `ready` save of an unhurt run without `--unhurt`. Its bag holds just what the bot found on the way.

## What the runs showed, 2026-12-30

| | Result |
| --- | --- |
| Without damage, seed 1 | all five routes end in an escape, between day 10 and day 30 |
| By the rules on Standard, Act 1 | done in 9 of 11 runs, days 4 to 12. Both losses are to the Den Mother, and then to going back without medicine |
| By the rules, the main story of acts 2 and 3 | done in six runs, days 15 to 22 |
| By the rules, River finale from `ready` | escaped at the first try |
| A long session | 26 days of play in one process. Memory rises from 358 to about 440 MB in the first days and stays there. No orphan nodes |
| Saves of four older versions | 48 saves from five regions open, last a night, save and open again. Five of them stay as `tests/scenario/fullrun/` |
| Browser build | a save of day 15 and one of an older version of day 27 open and play |

Bugs of the game that the runs found, all fixed: a shut door beside a person or a switch could not be opened (bus terminal, substation), a night attack could end in a script error when its prey was gone, and two things that a route needs could run out for good (chemicals, and suppressant for the pilot). A trader now sells each of them.

## What no bot shows

- One run by the rules from the first morning to an escape. The bot reaches the finale by the rules, late and worn out, and nobody has seen it leave without help.
- Sneaking, takedowns, lures, parkour as a choice, companions in a fight, and traps. The bot walks upright and fights what comes.
- Whether any of it is fun, fair, readable or frightening.
- Touch controls, a controller, a real phone and a real graphics card.

## Open points by severity

- **Blocker, critical:** none known.
- **Minor:** the fuel that brings the mast to life burns up before nightfall if the generator runs all day. The panel says so, and more fuel fixes it.
- **Balance, needs a person:** someone who dies late in a run loses the bag and wakes at 75 health, and the bot often dies again on the way back. The siege of the mast without a gun is lost most nights.
