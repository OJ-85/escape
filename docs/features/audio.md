# Audio and noise

## Generated sounds

`tools/sfxgen/run.sh` writes every file in `assets/generated/audio/` and the manifest `assets/manifest/audio.json`. It needs Python 3.12 and ffmpeg with libvorbis. Add a word, as in `run.sh combat`, to render only the IDs that contain it.

| File | Holds |
| --- | --- |
| `synth.py` | oscillators, filters, envelopes, reverb |
| `sounds.py` | one recipe for each sound effect. The key is the asset ID without `sfx.` |
| `music.py` | the music suites. A suite has the layers `explore`, `tension`, `chase` and `siege`, all of the same length. |

Each sound is seeded by its own ID, so changing one recipe leaves the other files as they are.

**Formats.** Sound effects are 16 bit mono WAV at 44100 Hz. Music and every other loop are Ogg Vorbis with `loop=true` in their `.import` file, because the engine clicks at the seam of a looped WAV file. A replacement by a sound designer keeps the ID and the loop.

`tools/validate/check_audio.py` checks format, level, clean starts and ends, loop settings and complete suites. `tools/sfxgen/check.sh` records fades and the seam of every loop offline and fails when there is a click.

## Playing sounds

`AudioSystem` is the service behind `Services.audio`. Every method of the [contract](../contracts/audio.md) works, and a sound without a file is silent.

A sound works without a definition. To set how it is played, add it to `content/sounds/<feature>.json`:

| Field | Meaning | Default |
| --- | --- | --- |
| `variants` | asset IDs to pick from at random, never the same twice in a row | the sound's own ID |
| `volume_db`, `pitch_spread` | loudness, and random change of pitch as a share | 0, 0.05 |
| `reach_m` | where the player stops hearing it | 25 |
| `bus` | `world`, or `ambience`, `ui` or `voice`, which skip walls and echoes | `world` |
| `on_noise` | a noise ID. The sound plays by itself whenever that noise is emitted. | none |
| `ripple_m` | how far away it is drawn as a ripple | 0, never |

**You may not need to call anything.** `AudioCues` already plays sounds for footsteps, dodging, doors and breaking glass (through `on_noise`), for the core item events, for the player being hurt and dying, and for toasts. If your feature emits a noise and has one matching sound, set `on_noise` and do not call `play_at` as well.

**Loops** go on until you call `stop`, their node is freed or the world closes. Keep the voice that `play_on` returns.

**Limits.** At most `voices.world` world sounds play at once, and `voices.same_sound` of one kind. When there are too many, the furthest one stops. Loops are never stopped to make room.

## Walls, levels and rooms

The path from a sound to the player is checked ten times a second:

- On another height level, or behind something `SOLID`, it goes to the bus `WorldMuffled` and loses volume. A closed door counts as a wall.
- Otherwise it goes to the reverb bus of the room the sound is in. Add an `AudioReverbZone` to a map, with `space` set to `interior`, `sewer` or `mine` and a `size`. Below ground everything echoes like a sewer unless a zone says otherwise.

What infected hear is separate and ignores walls. That comes from the radius in `content/noise/`.

## Ripples

`AudioRipples` draws a sound the player hears but does not see, as arcs around the player on the side the sound comes from. Louder is wider and brighter, and a small arrow marks a higher or lower level.

- Every noise of someone else counts, as far as its radius in `content/noise/` reaches. So a ripple also shows how far infected hear.
- A sound without a noise counts when its definition has `ripple_m`. Infected cries use this.
- Whether the player sees the place is decided by `SensesSystem`, including darkness and fog.
- For false ripples, emit `(Events.domain(&"audio") as AudioEvents).ripple_requested`. Infected do not hear those.

## Music and ambience

`AudioWorld` runs in every world and chooses both from core events:

| Layer | Sounds when |
| --- | --- |
| `explore` | all is calm, by day more than at dusk, never at night |
| `tension` | at dusk and night, and for a while after a hunt |
| `chase` | something has noticed the player |
| `siege` | the hideout is under siege |

It sets the layers four times a second, so a feature that wants other music has to change `AudioWorld` or its tuning. For now it always asks for the suite `music.millrace`.

Beds for wind, night, interiors and sewers follow the clock and the reverb zones. A `room` on a map makes a reverb zone. Rain is not wired to the weather yet: `(Services.audio as AudioSystem).ambience.set_bed(&"sfx.ambience.rain", 0.5)`.

## A crash in the engine, and how to avoid it

Godot 4.8 can crash in its mixing thread when a playing sound changes its volume, position or bus, because it frees the old values while that thread may still read them. It is rare in play and more common in tests, which run many short frames on a busy machine. `AudioMixLock` prevents it, so:

- Play sounds through `Services.audio`. Do not add an `AudioStreamPlayer` or `AudioStreamPlayer2D` of your own.
- Inside `game/audio/`, change the volume of a playing `AudioStreamPlayer` only with `AudioMixLock.set_volume`, and give every `AudioStreamPlayer2D` the physics priority `AudioMixLock.PLAYERS`.

`tools/validate/check_audio_players.py` checks both. A crash of this kind has the mixing thread copying a `StringName`, at offset `0x539cb88` in the 4.8 Linux build.

## Tuning

`content/tuning/audio.json`: `voices` (limits, distance curve), `occlusion` (losses and how fast they change), `cues`, `ambience`, `ripples` (how long, how far from the player, how wide), and `music` (fade times and how loud each layer is in each phase of the day).

## Debug

- `sound <id>` plays a sound at the player. `sound` counts the voices.
- `music` shows the layers. `music chase 1` sets one until the world next decides.
- `ripple <degrees> <metres> [0-1] [level]` draws a ripple.
- `overlay noise` shows how far each noise carries.
- Sandbox: `audio/yard` has a generator behind a wall, a bottle that breaks every few seconds and a room with an echo.
