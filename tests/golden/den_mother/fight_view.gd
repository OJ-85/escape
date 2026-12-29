extends DenSandbox
## The Den Mother in the gym. `lit` throws the breakers, `brood` shows her young.


func golden_setup(params: Dictionary) -> void:
	super(params)
	var place: MapLocation = get_tree().get_nodes_in_group(MapLocation.GROUP)[0] as MapLocation
	player.global_position = place.cell_to_world(Vector2i(22, 11))
	player.rotation_degrees = -20.0
	WorldStreamer.current(get_tree()).load_now(player.global_position)
	for camera: Node in player.find_children("*", "Camera2D", true, false):
		(camera as Camera2D).reset_smoothing()
	TorchLight.of(player).switch(true)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var mother: Infected = node as Infected
		mother.global_position = place.cell_to_world(Vector2i(26, 9))
		mother.rotation_degrees = 155.0
		mother.stagger(60.0)
	if params.get("lit", false) as bool:
		Debug.execute("den light")
	HealthComponent.of(player).invulnerable = true
