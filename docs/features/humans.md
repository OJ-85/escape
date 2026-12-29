# Human enemies

People who fight the player, the infected and each other. Try them with `make run ARGS="--sandbox=humans/yard"`, then `human spawn scavenger_gunman 2` in the console.

| Type | Side | Fights |
| --- | --- | --- |
| `enemy.scavenger` | scavengers | with a club, and sometimes blocks |
| `enemy.scavenger_gunman` | scavengers | with a pistol, at a distance |

On a map: `S spawn enemy=enemy.scavenger`, like infected.

## Parts

| Part | Job |
| --- | --- |
| `HumanUnit` | Anything that fights on a human side: definition, health, side, saving |
| `Human` | One person: state, reactions to hits, steps |
| `HumanBrain` | Decisions |
| `HumanSenses` | Who it sees, how sure it is, where the target last was |
| `HumanMover` | Paths, doors, walking one way while facing another |
| `HumanGun` | Aim, bursts and reloading, on top of `WeaponShooter` |
| `HumanRig`, `HumanGear` | The player's rig in other clothes, until item B15 paints them |
| `HumanSystem` | One per world: spawns them and knows who fights whom |

## Rules

- **Sides:** `foes` in the tuning file lists whom each side fights. A side that belongs to a faction attacks the player only while that faction is hostile, or after the player harmed one of them. Scavengers belong to no faction and always attack.
- **People with a story** (`Npc`) take no part. Nobody here attacks them, although infected do.
- **Sight** uses the player's visibility score, so darkness, crouching and weather hide the player as the display says. Being noticed takes `notice_seconds`; somebody suspicious stops and stares first, then comes to look.
- **Hearing:** steps of the player, and anything louder than `sense.loud_m`, such as a shot.
- **Sleepers:** nobody attacks dormant infected.
- **Shots** come after `aim_seconds` of steady aim. Breaking the line of sight or staggering the shooter starts the aim anew.
- **Doors:** people open closed doors. Locked ones stop them.

## Adding a type

Add it to `content/enemies/humans/` with the tag `human` and the scene `res://game/humans/human.tscn`. The common fields are those of every enemy, see [infected.md](infected.md). The `params` are:

| Param | Meaning |
| --- | --- |
| `gear`, `holds` | what `HumanGear` draws, and the picture in the hand |
| `voice` | whose lines it speaks |
| `moveset`, `damage_type`, `strike_range_m`, `strike_rest_s`, `block_chance` | hand to hand. Movesets are in the tuning file. |
| `gun` | `weapon` names a gun of the player, and every other field replaces one of its numbers |
| `burst`, `burst_rest_s`, `aim_seconds`, `spread_scale` | how it shoots |
| `near_m`, `far_m` | the distance it keeps |

## For other features

- **Spawn:** `HumanSystem.current(tree).spawn(id, position, level)`.
- **Who is whose foe:** `HumanSystem.is_foe(unit, entity)`.
- **Events:** `Events.senses.player_noticed` and `player_lost`, `Events.combat.attack_started`.

`content/tuning/humans.json` holds what all types share.
