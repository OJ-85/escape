class_name AudioSoundDef
extends ContentDef
## How one sound is played. Sounds without a definition use these defaults.

## Asset IDs to pick from at random. Empty means the asset with the same ID as the sound.
var variants: Array[StringName] = []
var volume_db: float = 0.0
## Random change of pitch, as a share. 0.05 means up to 5 percent either way.
var pitch_spread: float = 0.05
## The distance at which the player stops hearing it.
var reach_m: float = 25.0
## &"world" is muffled by walls and echoes in rooms. The others go straight to their bus.
var bus: StringName = &"world"
## Play it by itself whenever this noise is emitted.
var on_noise: StringName = &""
## Play it by itself whenever this signal is sent, written `<domain>.<signal>`.
var on_event: String = ""
## Only when the values of the signal are these, by position: {"1": "done"}.
var when: Dictionary = {}
## How far away it is still drawn as a ripple. 0 means never.
var ripple_m: float = 0.0
