extends RefCounted
## Console commands for the sky. `weather <fog> <rain>` sets both for a moment; `sky` keeps them.


func _init() -> void:
	Debug.register(
		&"sky", "sky [<fog> <rain> [ash]]", "Hold this weather, or go back to the region's", _sky
	)
	Debug.register(&"lightning", "lightning", "Strike once", _lightning)


func _sky(words: PackedStringArray) -> String:
	var system: WeatherSystem = WeatherSystem.current(Debug.get_tree())
	if system == null:
		return "No run is open"
	if words.size() < 2:
		system.let_go()
		return "The region decides again"
	var ash: float = words[2].to_float() if words.size() > 2 else 0.0
	system.hold(words[0].to_float(), words[1].to_float(), ash)
	system.settle()
	return "Holding fog %s, rain %s, ash %.1f" % [words[0], words[1], ash]


func _lightning(_words: PackedStringArray) -> String:
	var system: WeatherSystem = WeatherSystem.current(Debug.get_tree())
	if system == null:
		return "No run is open"
	system.lightning.strike()
	return "Struck"
