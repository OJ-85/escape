extends Sandbox
## Looks down on the whole of a den. `den` is its ID, `spot` where the heart lies.


func golden_setup(params: Dictionary) -> void:
	super(params)
	var den: DenDef = (
		Content.registry(&"dens").get_def(StringName(params["den"] as String)) as DenDef
	)
	Content.tuning(&"world").override("stream.load_radius_m", 400.0)
	DenSystem.current(get_tree()).open(den, Vector2.ZERO, params["spot"] as String)
	var map: MapLocation = get_tree().get_nodes_in_group(MapLocation.GROUP)[0] as MapLocation
	var streamer: WorldStreamer = WorldStreamer.current(get_tree())
	streamer.load_now(map.bounds().get_center())
	# Usually the level of the player, whom this picture does not have.
	streamer.call(&"_set_view_level", Layers.Level.BELOW)
	Content.tuning(&"world").clear_overrides()
	var camera: Camera2D = Camera2D.new()
	var room: Vector2 = get_viewport().get_visible_rect().size / map.bounds().size
	camera.zoom = Vector2.ONE * minf(room.x, room.y)
	camera.position = map.bounds().get_center()
	add_child(camera)
	camera.make_current()
	for infected: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		infected.process_mode = Node.PROCESS_MODE_DISABLED
