# Human enemies

People who fight the player, the infected and each other. Try them with `make run ARGS="--sandbox=humans/yard"`, then `human spawn scavenger_gunman 2` in the console.

| Type | Side | Fights |
| --- | --- | --- |
| `enemy.scavenger` | scavengers | with a club, and sometimes blocks |
| `enemy.scavenger_gunman` | scavengers | with a pistol, at a distance |
| `enemy.fca_trooper` | Containment Authority | in armour, with a carbine, from cover and in squads. Carries a torch. |
| `enemy.choir_acolyte` | the Choir | with a knife, and calls every infected in earshot. Infected leave the Choir alone. |
| `enemy.fca_turret` | Containment Authority | stands still, sweeps, and fires bursts at what it finds |
| `enemy.fca_searchlight` | Containment Authority | unarmed. Sees only what its beam lights, and calls the others. |
| `enemy.fca_drone` | Containment Authority | unarmed. Flies a route with a spotlight, follows who it finds and calls the others. It neither sees nor follows anybody under a roof. |

On a map: `S spawn enemy=enemy.scavenger`, like infected. A patrol walks or flies past the nearest `marker` tiles that share a `patrol` word, in the order of their `step`: `1 marker id=gate_1 patrol=gate step=1`.

## Where they are

| Region | On the maps | On the road, see [encounters.md](encounters.md) |
| --- | --- | --- |
| Millrace | scavengers in the storage yard, at a yard sale and at a pile-up, a trooper at the sweep post | a patrol, looters |
| Brennock | scavengers in the boxing gym, the department store and three scenes, a patrol inside City Hall | a card game, a fight over a supply drop |
| The Stacks | scavengers in the scrapyard, camped in the warehouse office, under the awning, at the sleeping car and in the container lane; two troopers count goods inside the customs house | a gang at a forklift, troopers who burn goods |
| Coldwater | acolytes in five scenes, a patrol north of the quarry pit, scavengers at the campground | the Choir at a fire, soldiers against the Choir |
| The Buffer | troopers and machines at the posts | troopers against a horde, scavengers at the wire |

- **Keep people with guns away from the roads.** A patrol on Garnet Square and one at the road through the quarry killed somebody who sprinted past by day in 3 of 40 runs. Behind walls or a pit they cost nothing. `RegionRunTest` measures it.
- Acolytes on a map leave the player alone until the Choir is hostile, or one of them is harmed.
- `tools/validate/check_humans.py` fails when a region loses its people.

## Parts

| Part | Job |
| --- | --- |
| `HumanUnit` | Anything that fights on a human side: definition, health, side, saving |
| `Human` | One person: state, reactions to hits, steps |
| `HumanMachine` | What drone, turret and searchlight share: lamp, alert, power, reports |
| `HumanSentry`, `HumanDrone` | The machines that stand, and the one that flies |
| `HumanMachineLook` | Draws the machines. The eye and the lamp turn amber when suspicious and red when certain. |
| `HumanBrain` | Decisions |
| `HumanSenses` | Who it sees, how sure it is, where the target last was |
| `HumanMover` | Paths, doors, walking one way while facing another |
| `HumanGunplay` | Where somebody with a gun goes: cover, corner, flank |
| `HumanTactics` | Finds cover and ways around, with rays and paths |
| `HumanSquad` | Those who fight one target together, what they know and who goes around |
| `HumanTorch` | Goes on by itself in the dark |
| `HumanMorale` | Surrender and flight |
| `HumanChant` | The Choir's call |
| `HumanDrops` | What they leave behind |
| `HumanVoices` | Shouts as subtitles, so that the player knows of a flank or a reload |
| `HumanGun` | Aim, bursts and reloading, on top of `WeaponShooter` |
| `HumanRig` | The player's rig in other clothes |
| `HumanSystem` | One per world: spawns them and knows who fights whom |

A `spawn` marker with `unless=<flag>` stands empty once the story has set that flag.

