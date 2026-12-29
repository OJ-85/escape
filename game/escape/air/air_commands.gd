extends RefCounted
## Console commands of the Air route.

const ROUTE: StringName = &"route.air"
const READY_FLAGS: Array[StringName] = [
	&"main.air_lead", &"air.looked", &"air.met_pilot", &"air.pilot", &"air.lights"
]


func _init() -> void:
	Debug.register(
		&"air",
		"air [ready|begin|held|fly]",
		"Air route: prepare it, start the last step, end the night, or fly",
		_air
	)


func _air(words: PackedStringArray) -> String:
	var tree: SceneTree = Debug.get_tree()
	var escape: EscapeSystem = EscapeSystem.current(tree)
	var field: AirField = AirField.current(tree)
	if escape == null or field == null:
		return "There is no world"
	match words[0] if not words.is_empty() else "":
		"ready", "begin":
			for flag: StringName in READY_FLAGS:
				QuestLog.current(tree).set_flag(flag)
			escape.refresh()
			escape.choose(ROUTE)
			escape.fill_bag(ROUTE)
			if words[0] == "begin":
				escape.begin(ROUTE)
		"held":
			field.finish_night()
		"fly":
			if field.flight == null:
				field.call(&"_take_off")
	return "%s: %s" % [ROUTE, escape.state_of(ROUTE)]
