extends DenSandbox
## The Foreman on the cracking floor. He is about to slam the ground.


func golden_setup(params: Dictionary) -> void:
	super(params)
	var place: MapLocation = get_tree().get_nodes_in_group(MapLocation.GROUP)[0] as MapLocation
	player.global_position = place.cell_to_world(Vector2i(24, 18))
	player.rotation_degrees = -10.0
	WorldStreamer.current(get_tree()).load_now(player.global_position)
	for camera: Node in player.find_children("*", "Camera2D", true, false):
		(camera as Camera2D).reset_smoothing()
	TorchLight.of(player).switch(true)
	Debug.execute("den light")
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var boss: Infected = node as Infected
		if boss.def_id != &"enemy.foreman":
			continue
		boss.global_position = place.cell_to_world(Vector2i(28, 17))
		boss.rotation_degrees = 160.0
		boss.perception.alert_to(player)
		(boss.behaviour as ForemanBehaviour).start_special()
	# Lamps flicker from a random start, which would make every picture differ.
	for lamp: WorldLight in find_children("*", "WorldLight", true, false):
		lamp.flicker = 0.0
	HealthComponent.of(player).invulnerable = true
