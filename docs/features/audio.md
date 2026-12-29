# Audio and noise

## Generated sounds

`tools/sfxgen/run.sh` writes every file in `assets/generated/audio/`. It needs Python 3.12 and ffmpeg with libvorbis. Add a word, as in `run.sh combat`, to render only the IDs that contain it.

**To add sounds, add a module.** The generator picks up every `sounds*.py` and `music*.py` in `tools/sfxgen/` by itself. A module may have:

- `ONE_SHOTS` and `LOOPS`: recipes by asset ID without `sfx.`
- `SUITES`: recipes by suite and layer

Each module gets a manifest `assets/manifest/audio_<module>.json` and a loudness table `tools/sfxgen/loudness/audio_<module>.json` of its own, so branches with new sounds do not conflict.

| File | Holds |
| --- | --- |
| `synth.py` | oscillators, filters, envelopes, reverb |
| `wide.py` | two channels: places, rooms that differ from ear to ear, the high layer of air and scrapes, and the finish of every piece of music |
| `character.py` | measures width, brightness, small speakers and how alike two voices are |
| `sounds.py`, `sounds_infected.py` | the first recipes, and shared ones such as `hit`, `step`, `voice` and `throat` |
| `sounds_people.py` | more takes of the infected, the Nightjar, the Drift, human voices, machines |
| `sounds_actions.py` | steps by ground, climbing, reloading, looting, crafting, building, traps |
| `sounds_places.py` | far away sounds, the night, the story, the radio, the player's body |
| `sounds_signatures.py` | idle calls and more takes, so that every enemy is known by ear |
| `sounds_regions.py` | the bed and far calls of each region, the mine, the rooftops, rain on a roof |
| `sounds_things.py` | weapons by weight, muffled shots, items, doors, industrial machines, more ground |
| `music.py` | the suite of Millrace and shared instruments. It is 96 seconds long: twelve chords in three parts, a full one, a thin one and the fullest. All layers follow the same chords, so any of them can fade in at any moment. |

Each sound is seeded by its own ID, so changing one recipe leaves the other files as they are.

**Loudness.** `tools/sfxgen/mix.json` says how loud each kind of sound may be in the game, in LUFS. What counts is the file's own loudness plus its `volume_db`. `tools/validate/check_loudness.py` checks it in continuous integration.

- "change volume_db": run `python3 tools/validate/check_loudness.py --fix`, or change it by hand.
- "never measured" or "has changed": run `tools/sfxgen/run.sh --measure`. This also covers files that replace generated ones.
- A sound that is loud on purpose gets a line of its own in `mix.json`, above the general one.

**Character.** `tools/sfxgen/character.json` holds what loudness does not tell. `tools/validate/check_character.py` fails when music or a background is nearly mono or dull, when a chase loses its weight on a small speaker, or when two infected have the same voice. A new infected needs a sound that is not another throat: the Foreman is steel and steam, the Den Mother is wet movement, the Nightjar rattles its wings.

**Formats.** Sound effects are 16 bit mono WAV at 44100 Hz, because they get their place from the world. Music and backgrounds (`sfx.ambience.*`) have two channels. They and every other loop are Ogg Vorbis with `loop=true` in their `.import` file, because the engine clicks at the seam of a looped WAV file. A replacement by a sound designer keeps the ID and the loop.

`tools/validate/check_audio.py` checks format, level, clean starts and ends, loop settings and complete suites. `tools/sfxgen/check.sh` records fades and the seam of every loop offline and fails when there is a click.

**Music.** A suite has up to four layers of equal length on the same chords. Each region needs all four, and `explore_2`, a second calm piece on the same chords. The recipe writes parts into a `Score` or `mix_wide`, which give every note a place: loud parts stay in the middle, long ones wander. `wide.finished` then adds what all music shares.

| Module | Suites | Character |
| --- | --- | --- |
| `music.py` | `millrace` | upright piano and a lone string |
| `music_brennock.py` | `brennock` | electric piano, muted trumpet, subway; a breakbeat in the chase |
| `music_stacks.py` | `stacks` | foghorn, bowed plate, pipes; hammers and pistons |
| `music_coldwater.py` | `coldwater` | a hymn on harmonium, fiddle and banjo, that the Choir takes over |
| `music_buffer.py` | `buffer` | cold tones and Morse; a sequencer and snare drums |
| `music_second.py` | the five regions | `explore_2`: music box, night bus, accordion, porch, dead channel |
| `music_bosses.py` | one for each boss | one engine; each boss has a tempo, scale, drums and a sound of its own |
| `music_scenes.py` | `title`, `den`, `way_out`, `ending` | the main theme, in minor, at a run and in major |

