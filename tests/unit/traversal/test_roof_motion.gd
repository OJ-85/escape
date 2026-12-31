extends GutTest


func test_every_move_has_a_different_pose_and_a_puppet_track_for_disguises() -> void:
	var rig := Content.registry(&"rigs").get_def(&"rig.player") as ArtRigDef
	var seen: Array[StringName] = []
	for move: StringName in TraversalComponent.POSES:
		var pose := TraversalComponent.POSES[move]
		assert_false(seen.has(pose), move)
		assert_ne(pose, &"shove")
		assert_true(rig.clips.has(pose), move)
		assert_false(rig.clips[pose]._targets.is_empty(), move)
		seen.append(pose)
	assert_eq(seen.size(), 9)


func test_the_leading_foot_clears_the_trailing_one_over_the_gap() -> void:
	var rig := Content.registry(&"rigs").get_def(&"rig.player") as ArtRigDef
	var poses: Array = rig.baked[&"jump"]["sockets"]
	var apex: Dictionary = poses[poses.size() >> 1]
	assert_gt(apex.foot_l[0] - apex.foot_r[0], 1.0)
	assert_gt(apex.foot_l[3], .22)
	assert_gt(apex.foot_r[3], .22)


func test_one_piece_legs_stay_attached_in_the_survivor_outfit() -> void:
	var rig := ArtRig.new()
	rig.rig_id = &"rig.player"
	add_child_autofree(rig)
	rig.wear(&"survivor")
	rig.set_process(false)
	var torso := rig.socket(&"torso")
	var left := rig.socket(&"leg_l")
	var right := rig.socket(&"leg_r")
	var worst := 0.0
	for pose: StringName in (
		TraversalComponent.POSES.values()
		+ [&"window", &"vault_slow", &"land", &"land_hard", &"slip"]
	):
		for tick: int in 33:
			rig._pose.fill(Vector3.ZERO)
			rig.def.clips[pose].add_to(rig._pose, tick / 32.0, 1.0)
			rig._apply_pose()
			worst = maxf(worst, torso.position.distance_to(left.position))
			worst = maxf(worst, torso.position.distance_to(right.position))
	assert_lt(worst, Units.m(.21))
