# Audio and noise

## Generated sounds

`tools/sfxgen/run.sh` writes every file in `assets/generated/audio/` and the manifest `assets/manifest/audio.json`. It needs Python 3.12 and ffmpeg with libvorbis. Add a word, as in `run.sh combat`, to render only the IDs that contain it.

| File | Holds |
| --- | --- |
| `synth.py` | oscillators, filters, envelopes, reverb |
| `sounds.py` | one recipe for each sound effect. The key is the asset ID without `sfx.` |
| `music.py` | the music suites. A suite has the layers `explore`, `tension`, `chase` and `siege`, all of the same length. |

Each sound is seeded by its own ID, so changing one recipe leaves the other files as they are.

**Formats.** Sound effects are 16 bit mono WAV at 44100 Hz. Loops carry the loop marker inside the file. Music and long ambience beds are Ogg Vorbis with `loop=true` in their `.import` file. A replacement by a sound designer keeps the ID and the loop.

`tools/validate/check_audio.py` checks format, level, clean starts and ends, closed loops and complete suites.
