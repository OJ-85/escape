extends RefCounted
## Console command of the river.

const USAGE: String = "river [night | trial | finish | wreck | blackout | storm | paid]"


func _init() -> void:
	Debug.register(&"river", USAGE, "Go out on the river, or end the trip", _run)


func _run(words: PackedStringArray) -> String:
	var run: RiverRun = RiverRun.current(Debug.get_tree())
	if run == null:
		return "No world is open"
	var what: String = words[0] if not words.is_empty() else ""
	match what:
		"night", "trial":
			run.start(StringName(what))
			return "Storm: %s, blackout: %s" % [run.is_storm, run.is_blackout]
		"finish":
			run.finish(RiverEvents.FINISHED)
			return "Done"
		"wreck":
			run.finish(RiverEvents.WRECKED)
			return "Down she goes"
		"blackout":
			QuestLog.current(Debug.get_tree()).set_flag(RiverRun.BLACKOUT)
			return "The lights go out tonight"
		"paid":
			QuestLog.current(Debug.get_tree()).set_flag(RiverRun.PAID)
			return "Nobody is awake at the boom"
		"storm":
			GameClock.set_time(
				GameClock.day() + RiverStorms.days_until(GameClock.day()), GameClock.hour()
			)
			return "Day %d has a storm" % GameClock.day()
	return "Next storm in %d days. %s" % [RiverStorms.days_until(GameClock.day()), USAGE]
