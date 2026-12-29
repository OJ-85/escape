extends RefCounted
## Console commands for the systems in game/core.


func _init() -> void:
	Debug.register(&"time", "time [hour]", "Show the time, or move on to an hour", _time)
	Debug.register(&"timescale", "timescale <x>", "Speed of the in-game clock", _timescale)
	Debug.register(&"seed", "seed [number]", "Show or set the run seed", _seed)
	Debug.register(&"save", "save [slot]", "Save the game", _save)
	Debug.register(&"load", "load [slot]", "Load a save", _load)
	Debug.register(&"sandbox", "sandbox [name]", "Open a sandbox, or list them", _sandbox)
	Debug.register(&"content", "content", "Count definitions of every kind", _content)
	Debug.register(&"noise", "noise <id>", "Make a noise at the player", _noise)
	Debug.register(&"quit", "quit", "Leave the game", _quit)


func _time(words: PackedStringArray) -> String:
	if not words.is_empty():
		GameClock.advance_to_hour(words[0].to_float())
	var hour: float = GameClock.hour()
	var minutes: int = floori(fposmod(hour, 1.0) * 60.0)
	return "Day %d, %02d:%02d, %s" % [GameClock.day(), floori(hour), minutes, GameClock.phase()]


func _timescale(words: PackedStringArray) -> String:
	if not words.is_empty():
		GameClock.time_scale = maxf(words[0].to_float(), 0.0)
	return "Clock speed %s" % GameClock.time_scale


func _seed(words: PackedStringArray) -> String:
	if not words.is_empty():
		Rng.seed_run(words[0].to_int())
	return "Seed %d" % Rng.run_seed


func _save(words: PackedStringArray) -> String:
	return "Saved" if Services.save.save_game(_slot(words)) else "Could not save"


func _load(words: PackedStringArray) -> String:
	return "Loaded" if Services.save.load_game(_slot(words)) else "No such save"


func _slot(words: PackedStringArray) -> StringName:
	return StringName(words[0]) if not words.is_empty() else &"debug"


func _sandbox(words: PackedStringArray) -> String:
	if words.is_empty():
		return "\n".join(SandboxIndex.all().keys())
	var path: String = SandboxIndex.find(words[0])
	if path == "":
		return "No such sandbox"
	Debug.get_tree().change_scene_to_file(path)
	return "Opening %s" % path


func _content(_words: PackedStringArray) -> String:
	var lines: PackedStringArray = []
	for kind: StringName in Content.kinds():
		lines.append("%s: %d" % [kind, Content.registry(kind).size()])
	lines.append("asset IDs without a file: %d" % Content.missing_assets.size())
	return "\n".join(lines)


func _noise(words: PackedStringArray) -> String:
	var player: Node = Debug.get_tree().get_first_node_in_group(Groups.PLAYER)
	if words.is_empty() or player == null or NoiseEmitter.of(player) == null:
		return "Needs a noise ID and a player"
	NoiseEmitter.of(player).emit_noise(StringName(words[0]))
	return "Made %s" % words[0]


func _quit(_words: PackedStringArray) -> String:
	Debug.get_tree().quit()
	return "Bye"