`band.py` holds the shared instruments.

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
| `on_event`, `when` | a signal, as `domain.signal`. The sound plays by itself whenever it is sent, or only for some values of it. | none |
| `ripple_m` | how far away it is drawn as a ripple | 0, never |

**You may not need to call anything.** `AudioCues` already plays sounds for footsteps, dodging, doors and breaking glass (through `on_noise`), for the core item events, for the player being hurt and dying, and for toasts. If your feature emits a noise and has one matching sound, set `on_noise` and do not call `play_at` as well.

**Sounds for signals** need no code either. This one plays when a quest is completed, because the second value of `Events.progress.quest_changed` is the new state:

```json
{"id": "sfx.progress.quest_done", "bus": "ui", "on_event": "progress.quest_changed", "when": {"1": "completed"}}
```

`when` counts the values from 0, and a list allows several. With the bus `world` the sound comes from the first value that is a `Node2D`, or else from the player. On any other bus it has no place.

**Steps** depend on the ground. `surfaces` in the tuning file lists tile names by surface, and `sfx.step.<surface>` and `sfx.step.<surface>_run` play instead of the plain steps. Add new floor tiles there.

**Blows and shots.** A swing sounds quick or heavy by the weapon's numbers, and a hit sounds of steel, of weight or of a point by what hit and what was hit. A shot with a strong silencer uses the muffled sound. New weapons need nothing.

**Doors.** `AudioCues` plays one sound for opening and one for closing. The noise of a door has no sound of its own.

**Other voices.** People and infected take `sound_notice`, `sound_attack`, `sound_hurt`, `sound_death` and `sound_step` from their definition. An enemy that suspects nothing says its `sound_call` now and then (`AudioIdle`, `idle` in the tuning file), so the player can tell who waits behind a door. Leave it empty for a type whose behaviour already calls, such as the Caller. A new type needs its own `sound_notice`, `sound_hurt` and `sound_step`: a unit test fails when it borrows the voice of another. A machine has a loop in its param `hum`. A weapon reloads with `sfx.weapon.reload_<weapon>` when there is one. `cues.used` names the sounds of single items.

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

**Silence is the default.** Calm music, that is `explore` and the `tension` of dusk and night, comes as single pieces with minutes of silence between them (`AudioPasses`, `music.passes` in the tuning file). Arriving in a region or a den, finding a place for the first time and dawn bring the next piece early. Danger ends a piece, and silence follows it. The last minutes before night are always silent. The two calm pieces of a region take turns.

**Music gives way.** `AudioDuck` lowers it by `music.duck.db` under the sounds named in `music.duck.sounds`: attacks, screams, notices and radio speech, if they are near enough to matter. Add the pattern of a new warning there.

Which suite plays, first match first:

1. **A set piece.** `AudioWorld.current(tree).hold_music(&"music.way_out", {&"tension": 1.0})` takes the music over until `let_go_music()`. Call it again to change the layers.
2. **A boss** that hunts the player: `enemy.gavel` has `music.gavel`. An enemy with the tag `boss` and a suite of its name needs nothing else. `chase` is the fight, `siege` comes on top below `music.fury_below` of its health. The music stays for a while when it loses the player and ends when it dies.
3. **A den:** `music.den`.
4. **The region:** `region.stacks` has `music.stacks`. Without one it is `music.millrace`.

The menu plays `music.title`. The ending screen plays `music.ending` after an escape and `music.den` otherwise.

Beds for wind, dawn, day, night, rain, interiors, sewers and dens follow the clock, the weather in `LightingSystem`, the reverb zones and `DenSystem`. A `room` on a map makes a reverb zone. The player's heart is heard below the share of health in `cues.heart_below`.

`AudioCalls` plays a single far sound now and then, such as dogs, shots or a helicopter. `calls` in the tuning file sets how often, and which ones by phase of the day. They mean nothing in play and make no ripple. `calls.by_region` adds calls that only one region has. A region also has a bed of its own, `sfx.ambience.<region>`, such as `sfx.ambience.stacks`.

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
