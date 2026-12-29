extends DenSandbox
## A place in a den. `cell` is where the player stands, `look` the angle in degrees, `lit`
## throws the breakers and `torch` switches the torch on.


func golden_setup(params: Dictionary) -> void:
	super(params)
	var at: Array = params["cell"]
	var place: MapLocation = get_tree().get_nodes_in_group(MapLocation.GROUP)[0] as MapLocation
	player.global_position = place.cell_to_world(
		Vector2i(int(at[0] as float), int(at[1] as float))
	)
	player.rotation_degrees = params["look"] as float
	WorldStreamer.current(get_tree()).load_now(player.global_position)
	for camera: Node in player.find_children("*", "Camera2D", true, false):
		(camera as Camera2D).reset_smoothing()
	if params.get("lit", false) as bool:
		Debug.execute("den light")
	TorchLight.of(player).switch(params.get("torch", true) as bool)
