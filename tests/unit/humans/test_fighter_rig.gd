extends GutTest


func _definition() -> ArtRigDef:
	return Content.registry(&"rigs").get_def(&"rig.human") as ArtRigDef


func _frame(key: StringName, phase: float) -> PackedVector3Array:
	var frame := PackedVector3Array()
	var rig := _definition()
	frame.resize(rig.targets.size())
	rig.clips[key].add_to(frame, phase, 1)
	return frame


func test_boot_motion_cancels_travel_under_every_gait() -> void:
	for key: StringName in [&"walk", &"run", &"flee", &"patrol", &"crouch_walk"]:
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
	assert_gte(_definition().clips.size(), 33)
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


func test_both_builds_keep_the_weapon_and_uniform_on_one_skeleton() -> void:
	var rig := HumanRig.new()
	rig.rig_id = &"rig.human"
	add_child_autofree(rig)
	rig.hold(&"hand_r", &"sprite.weapons.rifle")
	var hand := rig.socket(&"hand_r")
	var uniforms := {}
	for look: StringName in [&"scavenger", &"gunman", &"trooper", &"acolyte", &"ferryman"]:
		rig.outfit(look, false)
		var build := rig._body.scale
		rig.outfit(look, true)
		rig.advance(.1)
		assert_ne(build, rig._body.scale)
		assert_same(hand, rig._held[&"hand_r"].get_parent())
		var shirt := rig.socket(&"torso") as Sprite2D
		assert_true(shirt.visible)
		uniforms[shirt.texture] = true
		assert_eq(shirt.get_child_count(), 1)
	assert_eq(uniforms.size(), 5)


func test_acolyte_stabs_on_the_same_windup_as_the_old_swing() -> void:
	var rig := HumanRig.new()
	rig.rig_id = &"rig.human"
	add_child_autofree(rig)
	rig.outfit(&"acolyte", true)
	rig.swing(&"attack_light", .38, .4)
	rig.advance(.38)
	assert_eq(rig._action, &"stab")
	assert_almost_eq(rig._action_share, rig.def.clips[&"stab"].strike, .001)
