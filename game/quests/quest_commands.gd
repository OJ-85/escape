extends RefCounted
## Console commands of the quests feature.


func _init() -> void:
	Debug.register(
		&"quest", "quest [start|finish|fail|track] [quest]", "List or change quests", _quest
	)
	Debug.register(
		&"quest_place",
		"quest_place [number|run]",
		"Put what can be in several places into this one, or where the run has it",
		_place
	)
	Debug.register(&"flag", "flag [flag] [off]", "Set or clear a story flag", _flag)


func _quest(words: PackedStringArray) -> String:
	var quests: QuestLog = QuestLog.current(Debug.get_tree())
	if quests == null:
		return "There is no world"
	if words.size() < 2:
		return _list(quests)
	var id: StringName = StringName("quest." + words[1].trim_prefix("quest."))
	if not Content.quests.has(id):
		return "There is no %s" % id
	match words[0]:
		"start":
			quests.start(id, true)
		"finish":
			var stage: StringName = quests.stage_of(id)
			for objective: Dictionary in (Content.quests.get_def(id) as QuestDef).objectives(stage):
				quests.finish_objective(id, StringName(objective["id"] as String))
		"fail":
			quests.fail(id)
		"track":
			quests.tracked = id
	return "%s is %s %s" % [id, quests.state_of(id), quests.stage_of(id)]


func _place(words: PackedStringArray) -> String:
	if words.size() != 1 or not (words[0].is_valid_int() or words[0] == "run"):
		return "Usage: quest_place <number>, from 0, or quest_place run"
	QuestDef.fixed_place = -1 if words[0] == "run" else words[0].to_int()
	return "Applies to stages that begin from now on"


func _list(quests: QuestLog) -> String:
	var lines: PackedStringArray = []
	for id: StringName in Content.quests.ids():
		lines.append("%s: %s %s" % [id, quests.state_of(id), quests.stage_of(id)])
	return "\n".join(lines) if not lines.is_empty() else "There are no quests"


func _flag(words: PackedStringArray) -> String:
	var quests: QuestLog = QuestLog.current(Debug.get_tree())
	if quests == null or words.is_empty():
		return "Usage: flag <flag> [off], in a world"
	quests.set_flag(StringName(words[0]), "off" not in words)
	return "%s is %s" % [words[0], quests.has_flag(StringName(words[0]))]
