extends RefCounted
## Console command of the dens.

const USAGE: String = "den [enter <name> [<spot of the heart>] | leave | wake | light | break]"


func _init() -> void:
	Debug.register(&"den", USAGE, "Describe, enter, wake or break a den", _run)


func _run(words: PackedStringArray) -> String:
	var system: DenSystem = DenSystem.current(Debug.get_tree())
	if system == null:
		return "No world is open"
	var what: String = words[0] if not words.is_empty() else ""
	if what == "enter" and words.size() > 1:
		return _enter(system, words[1], words[2] if words.size() > 2 else "")
	if not system.is_open():
		return "Not in a den. %s" % USAGE
	return _act(system, what)


func _act(system: DenSystem, what: String) -> String:
	var done: String = "Usage: " + USAGE
	match what:
		"":
			done = (
				"%s: %d of the pack left, unrest %d"
				% [system.def.id, system.pack_left(), system.unrest.value]
			)
		"leave":
			WorldRoot.current(Debug.get_tree()).change_level(_player(), Layers.Level.STREET)
			done = "Back on the street"
		"wake":
			system.wake(_player().global_position)
			done = "They are up"
		"light":
			for node: Node in Debug.get_tree().get_nodes_in_group(DenBreaker.GROUP):
				(node as DenBreaker).throw()
			done = "Threw every breaker"
		"break":
			system.break_den()
			done = "Broken"
	return done


## A den in the place where the player stands, whatever is above it.
func _enter(system: DenSystem, den_name: String, spot: String) -> String:
	for def: ContentDef in Content.registry(&"dens").all():
		if String(def.id).trim_prefix("den.") == den_name:
			system.enter(def as DenDef, _player().global_position, &"", spot)
			return "Down you go"
	return "There is no den called %s" % den_name


func _player() -> Node2D:
	return Debug.get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