## Rules

- **Sides:** `foes` in the tuning file lists whom each side fights. A side that belongs to a faction attacks the player only while that faction is hostile, or after the player harmed one of them. Scavengers belong to no faction and always attack.
- **People with a story** (`Npc`) take no part. Nobody here attacks them, although infected do.
- **Sight** uses the player's visibility score, so darkness, crouching and weather hide the player as the display says. Being noticed takes `notice_seconds`; somebody suspicious stops and stares first, then comes to look.
- **Hearing:** steps of the player, and anything louder than `sense.loud_m`, such as a shot.
- **Sleepers:** nobody attacks dormant infected.
- **Shots** come after `aim_seconds` of steady aim. Breaking the line of sight or staggering the shooter starts the aim anew.
- **The call:** `call_seconds` after noticing a foe, a person shouts or uses the radio, and everybody of their side within `call_m` joins the fight. Killing or staggering them first prevents or delays it. Infected hear the shout too.
- **Cover** is what stops shots, so walls and not low things. Troopers hide, reload there, and step out to shoot.
- **Flanking:** once a squad has two gunners, the one nearest to the target holds it from the front and shoots at the place where it hid. Up to half of the others go around, out of its sight where they can, until they see it from the side.
- **Giving up:** below `break_share` of its health somebody has had enough, sooner when it is the last of its squad. Near the player it may surrender. Otherwise, and from infected, it runs until it is out of sight and gone for good.
- **Mercy:** whoever surrenders drops the weapon and kneels. Holding `interact` lets them go, which their faction likes. Killing them costs reputation as always.
- **The call of the Choir** takes a few seconds in which the acolyte stands still. A stagger ends it before anybody hears.
- **Machines** work only while `is_powered`, which a generator or a fuse box may switch off. Infected do not attack them.
- **Lamps** are real lights: they raise the player's visibility, and so what everybody else sees.
- **Doors:** people open closed doors. Locked ones stop them.

## Adding a type

Add it to `content/enemies/humans/` with the tag `human` and the scene `res://game/humans/human.tscn`. The common fields are those of every enemy, see [infected.md](infected.md). The `params` are:

| Param | Meaning |
| --- | --- |
| `look`, `holds` | the clothes, pictures named `sprite.people.<look>_<part>`, and the picture in the hand |
| `voice` | whose lines it speaks |
| `moveset`, `damage_type`, `strike_range_m`, `strike_rest_s`, `block_chance` | hand to hand. Movesets are in the tuning file. |
| `gun` | `weapon` names a gun of the player, and every other field replaces one of its numbers |
| `burst`, `burst_rest_s`, `aim_seconds`, `spread_scale` | how it shoots |
| `near_m`, `far_m`, `takes_cover` | the distance it keeps, and whether it hides between bursts |
| `call_seconds`, `call_m` | the call for the others |
| `break_share`, `surrender_chance` | when it gives up, and the chance that it surrenders to the player instead of running |
| `drops` | `item`, `chance`, `min`, `max`. What is `held` falls at a surrender, the rest at death. |
| `chant_rest_s` | time between two calls to the infected. 0 for everybody but the Choir. |
| `lamp`, `needs_lamp` | the light of a machine, and whether it sees only inside it |
| `sweep_degrees`, `sweep_dps` | how far and how fast it looks around |
| `resistance` | factor on the damage it takes, by damage type |
| `torch`, `weight` | carries a torch, and how hard it is to push |

## For other features

- **Spawn:** `HumanSystem.current(tree).spawn(id, position, level)`.
- **Who is whose foe:** `HumanSystem.is_foe(unit, entity)`.
- **To be left alone:** append a rule to `HumanSystem.player_rules`. It gets the unit and returns false when that one should not take the player for an enemy. It does not hold back a unit that the player harmed.
- **Events:** `Events.senses.player_noticed` and `player_lost`, `Events.combat.attack_started`.

`content/tuning/humans.json` holds what all types share.
