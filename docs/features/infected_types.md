# Special infected

The types beyond the Husk and the Sprinter. Each has one signature attack, a warning before it, and something that beats it. How infected work in general is in [infected.md](infected.md).

| Type | Signature | Counter |
| --- | --- | --- |
| Crawler | Lies hidden and grabs whoever comes within `ambush_reach_m`. Its grip slows them to a crawl while it bites. | Light and an eye on the ground. A dodge breaks the grip, and so does staggering or killing it. |
| Lurker | Clings to the ceiling, unseen and out of reach, and drops on whoever walks below | Hold the torch on it for `grip_seconds`: it falls, stunned |

Try them: `make run ARGS="--sandbox=infected/types_yard"`, then `infected spawn crawler` in the console.

## Placing them on maps

`S spawn enemy=enemy.crawler state=dormant`. For those that lie in wait, dormant means hidden. They go back to the same place after a hunt.

- **Crawler:** beside or under a car, a grate, a bed.
- **Lurker:** only in dark rooms. Where the light is above `reveal_exposure`, everybody sees it hang there.

## Building blocks

All in `game/infected/types/shared/`.

| Class | For |
| --- | --- |
| `InfectedTypeBehaviour` | A type with a second attack. Override `wants_special`, `_special_begins`, `_special_runs` and `_special_ends`. A stagger interrupts it at any time. |
| `InfectedAmbusher` | A type that lies in wait. The state dormant is the ambush. |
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

## Sound

A type has the sounds `sfx.infected.<type>_` with `call`, `notice`, `special`, `attack`, `hurt`, `death`, `step_1` and `step_2`. The recipes are in `tools/sfxgen/sounds_infected.py`. Calls and steps draw ripples, so a type can be told by ear before it is seen.
