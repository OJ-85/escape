# Special infected

The types beyond the Husk and the Sprinter. Each has one signature attack, a warning before it, and something that beats it. How infected work in general is in [infected.md](infected.md).

| Type | Signature | Counter |
| --- | --- | --- |
| Crawler | Lies hidden and grabs whoever comes within `ambush_reach_m`. Its grip slows them to a crawl while it bites. | Light and an eye on the ground. A dodge breaks the grip, and so does staggering or killing it. |
| Lurker | Clings to the ceiling, unseen and out of reach, and drops on whoever walks below | Hold the torch on it for `grip_seconds`: it falls, stunned |
| Shrieker | Draws breath for `special_windup_s`, then screams. Every infected within 45 metres comes. Then it keeps away until it can scream again. Rings close in on it during the breath and race outwards during the scream (`ScreamMark`). | Kill or stagger it before the scream, or stay unseen |
| Bloater | Bursts into gas however it dies. Badly hurt and close to its prey, it swells, throbbing faster and faster, and bursts on purpose. | Kill it from afar, or wear a respirator |
| Spitter | Spits acid in an arc, ahead of a running target, or at a door or barricade in the way | Walls. Up close it can only bite. After `burn_enough` damage by acid it comes closer for `close_in_seconds`. |
| Brute | Charges in a straight line and breaks doors, barricades and weak walls in its way. It steps back into line with a door first. A strip on the ground shows the way it will take (`ChargeMark`); it goes red for the last `special_aim_fixed_s`, when the direction no longer changes | Bait it into a solid wall or a car: it is stunned and takes `stunned_factor` times the damage. Fire gets past its armour. |

Try them: `make run ARGS="--sandbox=infected/types_yard"`, then `infected spawn crawler` in the console.

## Placing them on maps

`S spawn enemy=enemy.crawler state=dormant`. For those that lie in wait, dormant means hidden. They go back to the same place after a hunt.

- **Crawler:** beside or under a car, a grate, a bed.
- **Lurker:** only in dark rooms. Where the light is above `reveal_exposure`, everybody sees it hang there.

- **Brute:** give it room to run. `W weak_wall floor=none`, in a row of wall cells, makes a cracked piece of wall that only a blow of `weak_wall.weakest_blow` damage or more can hurt: its charge, or a pipe bomb. The hole stays. Paths do not lead through it, so infected only come through it when they chase somebody straight ahead.

At night they come by themselves, see `content/night_spawns/infected_types.json`. Crawlers and Lurkers do not, because they lie in wait. A Brute also takes the night event `heavy_at_the_door`.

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
| `InfectedAmbushRig` | A rig for ambushers: shows nothing, or only a `hint`, until light falls on it |

## Tuning

Everything is in `content/enemies/<type>.json`. These `params` are shared by all types here:

| Param | Meaning |
| --- | --- |
| `special_windup_s`, `special_recover_s` | warning before the special, and the opening after it |
| `special_rest_s` | time before it can be used again |
| `call_min_s`, `call_max_s` | pause between two calls while it is calm |
| `reveal_exposure` | light that shows a hidden one |

The hazards are in `content/tuning/infected_types.json`: `hazard` (how often they touch, how they grow), `gas` and `acid`, and the `weak_wall`. What the spitter spits is `throwable.acid_glob`.

## Sound

A type has the sounds `sfx.infected.<type>_` with `call`, `notice`, `special`, `attack`, `hurt`, `death`, `step_1` and `step_2`. The recipes are in `tools/sfxgen/sounds_infected.py`. Calls and steps draw ripples, so a type can be told by ear before it is seen.

## Performance

`test_types_performance.gd` holds a mixed crowd of 60, all hunting and using their specials, to a frame of 60 per second. In a cloud container without rendering, the median was about 3.5 ms.

## Known gaps

- Bites do not raise the Viral Load here. That belongs to B9.
- A walker with broken legs slows down but does not turn into a Crawler.
- Hazards and globs in the air are not saved.
- Damage, times and the nights they come on are first guesses. No person has played against them or listened to them.
