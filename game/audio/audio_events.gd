class_name AudioEvents
extends RefCounted
## Events of the audio feature: `Events.domain(&"audio") as AudioEvents`.

@warning_ignore_start("unused_signal")
## A world sound started. Also emitted when the player is too far away to hear it.
signal world_sound_played(def: AudioSoundDef, at: Vector2, level: Layers.Level)
