extends RefCounted
## Console command of the dens.

const USAGE: String = "den [enter <name> | leave | wake | light | break]"


func _init() -> void:
	Debug.register(&"den", USAGE, "Describe, enter, wake or break a den", _run)


func _run(words: PackedStringArray) -> String:
	var system: DenSystem = DenSystem.current(Debug.get_tree())
	if system == null:
		return "No world is open"
	var what: String = words[0] if not words.is_empty() else ""
	if what == "enter" and words.size() > 1:
		return _enter(system, words[1])
	if not system.is_open():
		return "Not in a den. %s" % USAGE
	match what:
		"":
			return (
				"%s: %d of the pack left, unrest %d"
				% [system.def.id, system.pack_left(), system.unrest.value]
			)
		"leave":
			var player: Node2D = _player()
			WorldRoot.current(Debug.get_tree()).change_level(player, Layers.Level.STREET)
			return "Back on the street"
		"wake":
			system.wake(_player().global_position)
			return "They are up"
		"light":
			for node: Node in Debug.get_tree().get_nodes_in_group(DenBreaker.GROUP):
				(node as DenBreaker).throw()
			return "Threw every breaker"
		"break":
			system.break_den()
			return "Broken"
	return "Usage: " + USAGE


## A den in the place where the player stands, whatever is above it.
func _enter(system: DenSystem, den_name: String) -> String:
	for def: ContentDef in Content.registry(&"dens").all():
		if String(def.id).trim_prefix("den.") == den_name:
			system.enter(def as DenDef, _player().global_position)
			return "Down you go"
	return "There is no den called %s" % den_name


func _player() -> Node2D:
	return Debug.get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
