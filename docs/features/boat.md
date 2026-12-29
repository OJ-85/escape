# Boats

`game/vehicles/boat/`. Numbers in `content/tuning/boat.json`, noises in `content/noise/boat.json`, sounds from `tools/sfxgen/sounds_river.py`.

| Script | What it does |
| --- | --- |
| `BoatMotor` | how a boat answers the helm. No input and no physics, so the player's boat and the patrol craft share it |
| `Boat` | the player's boat: helm, hull, bumps, engine noise |
| `BoatLook` | the picture, the wake, and `seat(npc, place)` for people aboard |

**Steering.** The movement input is where the bow should point. Slow ahead is the usual gear, `sprint` is full ahead, and `crouch` or no input stops the engine. A boat turns badly at rest and keeps going for some seconds without its engine.

**Noise.** The engine makes a noise as the player, because everybody listens for the player. Full ahead carries 24 m, slow 9 m, drifting nothing. `noise_scale` makes it quieter, such as in a storm.

**Hull.** It is larger than the helmsman and takes the shots. Running into something faster than `bump.from_mps` costs hull and makes noise.

**Use it elsewhere.** Spawn `Boat.SCENE` on water that is walkable floor, call `board(player)`, and `leave()` before you remove it. Banks are cells with `physics=low`, which stop the boat and no light.

The pale light around the boat is what eyes used to the dark see. It is not in the group of light sources, so it does not make anybody visible.
