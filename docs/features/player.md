# Player

The player character: movement, stamina, dodge, aim and camera. `game/player/player.tscn` replaces the placeholder through the `scenes` slot.

| File | Does |
| --- | --- |
| `player_controller.gd` | the root: reads input, moves, turns, makes footstep noise, saves |
| `player_motor.gd` | gaits, acceleration and dodge, with no engine input or physics |
| `player_stamina.gd` | cost, recovery and exhaustion |
| `player_aim.gd` | mouse or right stick, whichever was used last |
| `player_camera.gd` | look-ahead, zoom and shake |

## How it works

- **Gaits.** The stick sets the pace, from a walk up to a jog at full tilt. `sprint` runs, with at least a jog's tilt. Holding `crouch` keeps to a walk, which is how a keyboard walks. The rest of crouching belongs to the stealth feature (B3).
- **Stamina.** Only distance really run costs stamina. Any spending, by any feature, pauses recovery. An empty meter ends the sprint until it is back at `stamina.recover_at`.
- **Dodge.** Goes where the player moves, or backwards when standing still. The hurtbox is off for the first part.
- **Facing.** The root's rotation is the aim. In a sprint, or when nothing aims, it is the direction of movement.
- **Noise.** A walk is `noise.walk`, a jog is the same made louder by `jog.noise_scale`, a sprint is `noise.sprint`.
- **Look.** `Visual` is the player rig. `PlayerLook`, in the `player` slot, turns movement, attacks and the held item into poses.

## For other features

Attach nodes to the player with the `player` extension slot. On the player's root:

| Member | Use |
| --- | --- |
| `speed_modifiers` | callables that return a factor, read every physics frame. A total of 0 stops the player and refuses dodges. |
| `modifiers.stamina_cost`, `modifiers.stamina_regen` | the same for stamina |
| `set_control_lock(source, locked)` | takes input away until every source lets go |
| `place(at, level)` | moves the player at once |
| `camera.set_zoom_factor(source, factor)`, `clear_zoom_factor(source)` | above 1 is closer |
| `gait_changed`, `dodged` | signals for animation and sound |

Shake the camera with `Events.fx.shake_requested`. The strongest shake counts, and the setting `setting.accessibility.screen_shake` scales it. `Events.fx.kick_requested` pushes the view once in a direction. `Events.player.died` is emitted here.

The player is saved as `player`, with position and level. A player spawned while a saved state exists returns to the saved position, so call `place` after spawning for travel or respawning.

## Tuning

In `content/tuning/player.json`. Names carry their units. Less obvious ones:

| Value | Meaning |
| --- | --- |
| `walk.stick_tilt` | tilt up to which the stick walks |
| `*.step_m` | distance between footstep noises |
| `dodge.buffer_seconds` | how early a press still counts |
| `camera.follow_rate`, `camera.zoom_rate` | higher is snappier |

## Debug

- Commands: `god`, `tireless`, `speed <factor>`, `zoom <factor>`, `place <x_m> <y_m> [level]`.
- Overlay: `overlay player`.
- Sandbox: `make run ARGS="--sandbox=player"`, a slalom course that the scenario bot runs against the clock.
