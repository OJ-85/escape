extends Node
## Looks down on the machine yard. `params` may give the "hour".

const YARD: PackedScene = preload("res://game/industrial/sandbox/machine_yard.tscn")


func golden_setup(params: Dictionary) -> void:
	var sandbox: Sandbox = YARD.instantiate()
	sandbox.start_hour = params.get("hour", 12.0)
	sandbox.spawn_player = false
	sandbox.show_hud = false
	add_child(sandbox)
	WorldStreamer.current(get_tree()).load_now(Vector2.ZERO)
	var camera: Camera2D = Camera2D.new()
	add_child(camera)
	camera.make_current()
	for crane: IndustrialCrane in get_tree().get_nodes_in_group(IndustrialCrane.GROUP):
		crane.cycle.place = 0.4
	for spark: IndustrialSpark in sandbox.find_children("*", "IndustrialSpark", true, false):
		spark.set_physics_process(false)
