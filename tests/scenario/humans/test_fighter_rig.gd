extends HumansScenario


func _opponent(id: StringName) -> Human:
	await open_sandbox("humans/yard")
	player_health().invulnerable = true
	sandbox.player.global_position = Vector2(-64, 0)
	return add(id, Vector2(5, -2)) as Human


func test_trooper_ducks_behind_cover_then_steps_out_and_fires() -> void:
	var trooper := await _opponent(&"enemy.fca_trooper")
	var rig := trooper.rig
	assert_true(await until(func() -> bool: return rig._stance == &"crouch", 8.))
	assert_eq(trooper.brain.gunplay.step, HumanGunplay.Step.COVERED)
	assert_true(await until(func() -> bool: return rig._only_gait == &"crouch_walk", 6.))
	assert_eq(trooper.brain.gunplay.step, HumanGunplay.Step.PEEK)
	assert_true(await until(func() -> bool: return rig._action == &"fire_rifle", 6.))
	assert_lt(trooper.gun.rounds, trooper.gun.def.magazine)


func test_interrupting_the_gunman_stops_the_reload_animation() -> void:
	var gunman := await _opponent(&"enemy.scavenger_gunman")
	var rig := gunman.rig
	assert_true(await until(func() -> bool: return rig._action == &"fire_pistol", 8.))
	gunman.gun.reload()
	assert_true(await until(func() -> bool: return rig._action == &"reload_pistol", .25))
	assert_eq(rig._after_strike, gunman.gun.def.reload_seconds)
	gunman.stagger(.65)
	assert_eq(rig._action, &"stagger")
	assert_true(await until(func() -> bool: return rig._action == &"reload_pistol", 3.))
	assert_true(gunman.gun.is_reloading())
	gunman.brain.morale.surrender(sandbox.player)
	assert_eq(rig._action, &"")
	assert_eq(rig._stance, &"surrender")
	assert_false(rig._held.has(&"hand_r"))


func test_chant_has_a_visible_call_and_cancels_on_stagger() -> void:
	var acolyte := await _opponent(&"enemy.choir_acolyte")
	var rig := acolyte.rig
	acolyte.health.apply_damage(DamageInfo.create(1., DamageInfo.FALL, sandbox.player, &"player"))
	assert_true(await until(func() -> bool: return rig._action == &"call", 8.))
	assert_true(acolyte.brain.chant.is_going())
	assert_eq(rig._stance, &"chant")
	acolyte.stagger(.6)
	assert_false(acolyte.brain.chant.is_going())
	assert_eq(rig._action, &"stagger")
	assert_eq(rig._stance, &"")
