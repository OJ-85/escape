extends RefCounted
## Console commands of the tutorial.


func _init() -> void:
	Debug.register(
		&"tutorial", "tutorial [reset|skip|finish <lesson>]", "List or change lessons", _tutorial
	)


func _tutorial(words: PackedStringArray) -> String:
	var system: TutorialSystem = TutorialSystem.current(Debug.get_tree())
	if system == null:
		return "There is no run"
	match words[0] if not words.is_empty() else "":
		"reset":
			system.reset()
		"skip":
			for lesson: TutorialLesson in system.lessons:
				system.finish(lesson.id)
		"finish":
			system.finish(StringName(words[1] if words.size() > 1 else ""))
	var lines: PackedStringArray = []
	for lesson: TutorialLesson in system.lessons:
		var state: String = "over" if system.is_over(lesson.id) else "open"
		if lesson == system.shown:
			state = "shown"
		lines.append("%s: %s" % [lesson.id, state])
	return "\n".join(lines)
