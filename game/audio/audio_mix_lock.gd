class_name AudioMixLock
extends Node
## Works around a crash in Godot 4.8. When the volume, position or bus of a playing sound
## changes, the engine frees the old values two frames later without asking whether the mixing
## thread is still reading them. So every such change has to hold the lock of that thread.
##
## A player that is not positional changes when its volume is set: use `set_volume`. Positional
## players change by themselves in their physics step, so one of these nodes runs just before
## all of them and takes the lock, and another runs just after and returns it.

## Physics priorities. Nothing else may use them, or it would run while holding the lock.
const TAKE: int = 1000
const PLAYERS: int = 1001
const RETURN: int = 1002


func _init(priority: int = TAKE) -> void:
	process_physics_priority = priority


func _physics_process(_delta: float) -> void:
	if process_physics_priority == TAKE:
		AudioServer.lock()
	else:
		AudioServer.unlock()


static func set_volume(player: AudioStreamPlayer, volume_db: float) -> void:
	# Most frames change nothing, and then the mixing thread is not held up.
	if is_equal_approx(player.volume_db, volume_db):
		return
	AudioServer.lock()
	player.volume_db = volume_db
	AudioServer.unlock()
