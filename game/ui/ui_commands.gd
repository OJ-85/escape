extends RefCounted
## Console commands of the interface.


func _init() -> void:
	Debug.register(&"toast", "toast <text key>", "Show a notification", _toast)
	Debug.register(&"subtitle", "subtitle <speaker key> <text key>", "Show a subtitle", _subtitle)
	Debug.register(&"viral", "viral <0-100>", "Set the player's Viral Load", _viral)
	Debug.register(&"glyphs", "glyphs <keyboard|gamepad>", "Show prompts for a device", _glyphs)


func _toast(words: PackedStringArray) -> String:
	if words.is_empty():
		return "Needs a text key"
	Events.ui.toast_requested.emit(StringName(words[0]), {})
	return "Shown"


func _subtitle(words: PackedStringArray) -> String:
	if words.size() < 2:
		return "Needs a speaker and a text key"
	Events.ui.subtitle_requested.emit(StringName(words[0]), StringName(words[1]), 5.0)
	return "Shown"


func _viral(words: PackedStringArray) -> String:
	var player: Node = Debug.get_tree().get_first_node_in_group(Groups.PLAYER)
	if words.is_empty() or player == null:
		return "Needs an amount and a player"
	var meter: MeterComponent = MeterComponent.of(player, MeterComponent.VIRAL_LOAD)
	meter.value = words[0].to_float()
	return "Viral Load is %d" % roundi(meter.value)


func _glyphs(words: PackedStringArray) -> String:
	if words.is_empty():
		return "Needs keyboard or gamepad"
	if words[0] == "gamepad":
		UiService.current().use_gamepad(0)
	else:
		UiService.current().use_keyboard()
	return "Prompts for %s" % words[0]
