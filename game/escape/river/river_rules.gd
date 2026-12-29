extends StoryRule
## The conditions `river_cover`, `river_storm` and `river_night`, and the effect `river_start`.


func is_met(rule: StringName, args: Dictionary) -> bool:
	if rule == &"river_storm":
		var days: float = args.get("in_days", 0.0)
		return RiverStorms.days_until(GameClock.day()) == int(days)
	if rule == &"river_night":
		var quests: QuestLog = QuestLog.current(tree())
		var flag: StringName = RiverRun.RAN_STORM if args["was"] == "storm" else RiverRun.RAN_DARK
		return quests != null and quests.has_flag(flag)
	var run: RiverRun = RiverRun.current(tree())
	return run != null and run.has_cover()


## Deferred, because the place that was used to set off is taken out of the world by it.
func apply(_rule: StringName, args: Dictionary) -> void:
	var run: RiverRun = RiverRun.current(tree())
	if run != null:
		run.start.call_deferred(id_in(args, "course"))
