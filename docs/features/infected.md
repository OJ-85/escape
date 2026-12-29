# Infected

How the Pale sense, decide and move, plus the first two types: the Husk and the Sprinter.

## Parts

| Part | Job |
| --- | --- |
| `Infected` | The body: components, state, reactions to hits, saving |
| `InfectedPerception` | Who it sees, how sure it is, where the target last was |
| `InfectedBehaviour` | Decisions for each state. Types can extend it. |
| `InfectedMover` | Paths, avoidance, turning, knockback |
| `InfectedSystem` | One per world. Spawns infected, passes on noises, chooses simulation detail |
| `CombatBody` | Limbs, poise and knockback, shared with everyone who fights. `body` in the type picks the numbers. |
| `InfectedVisual` | The drawing, replaced by the rig named in `visual` |
| `InfectedSpawn` | Reacts to `spawn` markers on maps |

## States

| State | Leaves when |
| --- | --- |
| dormant | a loud noise, a hit, or nightfall |
| idle: wanders around its home | it hears or sees something, or the sun rises and it goes home to sleep |
| investigate: walks to the place and looks around | it is certain (chase) or finds nothing (idle) |
| chase | the target is in reach (attack), or lost for `memory_seconds` (investigate) |
| attack: wind-up, active, recover | it is over |
| stagger | `stagger_seconds` have passed |
| dead | the body is removed after `corpse_s` |

- **Sight** needs the same height level, a clear line, the cone and the range. The target's `LightSensor.exposure` shrinks the range in the dark. Certainty builds up over `notice_seconds`, slower at a distance.
- **Hearing** uses `NoiseEvent.loudness_at`, which ignores walls. Noises of the team `infected` are ignored.
- **Doors:** while it chases, it beats on a closed door or boards in its way until they break, then searches behind them. It gives up after `chase.patience_s` without seeing or hearing its prey. `InfectedBehaviour.barrier_on_way(place)` finds what is shut on a path. Hands do only `door.claw_share` of their damage to a door (`content/tuning/world.json`), so it holds one Husk for about 45 seconds and three for about 25.
- **Footsteps** play `sound_step` every `step_m` metres, and their ripples show the player what walks behind a wall.
- **Sunlight** slows it by `daylight_speed`, scaled by its own exposure, so dark interiors do not slow it.

## Adding a type

Add `content/enemies/<type>.json`. Only `id`, `name_key`, `scene`, `team` and `health` are required, and `scene` is usually `res://game/infected/infected.tscn`. Every field is described in `content/enemies/_schema/schema.json`.

If numbers are not enough, extend `InfectedBehaviour`, override what differs and name the script in `behaviour`. Its own numbers go in `params`. `types/sprinter/` is a short example. For a second attack, an ambush or a fighter from a distance, start from the bases in [infected_types.md](infected_types.md).

## Working with other features

- **Spawn:** `InfectedSystem.current(tree).spawn(id, position, level)`. A map passes its own save ID and whether the infected starts dormant.
- **Navigation:** regions need the `WALK` navigation layer of their level. Vaulting and climbing are not built here. Types meant to vault have the tag `vaults`.
- **Speed:** append a callable that returns a factor to `speed_modifiers`.
- **Hits:** it staggers and is knocked back by itself. Set `reacts_to_hits` to false to take over, then call `stagger(seconds)` and `knock_back(direction, metres)`. `DamageInfo.knockback` is read as metres, `stagger` as points against `poise`.
- **Leaving a target alone:** append a rule to `InfectedSystem.target_rules`.
- **Art:** name a scene in `visual`. Its root may have `show_state(state)`.
- **Events:** `Events.senses.player_noticed` and `player_lost`, and `Events.combat.attack_started`.

## Tuning

Numbers of a type are in its definition. Shared ones are in `content/tuning/infected.json`:

| Group | Meaning |
| --- | --- |
| `detail` | distances and step rates of the three levels of simulation detail |
| `think_seconds` | time between decisions at each detail |
| `sense` | the distance at which it feels a target without seeing it, suspicion, and how long it senses where a hidden target goes |
| `idle`, `dormant`, `investigate` | wandering, sleeping and searching |
| `move` | arrival distances, path updates, giving up when stuck, avoidance, knockback time |
| `poise_recovery_per_s`, `corpse_s` | stagger points lost per second, time a body stays |

## Performance

Beyond `full_m` an infected moves every few frames without avoidance. Beyond `reduced_m` it glides along its path twice a second. `test_infected_performance.gd` fails when 150 hunting infected with full behaviour need more than a 60 fps frame. In a cloud container without rendering, the median was about 3.5 ms.

## Debug

- `infected` counts them by state. `infected spawn husk 10`, `infected wake` and `infected kill` do what they say.
- `overlay infected` shows state, certainty and sight cone. Green is full detail, yellow reduced, grey minimal.
- Sandboxes: `infected/yard`, `infected/crowd` (150 husks) and `infected/lineup`.
