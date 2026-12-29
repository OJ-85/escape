extends Node
## Looks down on Brennock as laid out from a "seed". `params` may also give the "level", the
## "hour", the "zoom" and "at": the cell in the middle of the picture.

const REGION: PackedScene = preload("res://game/brennock/sandbox/brennock.tscn")


func golden_setup(params: Dictionary) -> void:
	var sandbox: Sandbox = REGION.instantiate()
	sandbox.run_seed = int(params.get("seed", 1.0) as float)
	sandbox.start_hour = params.get("hour", 12.0)
	sandbox.spawn_player = false
	sandbox.show_hud = false
	Content.tuning(&"world").override("stream.load_radius_m", 700.0)
	add_child(sandbox)
	var level: Layers.Level = Layers.Level[(params.get("level", "street") as String).to_upper()]
	# Usually the level of the player, whom these pictures do not have.
	WorldStreamer.current(get_tree()).call(&"_set_view_level", level)
	Content.tuning(&"world").clear_overrides()
	var camera: Camera2D = Camera2D.new()
	camera.zoom = Vector2.ONE * (params["zoom"] as float)
	var at: Array = params["at"]
	camera.position = (sandbox.get(&"plan") as RegionPlan).cell_to_world(
		Vector2i(at[0] as int, at[1] as int)
	)
	add_child(camera)
	camera.make_current()
	for infected: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		infected.process_mode = Node.PROCESS_MODE_DISABLED
	# Lamps flicker from a random start, which would make every picture differ.
	for lamp: WorldLight in find_children("*", "WorldLight", true, false):
		lamp.flicker = 0.0
		lamp.energy = lamp.brightness
