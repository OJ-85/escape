class_name AudioEvents
extends RefCounted
## Events of the audio feature: `Events.domain(&"audio") as AudioEvents`.

@warning_ignore_start("unused_signal")
## A world sound started. Also emitted when the player is too far away to hear it.
signal world_sound_played(def: AudioSoundDef, at: Vector2, level: Layers.Level)
## A sound without a place started: an announcement, the radio or the interface.
signal direct_sound_played(def: AudioSoundDef)
## Draws a ripple although nothing made a sound, such as a hallucination. Infected do not hear
## it. Loudness is from 0 to 1.
signal ripple_requested(at: Vector2, level: Layers.Level, loudness: float)
