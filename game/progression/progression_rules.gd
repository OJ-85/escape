extends StoryRule
## The conditions `skill` and `perk`, and the effect `experience`.


func is_met(rule: StringName, args: Dictionary) -> bool:
	var system: ProgressionSystem = ProgressionSystem.current(tree())
	if system == null:
		return false
	if rule == &"perk":
		return system.has_perk(id_in(args, "perk"))
	return is_between(system.level_of(id_in(args, "tree")), args)


## A reward counts the same by day and by night.
func apply(_rule: StringName, args: Dictionary) -> void:
	var system: ProgressionSystem = ProgressionSystem.current(tree())
	if system != null:
		system.add_experience(id_in(args, "tree"), args["amount"] as float)
