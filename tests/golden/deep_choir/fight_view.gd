extends DenSandbox
## The Deep Choir in the No. 6 mine. `lit` throws the breakers, and `ring_m` shows the crescendo
## that far out.


func golden_setup(params: Dictionary) -> void:
	super(params)
	var place: MapLocation = get_tree().get_nodes_in_group(MapLocation.GROUP)[0] as MapLocation
	player.global_position = place.cell_to_world(Vector2i(19, 6))
	player.rotation_degrees = 25.0
	WorldStreamer.current(get_tree()).load_now(player.global_position)
	for camera: Node in player.find_children("*", "Camera2D", true, false):
		(camera as Camera2D).reset_smoothing()
	TorchLight.of(player).switch(true)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var choir: Infected = node as Infected
		choir.global_position = place.cell_to_world(Vector2i(24, 9))
		choir.rotation_degrees = 205.0
		choir.stagger(60.0)
		if params.has("ring_m"):
			var ring: DeepChoirRing = DeepChoirRing.new()
			ring.setup(choir.behaviour as DeepChoirBehaviour)
			choir.get_parent().add_child(ring)
			ring.global_position = choir.global_position
			ring.radius = Units.m(params["ring_m"] as float)
			ring.set_physics_process(false)
	if params.get("lit", false) as bool:
		Debug.execute("den light")
	HealthComponent.of(player).invulnerable = true
