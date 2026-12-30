class_name UiRun
extends RefCounted
## What the menus ask of the game flow and of saved games. The flow is the service `flow`,
## and the save service offers `saves_of`. Without them the menus still open, with the
## entries that need them switched off.

const FLOW: StringName = &"flow"
const SLOTS: Array[StringName] = [&"slot_1", &"slot_2", &"slot_3"]
const ANY_SEED: int = -1

## For the next new game only, or ANY_SEED for a world that nobody has seen before.
static var next_seed: int = ANY_SEED

## Stand-ins for screenshots and tests.
static var fake_flow: Object = null
static var fake_saves: Object = null


static func flow() -> Object:
	if fake_flow != null:
		return fake_flow
	return Services.other(FLOW) if Extensions.pick(&"services", FLOW) != null else null


static func can_continue() -> bool:
	return flow() != null and flow().call(&"can_continue") as bool


static func continue_game() -> void:
	flow().call(&"continue_game")


static func load_save(id: StringName) -> void:
	flow().call(&"load_save", id)


## Starts over in a slot. The flow deletes the old run once the new one is saved.
static func new_game(slot: StringName) -> void:
	var run_seed: int = next_seed if next_seed != ANY_SEED else randi()
	next_seed = ANY_SEED
	flow().call(&"new_game", slot, run_seed)


## False when the run could not be written, so that leaving would lose something.
static func save_before_leaving() -> bool:
	if flow() == null or not flow().has_method(&"save_before_leaving"):
		return true
	return flow().call(&"save_before_leaving") as bool


static func open_menu() -> void:
	flow().call(&"open_menu")


## A browser tab is closed by the player, not by the page.
static func can_quit() -> bool:
	return not OS.has_feature("web")


static func quit_game() -> void:
	if flow() != null:
		flow().call(&"quit_game")
	else:
		(Engine.get_main_loop() as SceneTree).quit()


static func delete_run(slot: StringName) -> void:
	_saves().call(&"delete_run", slot)


## Newest first.
static func saves_of(slot: StringName) -> Array:
	return _saves().call(&"saves_of", slot) as Array if _saves() != null else []


static func has_saves() -> bool:
	return SLOTS.any(func(slot: StringName) -> bool: return not saves_of(slot).is_empty())


## Such as "Day 4, 21:00".
static func when(save: Object) -> String:
	var hour: float = save.get(&"hour") as float
	var minute: int = floori(fmod(hour, 1.0) * 60.0)
	var params: Dictionary = {
		"day": save.get(&"day") as int, "time": "%02d:%02d" % [floori(hour), minute]
	}
	return Localization.text(&"ui.saves.when", params)


## Such as "3 h 05 min".
static func playtime(save: Object) -> String:
	var minutes: int = floori((save.get(&"playtime_seconds") as float) / 60.0)
	var params: Dictionary = {"hours": floori(minutes / 60.0), "minutes": "%02d" % (minutes % 60)}
	return Localization.text(&"ui.saves.playtime", params)


static func _saves() -> Object:
	if fake_saves != null:
		return fake_saves
	return Services.save if Services.save.has_method(&"saves_of") else null
