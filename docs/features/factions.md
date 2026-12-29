# Factions

What the Holdouts, the Ferrymen, the Containment Authority and the Choir think of the player, from -100 to 100. `Factions.current(tree)` is a world system, so it lives as long as the run and is saved with it.

| Call | Gives |
| --- | --- |
| `reputation(id)`, `change(id, amount)` | the number. IDs are in `content/factions/`, such as `faction.holdouts`. |
| `standing(id)`, `is_at_least(id, standing)` | the band: `hostile`, `cold`, `neutral`, `trusted`, `allied` |
| `price_factor(id)` | what to multiply with what the player pays |
| `is_hostile(id)` | whether its people attack on sight, and refuse to talk or trade |
| `Factions.of_team(team)` | the faction that uses a team name on its hurtboxes |

`Events.progress.reputation_changed` announces every change.

- **Rivals:** a gain with one faction costs a share of it with its rivals. A loss pleases nobody.
- **Harm:** anything in the group `human` whose hurtbox has a faction's team counts. An attack counts once an hour for each person, a killing always. Only the player's own hits count.
- **Jobs and doors** open through the conditions `reputation` and `standing`, see [quests.md](quests.md).

## Tuning

`content/tuning/factions.json`: the lowest reputation of each band, its price factor, and the cost of harm.

## Debug

`reputation` lists them all. `reputation holdouts 20` changes one.
