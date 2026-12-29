extends RefCounted
## Console commands of the stealth feature.


func _init() -> void:
	Debug.register(&"stealth", "stealth", "Show what everybody makes of the player", _show)


func _show(_words: PackedStringArray) -> String:
	var system: StealthSystem = StealthSystem.current(Debug.get_tree())
	if system == null:
		return "There is no world"
	var senses: SensesSystem = SensesSystem.current(Debug.get_tree())
	var lines: PackedStringArray = ["Visibility %.2f" % senses.visibility]
	for watcher: StealthWatcher in system.watchers():
		if not watcher.is_active():
			continue
		var mood: String = StealthWatcher.Mood.keys()[watcher.mood()]
		var reach: float = StealthSense.reach_m(watcher.def(), senses.visibility)
		lines.append(
			(
				"%s: %s, %.0f%% sure, sees the player from %.1f m"
				% [watcher.def().id, mood.to_lower(), watcher.awareness() * 100.0, reach]
			)
		)
	return "\n".join(lines)
