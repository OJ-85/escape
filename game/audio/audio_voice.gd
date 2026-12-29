class_name AudioVoice
extends RefCounted
## One playing world sound.

var id: int = AudioService.NO_VOICE
var def: AudioSoundDef = null
var player: AudioStreamPlayer2D = null
var level: Layers.Level = Layers.Level.STREET
## The node it follows, if it follows one. May have been freed.
var node: Node2D = null
var follows: bool = false
var loops: bool = false
var volume: float = 1.0
## What walls and height levels take away. Moves towards `loss_target` so that nothing jumps.
var loss_db: float = 0.0
var loss_target: float = 0.0
var fade: float = 1.0
## Share of the fade per second, or 0 while it is not being stopped.
var fade_rate: float = 0.0


func is_lost() -> bool:
	return follows and (not is_instance_valid(node) or not node.is_inside_tree())


func apply_volume() -> void:
	player.volume_db = def.volume_db + loss_db + linear_to_db(maxf(volume * fade, 0.0001))
