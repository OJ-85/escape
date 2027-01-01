extends GutTest


class Sample:
	extends ArtRigDef

	var resolutions: int = 0

	func sheet_id(_clip: StringName, _layer: String, look: String, _half: bool) -> StringName:
		resolutions += 1
		return &"sprite.player.torso" if look == "" else &"sprite.player.leg"


func _rig() -> ArtRig:
	var fixture := Sample.new()
	var data: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://content/rigs/player.json")
	)
	data.frames = "sheet.rigs.fixture"
	data.clips = []
	var modes := {
		"idle": "loop",
		"walk": "gait",
		"attack_light": "strike",
		"dead": "hold",
		"dead_back": "hold",
		"dead_blast": "hold",
		"stagger_back": "once",
		"paired": "paired",
		"aim": "loop",
		"start": "once",
		"stop": "once"
	}
	for key: String in modes:
		var frames: Array = []
		var sockets: Array = []
		for i: int in 3:
			var cell := [8 + 8 * i, 8, 8, 8, -4, -4]
			frames.append({"body": cell, "head": cell, "legs": cell})
			sockets.append(
				{
					"hand_r": [0.5 if i == 1 else 0.1, 0, 0, 1.3],
					"foot_l": [i * 0.02, 0, 0, 0],
					"head": [0, 0, 0, 1.6]
				}
			)
		data.clips.append(
			{
				"name": key,
				"mode": modes[key],
				"fps": 24,
				"frames": frames,
				"sockets": sockets,
				"seconds": 0.2,
				"stride_m": 1.5 if key == "walk" else 0.0,
				"strike": 0.5 if key == "attack_light" else 0.0
			}
		)
	fixture.populate(data)
	var rig := ArtRig.new()
	rig.def = fixture
	add_child_autofree(rig)
	rig.set_process(false)
	return rig


func test_baked_timing_and_sockets() -> void:
	var rig := _rig()
	var hand := rig.socket(&"hand_r")
	rig.hold(&"hand_r", &"sprite.weapons.pipe")
	rig.draw_back(&"attack_light", 0.1)
	rig.advance(0.1)
	rig.swing(&"attack_light", 0.45, 0.3)
	rig.delay_swing(0.15)
	rig.advance(0.58)
	assert_lt(hand.position.x, Units.m(0.5))
	rig.advance(0.021)
	assert_almost_eq(hand.position.x, Units.m(0.5), 0.01)
	assert_eq(hand.get_child_count(), 1)
	rig.advance(0.4)
	assert_eq(rig._action, &"")
	assert_true(rig._film.active)


func test_transitions_legs_look_and_fallback() -> void:
	var rig := _rig()
	rig.velocity = Vector2(Units.m(2.5), 0)
	rig.advance(0.01)
	assert_eq(rig._action, &"start")
	rig.set_stance(&"aim")
	rig.advance(0.2)
	assert_eq(rig._film._legs, &"walk")
	assert_eq(rig._film._animation, &"aim")
	assert_gt(rig.socket(&"foot_l").position.x, 0)
	rig.wear(&"survivor")
	rig.advance(0)
	assert_eq(rig._film._layers[1].texture, Assets.texture(&"sprite.player.leg"))
	rig.take_off()
	rig.advance(0)
	assert_eq(rig._film._layers[1].texture, Assets.texture(&"sprite.player.torso"))
	rig.velocity = Vector2.ZERO
	rig.advance(0.01)
	assert_eq(rig._action, &"stop")
	rig.play(&"shove")
	rig.advance(0.01)
	assert_false(rig._film.active)


func test_directional_reactions_and_pair() -> void:
	var a := _rig()
	var b := _rig()
	a.pair(b, &"paired", &"paired")
	a.advance(0.11)
	b.advance(0.11)
	assert_eq(a._action_share, b._action_share)
	a.react(Vector2.RIGHT, false)
	assert_eq(a._action, &"stagger_back")
	a.react(Vector2.LEFT, true)
	assert_eq(a._action, &"dead")
	a.react(Vector2.RIGHT, true)
	assert_eq(a._action, &"dead_back")
	a.react(Vector2.LEFT, true, true)
	a.advance(1.0)
	assert_eq(a._action, &"dead_blast")
	assert_eq(a._film._index, 2)


func test_half_size_keeps_pivot_and_world_extent() -> void:
	var rig := _rig()
	var layer: Sprite2D = rig._film._layers[0]
	var before := layer.region_rect.size * layer.scale
	var offset := layer.offset * layer.scale
	rig._film.half = true
	rig._film.dress({})
	rig.advance(0.0)
	assert_eq(layer.region_rect.size * layer.scale, before)
	assert_eq(layer.offset * layer.scale, offset)
	var normal := ArtRigDef.new()
	normal.frames = "sheet.rigs.worker"
	assert_eq(normal.sheet_id(&"idle", "head", "", true), &"sheet.rigs.worker.idle.head_web")


func test_first_frame_of_a_cut_eases_the_hand_then_reaches_the_new_pose() -> void:
	for rate: float in [24.0, 60.0]:
		var rig := _rig()
		var hand := rig.socket(&"hand_r")
		var before := hand.position
		rig._film.display(&"aim", 0.33, &"idle", 0.0, 0.0, Vector2.ZERO, 1.0 / rate)
		assert_lt(hand.position.distance_to(before), Units.m(.06))
		rig._film.display(&"aim", 0.33, &"idle", 0.0, 0.0, Vector2.ZERO, .15)
		assert_almost_eq(hand.position.x, Units.m(.5), .01)


func test_survivor_without_a_sheet_keeps_their_own_clothes() -> void:
	var rig := ArtRig.new()
	rig.rig_id = &"rig.player"
	add_child_autofree(rig)
	rig.set_process(false)
	assert_true(rig._film.active)
	rig.wear(&"survivor")
	rig.advance(0.1)
	assert_false(rig._film.active)
	assert_false(rig.socket(&"pack").visible)
	rig.take_off()
	rig.advance(0.1)
	assert_true(rig._film.active)
	assert_true(rig.socket(&"pack").visible)


func test_culled_swing_keeps_contact_time_when_sampling_the_hand() -> void:
	var rig := _rig()
	var hand := rig.socket(&"hand_r")
	rig.hide()
	rig.swing(&"attack_light", .45, .35)
	for step: int in 28:
		rig._process(1.0 / 60)
		rig.advance(0.0)
	assert_almost_eq(hand.position.x, Units.m(.5), .01)


func test_resolve_only_the_sheets_that_change_and_refresh_on_resize() -> void:
	var rig := _rig()
	var fixture := rig.def as Sample
	var film := rig._film
	var body := film._layers[1]
	var first := body.region_rect
	fixture.resolutions = 0
	film.display(&"idle", .33, &"idle", .33, 0., Vector2.ZERO, .2)
	assert_ne(body.region_rect, first)
	assert_eq(fixture.resolutions, 0)
	film.display(&"aim", .33, &"idle", .33, 0., Vector2.ZERO, .2)
	assert_eq(fixture.resolutions, 2)
	film.display(&"aim", .33, &"walk", .33, 0., Vector2.ZERO, .2)
	assert_eq(fixture.resolutions, 3)
	var before := body.region_rect
	film.half = true
	film.display(&"aim", .33, &"walk", .33, 0., Vector2.ZERO, .2)
	assert_eq(body.region_rect.size, before.size * .5)
	assert_eq(fixture.resolutions, 6)
