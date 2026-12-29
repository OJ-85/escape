extends RefCounted
## Console commands of the factions feature.


func _init() -> void:
	Debug.register(&"reputation", "reputation [faction] [change]", "Show or change it", _run)


func _run(words: PackedStringArray) -> String:
	var factions: Factions = Factions.current(Debug.get_tree())
	if factions == null:
		return "There is no world"
	if words.size() > 1:
		var id: StringName = StringName("faction." + words[0].trim_prefix("faction."))
		if not Content.registry(&"factions").has(id):
			return "There is no %s" % id
		factions.change(id, words[1].to_int())
	var lines: PackedStringArray = []
	for id: StringName in Content.registry(&"factions").ids():
		lines.append("%s %d (%s)" % [id, factions.reputation(id), factions.standing(id)])
	return "\n".join(lines)
