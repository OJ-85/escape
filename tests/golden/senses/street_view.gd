extends Node
## A street of Millrace as it is in play: sight, light, weather layers and colour grade.
## tools/validate/check_senses.py measures how bright these pictures are. `params` holds the
## "hour", whether the "torch" is on, the "fog", the "place" at whose door the player stands,
## and the "seed" of a run that has this place.

const REGION: PackedScene = preload("res://game/millrace/sandbox/millrace.tscn")


func golden_setup(params: Dictionary) -> void:
	SeenRooms.current().load_state({})
	var sandbox: Sandbox = REGION.instantiate()
	sandbox.add_to_group(LightingSystem.PRESENTED_GROUP)
	sandbox.start_hour = params["hour"] as float
	sandbox.show_hud = false
	sandbox.run_seed = int(params["seed"] as float)
	add_child(sandbox)
	var weather: WeatherSystem = WeatherSystem.new()
	sandbox.add_child(weather)
	sandbox.add_child(PostStack.new())
	weather.hold(params.get("fog", 0.0) as float, 0.0)
	var plan: RegionPlan = sandbox.get("plan")
	var place: RegionPlace = plan.place(StringName(params["place"] as String))
	var at: Vector2 = plan.cell_to_world(place.cell + place.info().exits[0])
	sandbox.player.call(&"place", at, Layers.Level.STREET)
	WorldStreamer.current(get_tree()).load_now(at)
	if params.get("torch", false) as bool:
		TorchLight.of(sandbox.player).switch(true)
	for infected: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		infected.queue_free()
	# Lamps flicker from a random start, which would make every picture differ.
	for lamp: WorldLight in find_children("*", "WorldLight", true, false):
		lamp.flicker = 0.0
		lamp.energy = lamp.brightness
