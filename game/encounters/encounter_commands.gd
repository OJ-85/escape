extends RefCounted
## Console command of the encounters feature.


func _init() -> void:
	Debug.register(
		&"encounter", "encounter [<id> | clear]", "List, set up or clear away encounters", _run
	)


func _run(words: PackedStringArray) -> String:
	var director: EncounterDirector = EncounterDirector.current(Debug.get_tree())
	if director == null or director.ground() == null:
		return "There are no encounters outside a region"
	if words.is_empty():
		var now: String = String(director.stage.def.id) if director.stage != null else "none"
		var wait: float = director.picker.next_at - GameClock.total_minutes()
		var ids: Array[StringName] = Content.registry(EncounterPicker.KIND).ids()
		return "Now: %s. Next in %d minutes.\n%s" % [now, maxf(wait, 0.0), "\n".join(ids)]
	if words[0] == "clear":
		director.clear()
		return "Cleared away"
	var id: StringName = StringName("encounter." + words[0].trim_prefix("encounter."))
	if not Content.registry(EncounterPicker.KIND).has(id):
		return "There is no %s" % id
	var def: EncounterDef = Content.registry(EncounterPicker.KIND).get_def(id) as EncounterDef
	return "%s is ahead" % id if director.begin(def) else "No room here"
