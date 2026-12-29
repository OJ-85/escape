# Playthrough

A bot that plays Act 1 in the real region, from a new game to the open bridge: it walks through the town, talks, searches, fights, boards up its home, sleeps, dies and tries again. It finds what the tests of single features cannot, such as a door nobody can open or a day nobody can survive.

```bash
tools/playthrough/run.sh --seed=1        # one run, about five minutes
tools/playthrough/nightly.sh 1 2 3       # several at once, with nothing hurting the bot; the nightly check runs this
tools/playthrough/run.sh --unhurt=yes    # nothing hurts the bot, to look for dead ends only
```

Each run prints what the bot does and what hurts it, and ends with `PASSED`, or with `FAILED` and the reason. `build/playthrough/seed_<n>.csv` has one row for each day, for balancing: kills, bites, damage, healing, deaths, searches, crafting, waves, boards lost, and health, Viral Load, medicine and wood at dusk.

| File | Does |
| --- | --- |
| `playthrough_act1.gd` | the steps of the act, in order. A step is tried six times before it counts as impossible. |
| `playthrough_town.gd` | homes, nights, places, dens and people |
| `playthrough_bot.gd` | walks, fights, heals, searches and talks, on top of the [test bot](bot.md) |
| `playthrough_log.gd` | the log and the rows of the table |

## State on 2026-12-29

With `--unhurt=yes` seeds 1, 2 and 7 play the whole act to its ending, on day 6. With damage on, seed 4 reached the ending on day 9 after four deaths or so. Others die often, mostly at night at home and to the Den Mother, and run out of medicine. In one run the bot could not leave the firehouse for two days, and the reason is not known: it did not happen again. Read the deaths as a warning about difficulty, not as proof: see below.

## What it does not show

- It knows the map and the story, but is a mediocre fighter: `--skill=0.6` is its chance to block a blow it sees coming. It never sneaks except in the clinic, never climbs to get away and never throws anything. A person who does these has an easier time.
- It mends a worn weapon wherever it stands, if it carries the materials. A person has to walk to the workbench.
- It uses the first difficulty of the menu and the deadline as it comes.
- For speed it senses with fewer rays and builds navigation in step with the game.
