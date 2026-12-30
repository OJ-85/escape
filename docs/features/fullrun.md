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
