extends RefCounted
## Console command of the heists.

const USAGE: String = "heist [<heist> | won | lost]"


func _init() -> void:
	Debug.register(&"heist", USAGE, "Begin a heist here, or end the one that runs", _run)


func _run(words: PackedStringArray) -> String:
	var system: HeistSystem = HeistSystem.current(Debug.get_tree())
	if system == null:
		return "No world is open"
	if words.is_empty():
		var ids: PackedStringArray = []
		for def: ContentDef in Content.registry(HeistDef.KIND).all():
			ids.append("%s %s" % [def.id, system.state_of(def.id)])
		return "\n".join(ids)
	if words[0] in ["won", "lost"]:
		system.finish(StringName(words[0]))
		return "Over"
	var id: StringName = StringName("heist." + words[0].trim_prefix("heist."))
	if not Content.registry(HeistDef.KIND).has(id):
		return "There is no %s" % id
	system.begin(id)
	return "Go"
