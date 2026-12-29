class_name DenState
extends RefCounted
## What a run remembers about one den. DenSystem owns it.

var is_visited: bool = false
## The heart is cut, or the boss is dead: whatever still slept has died with it.
var is_broken: bool = false
## Broken, and the last that was awake is dead too.
var is_cleared: bool = false


func save_state() -> Dictionary:
	return {"visited": is_visited, "broken": is_broken, "cleared": is_cleared}


func load_state(data: Dictionary) -> void:
	is_visited = data["visited"] as bool
	is_broken = data["broken"] as bool
	is_cleared = data["cleared"] as bool
