extends StoryRule
## The condition `circuit_live` for quests and conversations: a `circuit` of a `location` is fed.


func is_met(_rule: StringName, args: Dictionary) -> bool:
	var system: IndustrialSystem = IndustrialSystem.current(tree())
	if system == null:
		return false
	return system.plant_with_id(id_in(args, "location")).is_live(id_in(args, "circuit"))


func apply(_rule: StringName, _args: Dictionary) -> void:
	pass
