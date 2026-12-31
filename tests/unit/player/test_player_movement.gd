extends GutTest


func test_roll_goes_over_one_shoulder_then_recovers() -> void:
	var rig := Content.registry(&"rigs").get_def(&"rig.player") as ArtRigDef
	var frames: Array = rig.baked[&"dodge"]["sockets"]
	var middle: Dictionary = frames[frames.size() >> 1]
	assert_lt(middle.head[3], middle.foot_l[3])
	assert_gt(absf(middle.head[1]), .1)
	assert_eq(frames.front().head, frames.back().head)
	assert_eq(frames.front().foot_r, frames.back().foot_r)


func test_first_frame_of_reversal_blends_the_run_at_any_phase() -> void:
	var rig := ArtRig.new()
	rig.rig_id = &"rig.player"
	add_child_autofree(rig)
	rig.set_process(false)
	var joints: Array[Node2D] = []
	for key: StringName in [&"hand_l", &"hand_r", &"foot_l", &"foot_r", &"head", &"back"]:
		joints.append(rig.socket(key))
	var count: int = rig.def.baked[&"run"]["frames"].size()
	for hz: float in [24.0, 60.0]:
		for i: int in count:
			var phase := float(i) / count
			rig._film.display(&"run", phase, &"run", phase, 0, Vector2.ZERO, 1)
			var before: Array[Vector2] = []
			for joint: Node2D in joints:
				before.append(joint.position)
			var share := 1.0 / (hz * rig.def.clips[&"turn_fast"].seconds)
			rig._film.display(&"turn_fast", share, &"turn_fast", share, 0, Vector2.ZERO, 1.0 / hz)
			for j: int in joints.size():
				assert_lt(joints[j].position.distance_to(before[j]), Units.m(.06))
