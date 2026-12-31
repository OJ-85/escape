extends GutTest


func _definition() -> ArtRigDef:
	return Content.registry(&"rigs").get_def(&"rig.husk") as ArtRigDef


func test_a_street_has_varied_clothes_and_nobody_marches_in_step() -> void:
	var rig := _definition()
	var heads: Dictionary = {}
	var legs: Dictionary = {}
	var coats: Dictionary = {}
	var combinations: Dictionary = {}
	var phases: Dictionary = {}
	var builds: Dictionary = {}
	for i: int in 30:
		var actor := rig.wardrobe.pick("millrace." + str(i), rig.targets)
		var looks := actor.layers()
		heads[looks.head] = true
		legs[looks.legs] = true
		coats[looks.body] = true
		combinations[str(looks)] = true
		phases[actor.phase] = true
		builds[actor.build] = true
	assert_eq(heads.size(), 5)
	assert_eq(legs.size(), 3)
	assert_gte(coats.size(), 6)
	assert_gte(combinations.size(), 24)
	assert_eq(phases.size(), 30)
	assert_eq(builds.size(), 30)


func test_the_whole_wardrobe_can_appear_on_the_street() -> void:
	var rig := _definition()
	var coats: Dictionary = {}
	for i: int in 300:
		var actor := rig.wardrobe.pick("millrace." + str(i), rig.targets)
		coats[actor.layers().body] = true
	for look: String in ["", "gown", "flannel", "coat", "worker", "dress", "mill", "river"]:
		assert_true(coats.has(look), look)
	assert_eq(coats.size(), 8)


func test_the_five_heads_fit_each_pose_and_both_resolutions() -> void:
	var rig := _definition()
	assert_eq(rig.baked.size(), 9)
	for clip: StringName in rig.baked:
		for half: bool in [true, false]:
			var seen: Dictionary = {}
			for look: String in ["", "cap", "bald", "grey", "long"]:
				var id := rig.sheet_id(clip, "head", look, half)
				seen[id] = true
				var texture := Assets.texture(id) as CanvasTexture
				assert_not_null(texture)
				assert_not_null(texture.normal_texture)
				assert_not_null(texture.specular_texture)
				var size := texture.get_size() * (2 if half else 1)
				for frame: Dictionary in rig.baked[clip].frames:
					var cell: Array = frame.head
					assert_lte(float(cell[0]) + float(cell[2]), size.x)
					assert_lte(float(cell[1]) + float(cell[3]), size.y)
			assert_eq(seen.size(), 5, clip)


func test_the_hands_take_turns_over_the_head_on_a_ladder() -> void:
	var frames: Array = _definition().baked[&"climb"].sockets
	var first: Dictionary = frames[0]
	var other: Dictionary = frames[frames.size() >> 1]
	assert_gt(first.hand_l[3], first.head[3])
	assert_gt(other.hand_r[3], other.head[3])
	assert_lt(first.hand_r[3], first.head[3])
	assert_lt(other.hand_l[3], other.head[3])


func test_the_slow_walk_and_crawl_are_distinct_from_the_run() -> void:
	var rig := _definition()
	assert_eq(rig.gait_at(.45).high, &"shamble")
	assert_eq(rig.gait_at(1.0).high, &"walk")
	assert_eq(rig.gait_at(3.0).high, &"run")
	assert_eq(rig.clips.size(), 28)
	for clip: StringName in rig.clips:
		assert_false(rig.clips[clip]._targets.is_empty(), clip)


func test_slow_loops_keep_moving_between_the_32_strip_samples() -> void:
	var rig := _definition()
	for track: StringName in [&"arm_lost", &"crawl", &"feed", &"reach", &"search", &"sleep"]:
		var clip := rig.clips[track]
		var steps := roundi(60 * clip.seconds)
		var previous := PackedVector3Array()
		var still := 0
		var longest := 0
		for i: int in steps:
			var pose := PackedVector3Array()
			pose.resize(rig.targets.size())
			clip.add_to(pose, float(i) / steps, 1)
			still = still + 1 if pose == previous else 0
			longest = maxi(longest, still)
			previous = pose
		assert_lt(longest, 30, track)


func test_dragging_legs_never_step_past_the_hips() -> void:
	var rig := _definition()
	var crawl := rig.clips[&"crawl"]
	for i: int in 65:
		var pose := PackedVector3Array()
		pose.resize(rig.targets.size())
		crawl.add_to(pose, i / 64.0, 1)
		for foot: StringName in [&"leg_l", &"leg_r"]:
			var offset := pose[rig.targets[foot]]
			assert_lt(offset.x, Units.m(-.2))
			assert_lt(absf(angle_difference(PI, offset.z)), deg_to_rad(15))
