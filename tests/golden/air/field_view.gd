extends Node
## Tanner Field in the night of the Air route, as the player sees it: the floodlights are on, the
## parts are fitted, and the work is a third done.

const SANDBOX: PackedScene = preload("res://game/core/sandbox/sandbox.tscn")
const PLACE: PackedScene = preload("res://content/locations/coldwater/tanner_field.tscn")


func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	var sandbox: Sandbox = SANDBOX.instantiate()
	sandbox.add_child(PLACE.instantiate())
	sandbox.start_hour = 23.0
	var at: Array = params["at"]
	sandbox.player_position = Vector2(at[0] as float, at[1] as float) * Units.PER_METRE
	# Sandboxes are bright unless they ask for the light of the game.
	sandbox.add_to_group(LightingSystem.PRESENTED_GROUP)
	add_child(sandbox)
	WorldStreamer.current(get_tree()).load_now(sandbox.player_position)
	for infected: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		infected.queue_free()
	QuestLog.current(get_tree()).set_flag(AirField.LIGHTS)
	var field: AirField = AirField.current(get_tree())
	field.load_state({"held": false, "flown": false, "night": _night()})
	field.helicopter().is_whole = true
	field.set_physics_process(false)


func _night() -> Dictionary:
	var night: AirDefence = AirDefence.new(Rng.fixed(&"golden", &"air"), RunMode.STANDARD)
	night.worked = 110.0
	night.hull = 390.0
	return night.save_state()
