extends GutTest


func _rig(key: String) -> ArtRig:
	var actor := ArtRig.new()
	actor.rig_id = StringName("rig." + key)
	add_child_autofree(actor)
	actor.set_process(false)
	return actor


func test_grasp_at_every_heading_including_unequal_builds() -> void:
	var hero := _rig("player")
	var contact := StealthTakedown.Contact.new()
	var taken := {
		&"takedown": &"taken_behind",
		&"takedown_blunt": &"taken_behind",
		&"takedown_sleeper": &"taken_sleeper",
		&"takedown_drop": &"taken_drop"
	}
	for key: String in ["husk", "sprinter", "human"]:
		var other := _rig(key)
		other.scale = Vector2(.9, 1.08)
		for move: StringName in taken:
			var response: StringName = taken[move]
			if key == "human" and response == &"taken_sleeper":
				continue
			assert_eq(hero.def.clips[move].seconds, other.def.clips[response].seconds)
			var meet := .84 if response == &"taken_drop" else .31
			for i: int in 24:
				hero.rotation = TAU * i / 24.
				other.rotation = hero.rotation + .7
				other.position = Vector2.from_angle(hero.rotation) * Units.m(1.25)
				var before := other.global_transform
				for t: float in [meet, .86 if meet > .5 else .72]:
					contact.align(
						hero,
						other,
						move,
						response,
						t,
						t,
						StealthTakedown._weight(t, meet),
						&"torso"
					)
					var point := other.socket(&"torso").global_position
					assert_lt(hero.socket(&"hand_l").global_position.distance_to(point), .001)
					assert_eq(before, other.global_transform)
					assert_eq(hero.position, Vector2.ZERO)
				contact.clear()


func test_midway_release_respects_a_new_action_on_either_body() -> void:
	var pair := StealthTakedown.Contact.new()
	var hero := _rig("player")
	var friend := _rig("player")
	friend.position = Vector2(30, 10)
	pair.align(hero, friend, &"rescue", &"rise", .5, .5, 1., &"hand_l")
	assert_true(
		hero.socket(&"hand_l").global_position.is_equal_approx(
			friend.socket(&"hand_l").global_position
		)
	)
	hero.play(&"stagger")
	friend.play(&"dead")
	pair.clear()
	assert_eq(hero._action, &"stagger")
	assert_eq(friend._action, &"dead")
	assert_eq(hero._body.position, Vector2.ZERO)
	assert_eq(friend._body.position, Vector2.ZERO)


func test_first_and_last_steps_at_60_hz_with_a_fast_blade() -> void:
	var hero := _rig("player")
	var victim := _rig("sprinter")
	victim.position = Vector2.RIGHT * Units.m(1.25)
	var pair := StealthTakedown.Contact.new()
	for t: float in [1. / 29., 28. / 29.]:
		pair.align(
			hero,
			victim,
			&"takedown",
			&"taken_behind",
			t,
			t,
			StealthTakedown._weight(t, .31),
			&"torso"
		)
		assert_lt(hero._body.position.length(), Units.m(.06))
		assert_lt(victim._body.position.length(), Units.m(.06))


func test_rescue_keeps_moving_between_strip_samples() -> void:
	var hero := _rig("player")
	var before := Vector2.ZERO
	var still := 0
	for i: int in 120:
		hero.paired_pose(&"rescue", i / 120.)
		var hand := hero.socket(&"hand_l").global_position
		still = still + 1 if hand.is_equal_approx(before) else 0
		assert_lt(still, 30)
		before = hand
