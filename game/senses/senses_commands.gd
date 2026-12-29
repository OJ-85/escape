extends RefCounted
## Console commands for sight, light and weather.


func _init() -> void:
	Debug.register(&"senses", "senses [on|off]", "Show or hide darkness and memory", _senses)
	Debug.register(&"torch", "torch", "Switch a light that needs no torch or battery", _torch)
	Debug.register(&"weather", "weather <fog> <rain>", "Set both from 0 to 1", _weather)


func _senses(words: PackedStringArray) -> String:
	var lighting: LightingSystem = LightingSystem.current(Debug.get_tree())
	if lighting == null:
		return "No world is open"
	if not words.is_empty():
		lighting.presented = words[0] == "on"
	var senses: SensesSystem = SensesSystem.current(Debug.get_tree())
	var place: Vector2 = senses.field.origin
	var light: Vector2 = senses.light_at(place, senses.field.level)
	var parts: PackedStringArray = [
		"shown: %s" % lighting.presented,
		"light here: %.2f, uv %.2f" % [light.x, light.y],
		"player visibility: %.2f" % senses.visibility,
		"fog %.1f, rain %.1f" % [lighting.fog, lighting.rain],
	]
	return "\n".join(parts)


func _torch(_words: PackedStringArray) -> String:
	var player: Node = Debug.get_tree().get_first_node_in_group(Groups.PLAYER)
	var torch: TorchLight = TorchLight.of(player) if player != null else null
	if torch == null:
		return "The player has no torch"
	torch.lend(not torch.enabled)
	return "Torch is %s" % ("on" if torch.enabled else "off")


func _weather(words: PackedStringArray) -> String:
	var lighting: LightingSystem = LightingSystem.current(Debug.get_tree())
	if lighting == null or words.size() != 2:
		return "Usage: weather <fog> <rain>, in a world"
	lighting.set_weather(words[0].to_float(), words[1].to_float())
	return "Fog is %.1f and rain %.1f" % [lighting.fog, lighting.rain]
