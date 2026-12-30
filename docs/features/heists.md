# Heists: steps that answer back

In the middle of every escape route the player takes something that somebody wants to keep, and then has to get away with it. A heist begins where the player stands, sends its waves from out of sight, and is won once the player is far enough away. Dying loses it, and the quest lets the player try again.

| Heist | What is taken, and where | Who comes |
| --- | --- | --- |
| `heist.river.gearbox` | the gearbox of an impounded launch, container port in The Stacks | infected, a drone, troopers |
| `heist.signal.valve` | the valve of the X-ray machine, Saint Anselm in Brennock | the whole hospital |
| `heist.under.sheet` | the last sheet of the survey, Company Row in Coldwater Valley | the Choir, and infected that it leads |
| `heist.air.instruments` | the instruments, drone shed in The Buffer | drones, then a patrol |
| `heist.paper.uniform` | the uniform, motor pool in The Buffer | an inspection, which a worn uniform fools |

## Two places for each key item

A run has each key item in one of two places, see `places` in `quests.md`. `quest_place 1` in the console puts everything in the second one.

| Item | First place | Second place, cell |
| --- | --- | --- |
| Gearbox | the container port, The Stacks | the rail yard, The Stacks (50, 16) |
| Valve | Saint Anselm, Brennock | the clinic, Millrace (20, 8) |
| Survey sheet | Company Row, Coldwater Valley | Harker Chapel, Coldwater Valley (28, 15) |
| Rotor blade | the roof of Meridian Tower, Brennock | Fourth Street Parking, Brennock (32, 12) |
| Instruments | the drone shed, The Buffer | the relay station, The Buffer (7, 14) |
| Uniform | the motor pool, The Buffer | the field hospital, The Buffer (12, 26) |

The first places are markers of the maps, the second ones cells in the quest files. Whoever redraws one of these maps moves the cell along: it has to be free, on the street level and reachable from an exit. `tests/scenario/heists/test_other_places.gd` tells when it is not.

## Adding one

1. An entry in `content/heists/<feature>.json`. `away_m` and `least_seconds` say when it is won, `carry_speed` slows the player for something heavy, and each of the `waves` names an enemy, a count, the second it comes and a message.
2. In the quest: the effect `heist_begin` where the thing is taken, then a stage with `"need": "any"` and two objectives, for `{"if": "heist", "heist": "…", "state": "won"}` and for `lost`. Give the item when it is won, and lead back to the taking when it is lost.

People of a wave with `"provoked": false` attack only if their side is against the player, so a disguise or a peace holds them back.

A save in the middle goes on where it was. `heist` lists all heists, `heist <name>` begins one here, and `heist won` or `heist lost` ends it.

# One choice per route

Each route offers one choice in a conversation. It changes the last night and has its own picture in the ending.

| Route | Choice | Flag | Good | Bad |
| --- | --- | --- | --- | --- |
| River | Ruiz pays the crew of the boom, for one, two or three suppressants as the days go by | `river.boom_paid` | any night will do, and nobody is awake at the boom | upriver the lights are on and there is no storm to hide in |
| Air | leave the transponder of the drone running | `air.transponder` | drones do not notice the helicopter, and fewer come | the guns of the Line fire faster and closer |
| Signal | Tran sets off a siren across town | `signal.decoy` | a smaller siege | troopers come for the mast with the second reel |
| Under | run the old fan of the mine | `under.fan` | no bad air | the lamps last two thirds as long |
| Paper | Amsel has Lieutenant Drost moved | `paper.drost_moved` | nobody at the gate knows the face | the blood tent watches hands, so a vial needs a calm entrance |

The numbers are in the tuning of each route: `under.json` `fan`, `signal.json` `decoy`, `air.json` `flight.transponder`, `paper.json` `blood.warned_from`.

# Early leads

Side spots in `content/side/heists.json` put a way out on the board before the player has met anybody from the later regions.

| Route | Lead | First step |
| --- | --- | --- |
| River | the satchel at the river bridge, Millrace | the marked box at the freight tunnel, Brennock: fuel, and the Ferrymen think better of the player |
| Under | the surveyor's case at the water tower, Millrace | the mine rescue cabinet in the hospital, Brennock: a respirator and a filter |
| Air | the crew's log in Meridian Tower, Brennock | the rotor blade, on the roof above or at Fourth Street Parking |
| Signal | the main story of Millrace | the whole route is in Brennock |
| Paper | Emmett Sayre, Brennock | Sayre's price |
