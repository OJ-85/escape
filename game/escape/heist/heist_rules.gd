extends StoryRule
## The condition `heist`, for how one went, and the effect `heist_begin`.


func is_met(_rule: StringName, args: Dictionary) -> bool:
	var system: HeistSystem = HeistSystem.current(tree())
	return system != null and system.state_of(id_in(args, "heist")) == id_in(args, "state")


func apply(_rule: StringName, args: Dictionary) -> void:
	var system: HeistSystem = HeistSystem.current(tree())
	if system != null:
		system.begin(id_in(args, "heist"))
