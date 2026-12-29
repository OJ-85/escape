extends RefCounted
## Console commands of the player feature.

const CHEAT: StringName = &"cheat"

var _speed_factor: float = 1.0


func _init() -> void:
	Debug.register(&"god", "god", "Toggle taking no damage", _god)
	Debug.register(&"tireless", "tireless", "Toggle free stamina", _tireless)
	Debug.register(&"speed", "speed <factor>", "Multiply the player's speed", _speed)
	Debug.register(&"zoom", "zoom <factor>", "Multiply the camera's zoom", _zoom)
	Debug.register(&"place", "place <x_m> <y_m> [level]", "Move the player, in metres", _place)


func _player() -> PlayerController:
	return Debug.get_tree().get_first_node_in_group(Groups.PLAYER) as PlayerController


func _god(_words: PackedStringArray) -> String:
	var player: PlayerController = _player()
	if player == null:
		return "There is no player"
	var health: HealthComponent = HealthComponent.of(player)
	health.invulnerable = not health.invulnerable
	return "God mode is %s" % ("on" if health.invulnerable else "off")


func _tireless(_words: PackedStringArray) -> String:
	var player: PlayerController = _player()
	if player == null:
		return "There is no player"
	if player.modifiers.stamina_cost.has(_nothing):
		player.modifiers.stamina_cost.erase(_nothing)
		return "Stamina costs are back"
	player.modifiers.stamina_cost.append(_nothing)
	return "Stamina is free"


func _speed(words: PackedStringArray) -> String:
	var player: PlayerController = _player()
	if player == null or words.is_empty() or not words[0].is_valid_float():
		return "Usage: speed <factor>, with a player in play"
	_speed_factor = words[0].to_float()
	if not player.speed_modifiers.has(_cheat_speed):
		player.speed_modifiers.append(_cheat_speed)
	return "Speed is times %s" % words[0]


func _zoom(words: PackedStringArray) -> String:
	var player: PlayerController = _player()
	if player == null or words.is_empty() or not words[0].is_valid_float():
		return "Usage: zoom <factor>, with a player in play"
	player.camera.set_zoom_factor(CHEAT, words[0].to_float())
	return "Zoom is times %s" % words[0]


func _place(words: PackedStringArray) -> String:
	var player: PlayerController = _player()
	if player == null or words.size() < 2:
		return "Usage: place <x_m> <y_m> [level], with a player in play"
	var level: Layers.Level = LevelBody.level_of(player)
	if words.size() > 2:
		if not Layers.LEVEL_NAMES.has(StringName(words[2])):
			return "Levels are below, street and roof"
		level = Layers.level_from_name(StringName(words[2]))
	player.place(Vector2(Units.m(words[0].to_float()), Units.m(words[1].to_float())), level)
	return "The player is at %s, %s" % [words[0], words[1]]


func _nothing() -> float:
	return 0.0


func _cheat_speed() -> float:
	return _speed_factor
