extends GutTest


func _definition() -> ArtRigDef:
	return Content.registry(&"rigs").get_def(&"rig.shrieker") as ArtRigDef


func _frame(key: StringName, phase: float) -> PackedVector3Array:
	var frame := PackedVector3Array()
	var rig := _definition()
	frame.resize(rig.targets.size())
	rig.clips[key].add_to(frame, phase, 1)
	return frame


func test_air_converges_then_expands_and_the_ribs_open_before_contact() -> void:
	var mark := ScreamMark.new()
	assert_false(mark.is_shown())
	mark._breath = .01
	assert_true(mark.is_shown())
	var closed := mark._spread()
	assert_gt(mark._radius(.05), Units.m(2.0))
	assert_gt(mark._radius(.25), mark._radius(.75))
	mark._breath = .64
	assert_gt(mark._spread(), closed + .8)
	mark._screaming = true
	mark._breath = 0.
	assert_true(mark.is_shown())
	assert_lt(mark._radius(.25), mark._radius(.75))
	assert_almost_eq(mark._radius(1.), Units.m(7.), .001)
	mark.free()


func test_special_draws_the_head_back_then_drives_both_hands_forward() -> void:
	var rig := _definition()
	assert_eq(rig.clips.size(), 25)
	for key: StringName in rig.clips:
		assert_false(rig.clips[key]._targets.is_empty(), key)
	var t := rig.clips[&"special"].strike
	var open := _frame(&"special", t * .86)
	var cry := _frame(&"special", t)
	assert_lt(open[rig.targets[&"head"]].x, Units.m(-.09))
	assert_gt(cry[rig.targets[&"head"]].x, Units.m(.19))
	for key: StringName in [&"hand_l", &"hand_r"]:
		var joint := rig.targets[key]
		assert_gt(absf(open[joint].y), Units.m(.32))
		assert_gt(cry[joint].x, open[joint].x + Units.m(.28))


func test_boot_motion_cancels_travel_including_reverse_playback() -> void:
	for key: StringName in [&"walk", &"run", &"climb", &"retreat"]:
		var reverse := key == &"retreat"
		var delta := _definition().clips[key].stride / 32.0 * (-1 if reverse else 1)
		for foot: StringName in [&"leg_l", &"leg_r"]:
			var joint := _definition().targets[foot]
			var last := _frame(key, 1.0 if reverse else 0.0)[joint]
			var contacts := 0
			for i: int in range(1, 33):
				var frame := _frame(key, (32 - i if reverse else i) / 32.0)[joint]
				var dx := frame.x - last.x
				if dx * delta < 0:
					contacts += 1
					assert_almost_eq(dx, -delta, Units.m(.001), key)
				last = frame
			assert_gt(contacts, 4)


func test_long_tracks_move_between_the_32_motion_strip_samples() -> void:
	for key: StringName in [&"idle", &"special", &"sleep", &"search", &"crawl"]:
		var steps := roundi(_definition().clips[key].seconds * 60)
		var previous := _frame(key, 0)
		var still := 0
		for i: int in range(1, steps + 1):
			var current := _frame(key, float(i) / steps)
			still = still + 1 if current == previous else 0
			assert_lt(still, 30, key)
			previous = current
