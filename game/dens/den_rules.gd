extends StoryRule
## The condition `den_cleared` for quests and conversations.


func is_met(_rule: StringName, args: Dictionary) -> bool:
	var system: DenSystem = DenSystem.current(tree())
	return system != null and system.state_of(id_in(args, "den")).is_cleared


func apply(_rule: StringName, _args: Dictionary) -> void:
	pass
