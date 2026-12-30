# Balance and difficulty modes

What each difficulty should do to a whole run is written down as numbers. Three tools measure whether the game keeps to them.

| File | Holds |
| --- | --- |
| `content/balance/targets.json` | the bands for each mode, and which simulated player they are for |
| `content/balance/run.json` | what a run costs: days of work, harm by day, how much a home holds at night |
| `content/balance/nights.json` | six nights at home, and what the player usually has by then |
| `tools/sim/reports/` | a report for each pass of balancing, with the measurements behind it |

## The modes

| Mode | Player in the bands | What the bands ask for |
| --- | --- | --- |
| Story | careful | everybody gets out, nearly without a death |
| Standard | careful | almost everybody gets out before the strike, after three to eight deaths |
| Harsh | veteran | six to eleven deaths, and up to half of the runs end with the strike |
| One Life | veteran | one run in five to twenty-five gets out without a death |

The numbers of the modes are in `modes` of `content/tuning/progression.json`, see [progression.md](progression.md). One Life takes less damage than Standard, because nothing that Standard does for somebody who has died ever helps there.

## Measuring

```sh
tools/balance/run.sh                    # whole runs as numbers, 400 for each mode, in five seconds
tools/balance/run.sh --player=bot       # the same with another player from run.json
tools/balance/nights.sh --modes=harsh   # real nights in the real regions, a minute or more each
tools/playthrough/run.sh --mode=harsh   # Act 1 for real, up to half an hour
```

1. **`run.sh`** plays runs without a world. What the difficulty changes is read from the game itself: loot tables and the containers on the maps, the budget of the night, damage, the price of death, sleep and the deadline. What fights cost comes from `run.json`. It lists every number outside its band. `tests/unit/balance/` does the same in the unit tests.
2. **`nights.sh`** puts a defender with boards, medicine and weapons into a home and plays until dawn. While no wave is near, the clock runs ahead, and the player heals if the mode allows sleep. `tools/balance/fit.py <file>` turns the result into `holds` and `damage` for `run.json`.
3. The **[Act 1 bot](playthrough.md)** shows what a day costs, and whether a run gets stuck.

## When a band breaks

Change the numbers of the mode first, not the band. If the fights, the nights or the infected themselves have changed, `run.json` is out of date: play the nights again and fit it. `holds` is the pressure at which half of the homes fall, that is the points of the night times the damage of the mode, divided by `measured_at`.

## How far to trust it

- **No person has been measured.** The player `bot` fits the Act 1 bot, which never sneaks, climbs away or throws anything. `careful` and `veteran` are guesses at how much better people do: less harm by day, and a home in better order.
- Only Act 1 has been played by a bot from start to end. The days of work in later regions are an estimate from the stages of the main quests, a route and about half of the side jobs. Harm by day there follows what a sprint across the region costs, less the armour a player has by then.
- A night was measured three times for each mode. It mostly goes well or very badly, depending on whether the boards hold, so single nights prove nothing.
