extends GutTest


func test_a_slide_starts_and_finishes_at_rest() -> void:
	for t: float in [-1, 0, .2, .3, 1]:
		var expected := 1.0 if t == .2 else 0.0
		assert_almost_eq(WeaponMotion.pulse(t, .1, .2, .3), expected, .001)


func test_the_whole_picture_returns_when_a_moving_part_settles() -> void:
	for kind: StringName in [&"pistol", &"rifle", &"shotgun", &"crossbow", &"flare"]:
		var id := "flare_gun" if kind == &"flare" else String(kind)
		var gun := Assets.sprite(StringName("sprite.weapons." + id))
		add_child_autofree(gun)
		var mechanism := WeaponMechanism.new(gun, kind)
		assert_eq(mechanism.position, gun.offset)
		mechanism.move(1)
		assert_eq(gun.self_modulate.a, 0.0)
		assert_true(mechanism.visible)
		mechanism.move(0)
		assert_eq(gun.self_modulate.a, 1.0)
		assert_false(mechanism.visible)


func test_the_boot_stays_at_the_stirrup_while_the_string_is_drawn() -> void:
	var rig := ArtRig.new()
	rig.rig_id = &"rig.player"
	add_child_autofree(rig)
	rig.set_process(false)
	rig.set_stance(&"aim_long")
	rig.play(&"reload_crossbow", 2)
	for frame: int in 76:
		rig.advance(1.0 / 60)
		if frame >= 42:
			var toe := rig.socket(&"leg_l").to_global(Vector2.RIGHT * Units.m(.28))
			var loop := rig.socket(&"hand_r").to_global(Vector2.RIGHT * 84 * Units.ART_SCALE)
			assert_lt(toe.distance_to(loop), Units.m(.12))
