extends RefCounted
## Console commands for effects and screen looks.


func _init() -> void:
	Debug.register(&"effect", "effect <id>", "Show an effect at the player", _effect)
	Debug.register(&"effects", "effects", "List effects, and those still missing", _effects)
	Debug.register(
		&"grade", "grade [name]", "Force a colour grade, or go back to the clock", _grade
	)


func _effect(words: PackedStringArray) -> String:
	var player: Node2D = Debug.get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if words.is_empty() or player == null:
		return "Needs an effect ID and a player"
	Events.fx.effect_requested.emit(
		StringName(words[0]),
		player.global_position,
		LevelBody.level_of(player),
		{"direction": player.global_transform.x}
	)
	return "Showed %s" % words[0]


func _effects(_words: PackedStringArray) -> String:
	var lines: PackedStringArray = [
		"Known: %s" % ", ".join(Content.registry(&"effects").ids().map(str))
	]
	for node: Node in Debug.get_tree().root.find_children("*", "ArtEffects", true, false):
		lines.append("Missing: %s" % ", ".join((node as ArtEffects).missing.keys().map(str)))
	return "\n".join(lines)


func _grade(words: PackedStringArray) -> String:
	var stacks: Array[Node] = Debug.get_tree().get_nodes_in_group(PostStack.GROUP)
	if stacks.is_empty():
		return "No screen effects here"
	var wanted: StringName = StringName(words[0]) if not words.is_empty() else &""
	if wanted != &"" and not PostGrade.exists(wanted):
		return "Unknown grade. Known: %s" % ", ".join(PostGrade.names())
	for stack: Node in stacks:
		(stack as PostStack).forced_grade = wanted
	return "Grade: %s" % (words[0] if not words.is_empty() else "by the clock")
