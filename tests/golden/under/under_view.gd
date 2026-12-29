extends UnderSandbox
## A place in the gallery. `cell` is where the player stands, `look` the angle in degrees,
## `blown` how many falls are open, and `front_m` how far the roof has come down.


func golden_setup(params: Dictionary) -> void:
	super(params)
	var system: UnderSystem = UnderSystem.current(get_tree())
	# The console opens it only at the end of the frame.
	system.enter(Vector2.ZERO)
	for number: int in roundi(params.get("blown", 0.0) as float):
		system.note_blown(number + 1)
	var at: Array = params["cell"]
	var place: MapLocation = null
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		place = node as MapLocation
	player.global_position = place.cell_to_world(Vector2i(int(at[0] as float), int(at[1] as float)))
	player.rotation_degrees = params["look"] as float
	WorldStreamer.current(get_tree()).load_now(player.global_position)
	for camera: Node in player.find_children("*", "Camera2D", true, false):
		(camera as Camera2D).reset_smoothing()
	TorchLight.of(player).switch(params.get("torch", true) as bool)
	if not params.get("hud", true) as bool:
		for child: Node in get_children():
			if child is CanvasLayer:
				(child as CanvasLayer).visible = false
	if params.has("front_m"):
		system.collapse.start_at(Units.m(params["front_m"] as float))
		system.collapse.head_start = 100.0
