extends GutTest


func _definition() -> ArtRigDef:
	return Content.registry(&"rigs").get_def(&"rig.crawler") as ArtRigDef


func _pose(key: StringName, phase: float) -> PackedVector3Array:
	var result := PackedVector3Array()
	var rig := _definition()
	result.resize(rig.targets.size())
	rig.clips[key].add_to(result, phase, 1)
	return result


func test_grab_warns_first_with_one_hand_then_both_before_moving_the_head() -> void:
	var targets := _definition().targets
	var first := _pose(&"grab", .15)
	var both := _pose(&"grab", .25)
	assert_gt(first[targets[&"hand_l"]].x, Units.m(.064))
	assert_eq(first[targets[&"hand_r"]], Vector3.ZERO)
	assert_gt(both[targets[&"hand_r"]].x, Units.m(.038))
	assert_eq(both[targets[&"head"]], Vector3.ZERO)
	assert_eq(both[targets[&"torso"]], Vector3.ZERO)
	assert_lt(_pose(&"grab", .45)[targets[&"head"]].x, Units.m(-.048))


func test_all_gaits_drag_both_legs() -> void:
	for key: StringName in [&"idle", &"walk", &"run"]:
		for i: int in 65:
			var frame := _pose(key, i / 64.0)
			for leg: StringName in [&"leg_l", &"leg_r"]:
				var angle := frame[_definition().targets[leg]].z
				assert_lt(absf(angle_difference(PI, angle)), deg_to_rad(22))


func test_grip_begins_and_ends_on_the_bite() -> void:
	var target := _definition().targets[&"head"]
	var start := _pose(&"grip", 0)
	var end := _pose(&"grip", 1)
	for i: int in start.size():
		assert_lt(start[i].distance_to(end[i]), .000001)
	assert_eq(_pose(&"grip", 0), _pose(&"thrown_off", 0))
	assert_gt(_pose(&"grip", 0)[target].x, _pose(&"grip", .54)[target].x + Units.m(.08))
	assert_eq(_definition().clips.size(), 24)


func test_long_loops_continue_between_the_strip_samples() -> void:
	for key: StringName in [&"idle", &"search", &"hidden", &"sleep"]:
		var steps := roundi(_definition().clips[key].seconds * 60)
		var previous := _pose(key, 0)
		var still := 0
		for i: int in range(1, steps + 1):
			var current := _pose(key, float(i) / steps)
			still = still + 1 if current == previous else 0
			assert_lt(still, 30, key)
			previous = current
