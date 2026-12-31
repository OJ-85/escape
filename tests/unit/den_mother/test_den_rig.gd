extends GutTest


func _mother() -> DenMotherRig:
	var scene := load("res://game/bosses/den_mother/den_mother_rig.tscn") as PackedScene
	var rig := scene.instantiate() as DenMotherRig
	add_child_autofree(rig)
	return rig


func _definition() -> ArtRigDef:
	return Content.registry(&"rigs").get_def(&"rig.den_mother") as ArtRigDef


func _frame(key: StringName, phase: float) -> PackedVector3Array:
	var frame := PackedVector3Array()
	var rig := _definition()
	frame.resize(rig.targets.size())
	rig.clips[key].add_to(frame, phase, 1)
	return frame


func test_shell_breaks_in_thirds_and_the_wall_opening_is_independent() -> void:
	var rig := _mother()
	rig.display(.68, false, false, .3)
	assert_eq(rig.shell.phase, 0)
	rig.display(2.0 / 3, true, false, .3)
	assert_eq(rig.shell.phase, 1)
	assert_eq(rig.shell.light, 1.)
	rig.display(.36, false, true, .3)
	assert_eq(rig.shell.phase, 1)
	assert_eq(rig.shell.split, 1.)
	rig.display(1.0 / 3, false, false, .3)
	assert_eq(rig.shell.phase, 2)
	assert_eq(rig.shell.split, 0.)
	rig.display(1., false, false, .3)
	assert_eq(rig.shell.phase, 0)


func test_boot_motion_cancels_travel_during_the_charge() -> void:
	for key: StringName in [&"walk", &"run", &"special"]:
		var delta := _definition().clips[key].stride / 32.0
		for foot: StringName in [&"leg_l", &"leg_r"]:
			var joint := _definition().targets[foot]
			var last := _frame(key, 0.0)[joint]
			var contacts := 0
			for i: int in range(1, 33):
				var frame := _frame(key, i / 32.0)[joint]
				var dx := frame.x - last.x
				if dx * delta < 0:
					contacts += 1
					assert_almost_eq(dx, -delta, Units.m(.001), key)
				last = frame
			assert_gt(contacts, 4)


func test_long_tracks_move_between_the_32_motion_strip_samples() -> void:
	assert_eq(_definition().clips.size(), 31)
	for key: StringName in _definition().clips:
		assert_false(_definition().clips[key]._targets.is_empty(), key)
		var steps := roundi(_definition().clips[key].seconds * 60)
		var previous := _frame(key, 0)
		var still := 0
		for i: int in range(1, steps + 1):
			var current := _frame(key, float(i) / steps)
			still = still + 1 if current == previous else 0
			assert_lt(still, 30, key)
			previous = current


func test_the_last_pose_does_not_keep_breathing() -> void:
	var rig := _mother()
	rig.show_state(Infected.State.DEAD)
	rig.advance(6.)
	var last := rig.socket(&"torso").transform
	rig.advance(1.)
	assert_eq(rig.socket(&"torso").transform, last)


func test_freeing_a_preview_before_ready_leaves_no_drawing_nodes() -> void:
	for kind: String in ["den_mother", "den_brood"]:
		var scene := load("res://game/bosses/den_mother/%s_rig.tscn" % kind) as PackedScene
		var initial := Node.get_orphan_node_ids().size()
		scene.instantiate().free()
		assert_eq(Node.get_orphan_node_ids().size(), initial, kind)
