class_name DenState
extends RefCounted
## What a run remembers about one den. DenSystem owns it.

var is_visited: bool = false
## The heart is cut, or the boss is dead: whatever still slept has died with it.
var is_broken: bool = false
## Broken, and the last that was awake is dead too.
var is_cleared: bool = false
## The ways that were barred until the player opened them from inside.
var opened: Array[StringName] = []
var is_drained: bool = false
## The map the den had at the last visit. An update may bring another.
var map: String = ""


func visit(den: DenDef) -> void:
	is_visited = true
	if map != "" and map != den.map:
		# In a rebuilt den nobody is where they were. The heart is not asked for twice.
		is_cleared = is_broken
		is_drained = false
	map = den.map


func save_state() -> Dictionary:
	return {
		"visited": is_visited,
		"broken": is_broken,
		"cleared": is_cleared,
		"opened": opened.map(func(way: StringName) -> String: return String(way)),
		"drained": is_drained,
		"map": map,
	}


func load_state(data: Dictionary) -> void:
	is_visited = data["visited"] as bool
	is_broken = data["broken"] as bool
	is_cleared = data["cleared"] as bool
	opened.assign(data.get("opened", []) as Array)
	is_drained = data.get("drained", false) as bool
	map = data.get("map", "") as String
