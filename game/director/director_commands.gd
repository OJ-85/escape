extends RefCounted
## Console command of the night director.

const USAGE: String = "director [start | wave | event <id> | end]"


func _init() -> void:
	Debug.register(&"director", USAGE, "Show or steer the night", _run)


func _run(words: PackedStringArray) -> String:
	var director: NightDirector = NightDirector.current(Debug.get_tree())
	if director == null:
		return "No night director here"
	match words[0] if not words.is_empty() else "":
		"":
			return report(director)
		"start":
			director.begin_night()
			return report(director)
		"wave":
			return _next_wave(director)
		"event" when words.size() > 1:
			var def: NightEventDef = null
			var id: StringName = StringName("night_event." + words[1])
			if Content.registry(&"night_events").has(id):
				def = Content.registry(&"night_events").get_def(id) as NightEventDef
			if def == null:
				return "Unknown event: %s" % words[1]
			return "Started" if director.start_event(def) != null else "Not possible here"
		"end":
			director.end_night()
			return "The night is over"
	return "Usage: " + USAGE


static func report(director: NightDirector) -> String:
	var now: NightConditions = director.conditions()
	var plan: NightPlan = director.plan
	if plan != null:
		now = plan.conditions
	var lines: PackedStringArray = [
		(
			"Day %d, region %s, heat %d, viral load %d"
			% [now.day, now.region if now.region != &"" else &"none", now.heat, now.viral_load]
		),
		(
			"Budget %.1f = %.1f x region %.2f x heat %.2f x viral %.2f"
			% [
				now.budget(),
				now.from_days(),
				now.region_factor(),
				now.heat_factor(),
				now.viral_factor()
			]
		),
	]
	if plan == null:
		lines.append("No night in progress")
		return "\n".join(lines)
	lines.append(
		(
			"Spent %.1f on %d units, %d alive%s"
			% [
				plan.spent(),
				plan.units(),
				director.living().size(),
				", siege" if director.siege.home != null else ""
			]
		)
	)
	for wave: Dictionary in plan.waves:
		lines.append("%s %s" % [_time(wave), wave["units"]])
	for event: Dictionary in plan.events:
		lines.append("%s %s" % [_time(event), event["id"]])
	return "\n".join(lines)


static func _time(entry: Dictionary) -> String:
	var nightfall: float = Content.tuning(&"clock").number("phase_start.night")
	var minutes: int = roundi(nightfall * 60.0 + (entry["minute"] as float))
	var mark: String = "x" if (entry["done"] as bool) else " "
	@warning_ignore("integer_division")
	return "[%s] %02d:%02d" % [mark, minutes / 60 % 24, minutes % 60]


func _next_wave(director: NightDirector) -> String:
	if director.plan == null:
		return "No night in progress"
	for wave: Dictionary in director.plan.waves:
		if not wave["done"] as bool:
			wave["minute"] = director.minute()
			return "The next wave comes now"
	return "No waves left"
