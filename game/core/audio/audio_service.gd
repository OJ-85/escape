class_name AudioService
extends Node
## Plays sounds and music by asset ID. This base is silent; the audio feature replaces it.
## This is about what the player hears. What characters hear goes through NoiseEmitter.

## Returned when nothing is playing. Safe to pass to every method.
const NO_VOICE: int = 0


## Plays a sound in the world. Returns a voice for stop and set_volume.
func play_at(_id: StringName, _at: Vector2, _level: Layers.Level) -> int:
	return NO_VOICE


## Plays a sound that follows a node, until it ends or the node is freed.
func play_on(_id: StringName, _node: Node2D) -> int:
	return NO_VOICE


func play_ui(_id: StringName) -> void:
	pass


## `volume` is linear, from 0 to 1.
func set_volume(_voice: int, _volume: float) -> void:
	pass


func stop(_voice: int, _fade_seconds: float = 0.0) -> void:
	pass


## Music for a region or scene. An empty ID fades to silence.
func set_music_suite(_suite_id: StringName) -> void:
	pass


## Layers are &"explore", &"tension", &"chase" and &"siege". Intensity is 0 to 1.
func set_music_layer(_layer: StringName, _intensity: float) -> void:
	pass
