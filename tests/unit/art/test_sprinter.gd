extends GutTest


func _definition() -> ArtRigDef:
	return Content.registry(&"rigs").get_def(&"rig.sprinter") as ArtRigDef


func _pose(clip: StringName, phase: float) -> PackedVector3Array:
	var rig := _definition()
	var result := PackedVector3Array()
	result.resize(rig.targets.size())
	rig.clips[clip].add_to(result, phase, 1)
	return result


func test_both_feet_hold_during_each_contact() -> void:
	var rig := _definition()
	for key: StringName in [&"walk", &"run", &"climb"]:
		var stride := rig.clips[key].stride
		for leg: StringName in [&"leg_l", &"leg_r"]:
			var index := rig.targets[leg]
			var planted := 0
			var previous := _pose(key, 0)[index]
			for i: int in range(1, 33):
				var current := _pose(key, i / 32.0)[index]
				var travel := current.x - previous.x
				if travel < 0:
					planted += 1
					assert_almost_eq(travel, -stride / 32.0, Units.m(.001), key)
				previous = current
			assert_gt(planted, 4)
			assert_lt(planted, 17)
			assert_eq(_pose(key, 0)[index], _pose(key, 1)[index])


func test_the_head_falls_twice_and_further_on_the_bad_side() -> void:
	var head := _definition().targets[&"head"]
	var first := _pose(&"run", .125)[head]
	var second := _pose(&"run", .65625)[head]
	assert_gt(first.x, _pose(&"run", .25)[head].x + Units.m(.07))
	assert_gt(second.x, first.x)
	assert_lt(first.y, 0.)
	assert_gt(second.y, 0.)
	assert_gt(second.x, _pose(&"run", .78125)[head].x + Units.m(.06))


func test_skid_braces_one_foot_and_vault_pulls_both_back() -> void:
	var rig := _definition()
	var brace := _pose(&"skid", .54)
	var tuck := _pose(&"vault", .55)
	assert_gt(brace[rig.targets[&"leg_l"]].x, Units.m(.24))
	assert_lt(brace[rig.targets[&"torso"]].x, 0.)
	for leg: StringName in [&"leg_l", &"leg_r"]:
		assert_lt(tuck[rig.targets[leg]].x, Units.m(-.2))
	assert_eq(_pose(&"vault", 1), _pose(&"skid", 1))


func test_sprinter_wardrobe_and_clip_coverage() -> void:
	var rig := _definition()
	assert_eq(rig.clips.size(), 32)
	var styles: Dictionary = {}
	for i: int in 400:
		var actor := rig.wardrobe.pick("courtyard." + str(i), rig.targets)
		assert_eq(actor.looks.torso, actor.looks.arm_upper)
		styles[str(actor.layers())] = true
	assert_eq(styles.size(), 4 * 3 * 2)
	for key: StringName in rig.clips:
		assert_false(rig.clips[key]._targets.is_empty(), key)


func test_slow_clips_move_between_strip_samples() -> void:
	for key: StringName in [&"idle", &"sleep", &"search", &"feed", &"crawl", &"arm_lost"]:
		var steps := roundi(_definition().clips[key].seconds * 60)
		var previous := _pose(key, 0)
		var still := 0
		for i: int in range(1, steps + 1):
			var current := _pose(key, float(i) / steps)
			still = still + 1 if current == previous else 0
			assert_lt(still, 30, key)
			if key == &"crawl":
				for leg: StringName in [&"leg_l", &"leg_r"]:
					assert_lt(current[_definition().targets[leg]].x, Units.m(-.2))
			previous = current
