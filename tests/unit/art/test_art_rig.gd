extends GutTest

const FRAME: float = 1.0 / 60.0


func _rig(kind: String) -> ArtRig:
	var scene: PackedScene = load("res://game/art/rig/%s_rig.tscn" % kind)
	var rig: ArtRig = scene.instantiate() as ArtRig
	add_child_autofree(rig)
	rig.set_process(false)
	return rig


func _run(rig: ArtRig, seconds: float) -> void:
	for _frame: int in roundi(seconds / FRAME):
		rig.advance(FRAME)


func test_elbow_keeps_both_lengths() -> void:
	var lengths: Vector2 = Vector2(6.0, 8.0)
	for goal: Vector2 in [Vector2(10, 0), Vector2(3, -9), Vector2(-7, 4)]:
		var elbow: Vector2 = ArtRigArm.elbow_for(Vector2.ZERO, goal, lengths, 1.0)
		assert_almost_eq(elbow.length(), lengths.x, 0.01)
		assert_almost_eq(elbow.distance_to(goal), lengths.y, 0.01)


func test_elbow_points_to_its_side_and_survives_impossible_goals() -> void:
	var lengths: Vector2 = Vector2(6.0, 6.0)
	assert_gt(ArtRigArm.elbow_for(Vector2.ZERO, Vector2(8, 0), lengths, 1.0).y, 0.0)
	assert_lt(ArtRigArm.elbow_for(Vector2.ZERO, Vector2(8, 0), lengths, -1.0).y, 0.0)
	for goal: Vector2 in [Vector2.ZERO, Vector2(500, 0)]:
		assert_true(ArtRigArm.elbow_for(Vector2.ZERO, goal, lengths, 1.0).is_finite())


func test_every_rig_uses_existing_art_and_animations() -> void:
	for content: ContentDef in Content.registry(&"rigs").all():
		var def: ArtRigDef = content as ArtRigDef
		for piece: Dictionary in def.parts:
			assert_true(
				Assets.has(StringName(piece["sprite"] as String)), piece["sprite"] as String
			)
		for arm: Dictionary in def.arms:
			assert_true(Assets.has(StringName(arm["upper"] as String)))
			assert_true(Assets.has(StringName(arm["lower"] as String)))
		for animation: StringName in [&"idle", &"walk", &"run", &"stagger", &"dead"]:
			assert_has(def.clips, animation, String(def.id))


func test_loops_end_where_they_begin() -> void:
	for content: ContentDef in Content.registry(&"rigs").all():
		var def: ArtRigDef = content as ArtRigDef
		for animation: StringName in def.clips:
			var clip: ArtRigAnimation = def.clips[animation]
			if not clip.loops():
				continue
			var first: PackedVector3Array = []
			first.resize(def.targets.size())
			var last: PackedVector3Array = first.duplicate()
			clip.add_to(first, 0.0, 1.0)
			clip.add_to(last, 1.0, 1.0)
			for index: int in first.size():
				var gap: float = first[index].distance_to(last[index])
				assert_almost_eq(gap, 0.0, 0.001, "%s %s" % [def.id, animation])


func test_legs_swing_in_turn_when_walking() -> void:
	var rig: ArtRig = _rig("player")
	rig.velocity = Vector2(Units.m(2.5), 0)
	var widest: float = 0.0
	for _frame: int in 90:
		rig.advance(FRAME)
		var gap: float = rig.socket(&"leg_l").position.x - rig.socket(&"leg_r").position.x
		widest = maxf(widest, absf(gap))
	assert_gt(widest, Units.m(0.2))


func test_action_ends_and_hold_stays() -> void:
	var rig: ArtRig = _rig("husk")
	var rest: Vector2 = rig.socket(&"head").position
	rig.play(&"stagger", 0.3)
	_run(rig, 0.1)
	assert_gt(rig.socket(&"head").position.distance_to(rest), 1.0)
	_run(rig, 0.5)
	assert_lt(rig.socket(&"head").position.distance_to(rest), 1.5)
	rig.play(&"dead")
	_run(rig, 3.0)
	assert_gt(absf(rig.socket(&"head").rotation), 0.8)


func test_states_play_stances_and_actions() -> void:
	var rig: ArtRig = _rig("sprinter")
	_run(rig, 0.5)
	var idle: Vector2 = rig.socket(&"hand_l").position
	rig.show_state(3)
	_run(rig, 1.0)
	assert_lt(rig.socket(&"hand_l").position.x, idle.x - 4.0, "it hunts with its arms back")
	rig.show_state(1)
	_run(rig, 1.0)
	assert_lt(rig.socket(&"hand_l").position.distance_to(idle), 2.0)


func test_held_sprite_follows_and_leaves_the_hand() -> void:
	var rig: ArtRig = _rig("player")
	rig.hold(&"hand_r", &"sprite.weapons.pipe")
	assert_eq(rig.socket(&"hand_r").get_child_count(), 1)
	rig.hold(&"hand_r", &"")
	await wait_physics_frames(2)
	assert_eq(rig.socket(&"hand_r").get_child_count(), 0)


func test_flinch_moves_away_and_settles() -> void:
	var rig: ArtRig = _rig("husk")
	var rest: float = rig.socket(&"torso").position.x
	rig.flinch(Vector2.LEFT)
	_run(rig, 0.05)
	assert_lt(rig.socket(&"torso").position.x, rest - 0.5)
	_run(rig, 1.5)
	assert_almost_eq(rig.socket(&"torso").position.x, rest, 0.8)


func test_unknown_animation_is_reported() -> void:
	var rig: ArtRig = _rig("husk")
	rig.play(&"dance")
	assert_push_error("dance")


func test_other_clothes_come_off_again() -> void:
	var rig: ArtRig = _rig("player")
	var torso: Sprite2D = rig.socket(&"torso") as Sprite2D
	var pack: Sprite2D = rig.socket(&"pack") as Sprite2D
	var own: Texture2D = torso.texture
	rig.wear(&"survivor")
	assert_ne(torso.texture, own)
	assert_false(pack.visible, "this look has no pack")
	rig.take_off()
	assert_eq(torso.texture, own)
	assert_true(pack.visible)
