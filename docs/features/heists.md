# Heists: steps that answer back

In the middle of every escape route the player takes something that somebody wants to keep, and then has to get away with it. A heist begins where the player stands, sends its waves from out of sight, and is won once the player is far enough away. Dying loses it, and the quest lets the player try again.

| Heist | What is taken, and where | Who comes |
| --- | --- | --- |
| `heist.river.gearbox` | the gearbox of an impounded launch, container port in The Stacks | infected, a drone, troopers |
| `heist.signal.valve` | the valve of the X-ray machine, Saint Anselm in Brennock | the whole hospital |
| `heist.under.sheet` | the last sheet of the survey, Company Row in Coldwater Valley | the Choir, and infected that it leads |
| `heist.air.instruments` | the instruments, drone shed in The Buffer | drones, then a patrol |
| `heist.paper.uniform` | the uniform, motor pool in The Buffer | an inspection, which a worn uniform fools |

## Adding one

1. An entry in `content/heists/<feature>.json`. `away_m` and `least_seconds` say when it is won, `carry_speed` slows the player for something heavy, and each of the `waves` names an enemy, a count, the second it comes and a message.
2. In the quest: the effect `heist_begin` where the thing is taken, then a stage with `"need": "any"` and two objectives, for `{"if": "heist", "heist": "…", "state": "won"}` and for `lost`. Give the item when it is won, and lead back to the taking when it is lost.

People of a wave with `"provoked": false` attack only if their side is against the player, so a disguise or a peace holds them back.

A save in the middle goes on where it was. `heist` lists all heists, `heist <name>` begins one here, and `heist won` or `heist lost` ends it.
