# Playthrough

A bot that plays Act 1 in the real region, from a new game across the bridge into Brennock: it walks through the town, talks, searches, fights, boards up its home, sleeps, dies and tries again. It finds what the tests of single features cannot, such as a door nobody can open or a day nobody can survive.

```bash
tools/playthrough/run.sh --seed=1        # one run, about five minutes
tools/playthrough/nightly.sh 1 2 3       # several at once, with nothing hurting the bot; the nightly check runs this
tools/playthrough/run.sh --mode=harsh    # another difficulty
tools/playthrough/run.sh --unhurt=yes    # nothing hurts the bot, to look for dead ends only
```

Each run prints what the bot does and what hurts it, and ends with `PASSED`, or with `FAILED` and the reason. `build/playthrough/seed_<n>.csv` has one row for each day, for balancing: kills, bites, damage, healing, deaths, searches, crafting, waves, boards lost, and health, Viral Load, medicine and wood at dusk.

| File | Does |
| --- | --- |
| `playthrough_act1.gd` | the steps of the act, in order. A step is tried six times before it counts as impossible. |
| `playthrough_town.gd` | homes, nights, places, dens and people |
| `den_route.gd` | a way through a den past its sleepers, for any layout |
| `playthrough_bot.gd` | walks, fights, heals, searches and talks, on top of the [test bot](bot.md) |
| `playthrough_streets.gd` | finds the way around things that are not part of the navigation |
| `playthrough_deaths.gd` | remembers where it died, and which backpack is not worth fetching |
| `playthrough_log.gd` | the log and the rows of the table |

## State on 2026-12-30

On Standard, seeds 1 and 3 reach the ending on days 9 and 10, after 2 and 3 deaths. Each day the bot searches up to three places for medicine and wood, boards doors and windows, takes suppressants, and rests when hurt. Without these habits it does not finish: the night no longer spares a player with a high Viral Load. On Harsh with `--skill=0.9` it finishes some runs and gives up in others, most often at the den below the clinic: seeds 3 and 4 passed on days 9 and 7, seed 1 failed. Read the deaths as a warning about difficulty, not as proof: see below. `--unhurt=yes` looks for dead ends only.

## What it does not show

- It knows the map and the story, but is a mediocre fighter: `--skill=0.6` is its chance to block a blow it sees coming. It never sneaks except in the clinic, never climbs to get away and never throws anything. A person who does these has an easier time.
- It mends a worn weapon wherever it stands, if it carries the materials. A person has to walk to the workbench.
- It plays Standard unless `--mode=harsh` or another mode is given.
- For speed it senses with fewer rays and builds navigation in step with the game.
