extends StoryRule
## The conditions `post_dark`, whether the power of a location is cut, and `mines_disarmed`,
## how many the player has taken out in this run.


func is_met(rule: StringName, args: Dictionary) -> bool:
	var system: MilitarySystem = MilitarySystem.current(tree())
	if system == null:
		return false
	if rule == &"post_dark":
		return not system.is_live(id_in(args, "location"))
	return is_between(system.mines_disarmed, args)
