# Special infected

The types beyond the Husk and the Sprinter. Each has one signature attack, a warning before it, and something that beats it. How infected work in general is in [infected.md](infected.md).

| Type | Signature | Counter |
| --- | --- | --- |
| Crawler | Lies hidden and grabs whoever comes within `ambush_reach_m`. Its grip slows them to a crawl while it bites. | Light and an eye on the ground. A dodge breaks the grip, and so does staggering or killing it. |
| Lurker | Clings to the ceiling, unseen and out of reach, and drops on whoever walks below | Hold the torch on it for `grip_seconds`: it falls, stunned |
| Shrieker | Draws breath for `special_windup_s`, then screams. Every infected within 45 metres comes. Then it keeps away until it can scream again. | Kill or stagger it before the scream, or stay unseen |
| Bloater | Bursts into gas however it dies. Badly hurt and close to its prey, it bursts on purpose. | Kill it from afar, or wear a respirator |
| Spitter | Spits acid in an arc, ahead of a running target, or at a door or barricade in the way | Walls. Up close it can only bite. |

Try them: `make run ARGS="--sandbox=infected/types_yard"`, then `infected spawn crawler` in the console.

## Placing them on maps

`S spawn enemy=enemy.crawler state=dormant`. For those that lie in wait, dormant means hidden. They go back to the same place after a hunt.

- **Crawler:** beside or under a car, a grate, a bed.
- **Lurker:** only in dark rooms. Where the light is above `reveal_exposure`, everybody sees it hang there.

## Hazards

| Class | Does | Start one with |
| --- | --- | --- |
| `GasCloud` | Raises the Viral Load of everybody with that meter, unless they wear the respirator | `GasCloud.release(tree, position, level)`, with a size and a time if they differ from the usual |
| `AcidPool` | Hurts everybody but the infected, harms doors and barricades `structure_factor` times as much, and wears the weapon in the hand | `AcidPool.spill(tree, position, level)` |

Both start small and grow within a second, so there is time to step out. Walls and closed doors hold them back. For another hazard, extend `InfectedHazard` and override `_touch`. They last for seconds and are not saved.

## Building blocks

All in `game/infected/types/shared/`.

| Class | For |
| --- | --- |
| `InfectedTypeBehaviour` | A type with a second attack. Override `wants_special`, `_special_begins`, `_special_runs` and `_special_ends`. A stagger interrupts it at any time. |
| `InfectedAmbusher` | A type that lies in wait. The state dormant is the ambush. |
| `InfectedSkirmisher` | A type that fights from a distance and backs away while its special rests |
| `InfectedTypeRig`, `InfectedGrowth` | A rig from the art kit with growths that change its outline, until painted art exists |
| `InfectedAmbushRig` | The same for ambushers: shows nothing, or only a `hint`, until light falls on it |

## Tuning

Everything is in `content/enemies/<type>.json`. These `params` are shared by all types here:

| Param | Meaning |
| --- | --- |
| `special_windup_s`, `special_recover_s` | warning before the special, and the opening after it |
| `special_rest_s` | time before it can be used again |
| `call_min_s`, `call_max_s` | pause between two calls while it is calm |
| `reveal_exposure` | light that shows a hidden one |

The hazards are in `content/tuning/infected_types.json`: `hazard` (how often they touch, how they grow), `gas` and `acid`. What the spitter spits is `throwable.acid_glob`.

## Sound

A type has the sounds `sfx.infected.<type>_` with `call`, `notice`, `special`, `attack`, `hurt`, `death`, `step_1` and `step_2`. The recipes are in `tools/sfxgen/sounds_infected.py`. Calls and steps draw ripples, so a type can be told by ear before it is seen.
