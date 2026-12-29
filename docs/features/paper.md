# The Paper route

Walking out through Checkpoint 9 in somebody else's name. Try the ground with `make run ARGS="--sandbox=escape/paper"` and `disguise on` in the console.

## The disguise

`PaperDisguise` is a world system. It works wherever the player wears an item with the tag `disguise` on the body, not only on this route.

- **While it holds,** people and machines of the Containment Authority do not take the player for an enemy. Everybody else does what they always do.
- **Suspicion** rises while somebody of the Authority sees the player do something odd, faster the better they see it. Faults add up. Without one it falls again.
- **The panel** at the top of the screen shows it, and names the worst fault.
- **Blown:** at full suspicion, after a blow or shot that they notice, or when the uniform goes on in front of somebody who is hunting the player. Those near by attack. It holds again once nobody has hunted the player for a while.
- **At peace** with the Authority, witnesses still turn on a false contractor, but forgive when it is over.

| Fault | What the player does |
| --- | --- |
| `weapon` | holds a weapon or something to throw |
| `sprint`, `sneak` | runs or crouches. Jogging is fine. |
| `trespass` | is in a place with the tag `military`, unless a permit covers it |
| `close` | crowds somebody |
| `veins` | has a Viral Load of 50 or more, near somebody |
| `face`, `line` | only a judge can tell, see below |

`PaperConduct` holds these rules and knows nothing of the world. A set piece adds what only it knows:

```gdscript
var disguise: PaperDisguise = PaperDisguise.current(get_tree())
disguise.permits.append(func(at: Vector2) -> bool: return road.has_point(at))
disguise.judges.append(_judge)    # called with (conduct, player), may add faults
disguise.add(0.35)                # a wrong answer
```

## Tuning and debug

`content/tuning/paper.json`: `watch` (attention and how fast suspicion falls), `conduct` (suspicion a second for each fault), `blown`, `close_m` and `veins`.

`disguise [on|off|blow]` puts the uniform on or off, and shows the suspicion.
