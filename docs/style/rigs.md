# Rigs

A rig is a character made of cut-out parts, moved by the engine. The parts are sprites, and everything about how they fit and move is data in `content/rigs/<name>.json`.

## Showing one

Put a scene from `game/art/rig/` under an entity that turns to face its aim. The rig reads its parent's movement by itself.

| Call | Effect |
| --- | --- |
| `play(&"attack_light", seconds)` | an action once, stretched to fit the time of the move |
| `swing(&"attack", windup, after)` | a blow whose picture lands when the damage does. With `after` 0 it stays at the strike until `finish_swing(seconds)`; `delay_swing(seconds)` puts it off |
| `play(&"dead")` | a hold: plays once and stays, until `release()` |
| `set_stance(&"aim")` | a posture on top of walking. Empty for none. |
| `show_state(index)` | plays entry `index` of `state_animations`, set in the scene |
| `wear(&"trooper")` | other clothes: the pictures `sprite.people.trooper_<part>` in place of the player's |
| `take_off()` | back into the clothes that the rig came with |
| `flinch(direction)` | a jerk away from a hit |
| `hold(&"hand_r", &"sprite.weapons.pipe")` | puts a sprite in a hand |
| `socket(&"hand_l")` | a node that follows a hand or part, for lights |

The infected scenes list their animations in the order dormant, idle, investigate, chase, attack, stagger, dead.

## The data

- **parts** are drawn in order. Those with `"layer": "leg"` go under the arms, the rest above. `at_m` is the joint.
- **arms** have two pieces and reach for a hand position. The elbow follows, on the side given by `bend`. A creature on all fours, like the Lurker, has four of them and no legs.
- **gaits** are blended by speed. A gait with `stride_m` advances with the distance covered, so feet do not slide.
- **animations** hold keys of `[time 0 to 1, x_m, y_m, degrees]`, added to the rest pose. A part without a track stays free for the layers below.

| Mode | Plays | Used for |
| --- | --- | --- |
| `gait` | in a loop, by speed | idle, walk, run |
| `stance` | in a loop, on top of the gait | aiming, hunting, sleeping |
| `action` | once | attacks, staggering |
| `hold` | once, then keeps the last pose | death |

A blow also has `strike`: the share of the clip at which it lands. It has to be a key at which the first hand reaches furthest, and `tools/validate/check_swings.py` fails when the two are more than 0.05 seconds apart for any enemy or weapon. The clip `special` is the pose for an enemy's special attack; without one it uses `attack`.

- **looks** make every creature of a kind somebody else. `sets` lists pictures that change together: with the look `coat`, `husk_torso` becomes `husk_torso_coat`. `builds` says how far size, shade, tempo and posture may differ. The choice comes from the creature's save ID, so it stays the same after loading. Draw new looks in `rigs_wardrobe.py`, close to the first outline.

Leaning and flinching are added by code, with numbers in `content/tuning/art.json`.

## A new rig

1. Draw the parts in `tools/artgen/artgen/generators/`. Each points right, with its joint as the pivot.
2. Copy the closest file in `content/rigs/` and give it `idle`, `walk`, `run`, `stagger` and `dead` at least.
3. Copy a scene in `game/art/rig/`.
4. Add it to `RIGS` in `game/art/sandbox/poses.gd` and look at the golden picture `poses`.
