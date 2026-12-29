extends Sandbox
## Four weak roofs side by side, from sound to fallen in.

const STRAINS: Array[float] = [0.0, 0.4, 0.8, 1.0]


func golden_setup(_params: Dictionary) -> void:
	spawn_player = false
	show_hud = false
	for index: int in STRAINS.size():
		var roof: DowntownWeakRoof = DowntownWeakRoof.new()
		roof.setup(StringName("golden.roof_%d" % index), Vector2(5, 4))
		world.spawn(roof, Vector2(index * 6.0 - 9.0, 0) * Units.PER_METRE, Layers.Level.STREET)
		roof.load_state({"strain": STRAINS[index], "open": STRAINS[index] >= 1.0})
		roof.set_physics_process(false)
	var camera: Camera2D = Camera2D.new()
	add_child(camera)
	camera.make_current()
