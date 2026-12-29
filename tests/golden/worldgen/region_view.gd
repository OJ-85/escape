extends Node
## Looks down on a region. `params` may give the "seed", the "hour", the "zoom" and "at": the
## cell in the middle of the picture, the "level" and the "sandbox".

const SANDBOX: String = "res://game/worldgen/sandbox/%s.tscn"


func golden_setup(params: Dictionary) -> void:
	var sandbox: Sandbox = (
		(load(SANDBOX % params.get("sandbox", "region")) as PackedScene).instantiate()
	)
	sandbox.run_seed = int(params.get("seed", 1.0) as float)
	sandbox.start_hour = params.get("hour", 12.0)
	sandbox.spawn_player = false
	sandbox.show_hud = false
	Content.tuning(&"world").override("stream.load_radius_m", 400.0)
	add_child(sandbox)
	Content.tuning(&"world").clear_overrides()
	# Usually the level of the player, whom these pictures do not have.
	var level: Layers.Level = Layers.Level[(params.get("level", "street") as String).to_upper()]
	WorldStreamer.current(get_tree()).call(&"_set_view_level", level)
	var camera: Camera2D = Camera2D.new()
	camera.zoom = Vector2.ONE * (params["zoom"] as float)
	var at: Array = params["at"]
	var corner: Vector2 = (sandbox.get(&"plan") as RegionPlan).def.corner()
	camera.position = corner + Vector2(at[0] as float, at[1] as float) * Units.PER_METRE
	add_child(camera)
	camera.make_current()
	for infected: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		infected.process_mode = Node.PROCESS_MODE_DISABLED
