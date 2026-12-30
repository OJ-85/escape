extends SceneTree
## Run with the pack of a Steam build: the library is in it and has everything the game calls.

const PLATFORM: String = "res://game/platform/steam/steam_platform.gd"


func _init() -> void:
	if not Engine.has_singleton("Steam"):
		push_error("The Steam library did not load")
		quit(1)
		return
	var steam: Object = Engine.get_singleton("Steam")
	var needed: Dictionary = (load(PLATFORM) as GDScript).get_script_constant_map()
	var missing: Array[StringName] = []
	for method: StringName in needed["METHODS"]:
		if not steam.has_method(method):
			missing.append(method)
	for its_signal: StringName in needed["SIGNALS"]:
		if not steam.has_signal(its_signal):
			missing.append(its_signal)
	if missing.is_empty():
		print("STEAM LIBRARY OK")
	else:
		push_error("The Steam library has no %s" % ", ".join(missing))
	quit(0 if missing.is_empty() else 1)
