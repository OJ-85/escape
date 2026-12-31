extends GutTest


func test_every_blow_reaches_its_strike_at_the_end_of_windup() -> void:
	var rig := ArtRig.new()
	rig.rig_id = &"rig.player"
	add_child_autofree(rig)
	rig.set_process(false)
	var look := PlayerLook.new()
	autofree(look)
	look._rig = rig
	look._melee = MeleeAttacker.new()
	autofree(look._melee)
	var lights: Array[StringName] = []
	for family: StringName in [&"knife", &"pipe", &"axe", &"hammer", &"spear"]:
		var moves := MeleeMoveset.tuned(family)
		look._melee.moveset = moves
		var light := look._clip_of(&"light")
		assert_false(lights.has(light), family)
		lights.append(light)
		for move: StringName in PlayerLook.CLIPS:
			look._on_move_started(move)
			var clip := rig.def.clips[look._clip_of(move)]
			rig.advance(moves.number(move, "windup_seconds"))
			assert_almost_eq(rig._action_share, clip.strike, .001, "%s %s" % [family, move])
			rig.release()


func test_a_heavy_hit_does_not_stumble() -> void:
	var look := PlayerLook.new()
	autofree(look)
	look._rig = ArtRig.new()
	autofree(look._rig)
	look._swing = MeleeMoveset.HEAVY
	look._landed = true
	look._on_state_changed(MeleeAttacker.State.RECOVERY)
	assert_eq(look._rig._action, &"")


func test_trail_stays_short_even_if_the_player_moves_between_samples() -> void:
	var rig := ArtRig.new()
	rig.rig_id = &"rig.player"
	add_child_autofree(rig)
	rig.set_process(false)
	var look := PlayerLook.new()
	autofree(look)
	look._rig = rig
	look._melee = MeleeAttacker.new()
	autofree(look._melee)
	look._melee.state = MeleeAttacker.State.ACTIVE
	look._health = HealthComponent.new()
	autofree(look._health)
	look._health.health = 100
	look._make_trail()
	look._show_held(ItemStack.create(&"item.fire_axe", 1))
	look._trace(.016)
	rig.position += Vector2.RIGHT * Units.m(1)
	look._trace(.016)
	var points := look._trail.points
	assert_eq(points.size(), 2)
	assert_lt(points[0].distance_to(points[1]), Units.m(.6))
	assert_almost_eq(
		points[1],
		rig.to_local(rig.socket(&"hand_r").to_global(Vector2.RIGHT * look._tip)),
		Vector2.ONE * .001
	)
	look._show_held(null)
	assert_eq(look._trail.get_point_count(), 0)
