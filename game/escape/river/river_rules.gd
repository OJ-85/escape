extends StoryRule
## The conditions `river_cover` and `river_storm` and the effect `river_start`.


func is_met(rule: StringName, args: Dictionary) -> bool:
	if rule == &"river_storm":
		var days: float = args.get("in_days", 0.0)
		return RiverStorms.days_until(GameClock.day()) == int(days)
	var run: RiverRun = RiverRun.current(tree())
	return run != null and run.has_cover()


## Deferred, because the place that was used to set off is taken out of the world by it.
func apply(_rule: StringName, args: Dictionary) -> void:
	var run: RiverRun = RiverRun.current(tree())
	if run != null:
		run.start.call_deferred(id_in(args, "course"))
