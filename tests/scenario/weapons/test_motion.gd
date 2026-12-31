extends ScenarioTest


func _rig() -> ArtRig:
	return sandbox.player.get_node("Visual") as ArtRig


func _select(slot: int) -> WeaponHands:
	InventoryComponent.of(sandbox.player).select(slot)
	Debug.execute("rounds")
	return WeaponHands.of(sandbox.player)


func test_reload_closes_on_the_round_and_plays_once_for_each_shell() -> void:
	await open_sandbox("weapons/range")
	var hands := _select(1)
	hands.weapon.set_loaded(hands.weapon.magazine() - 2)
	assert_true(hands.reload())
	assert_eq(_rig()._action, &"reload_shotgun")
	await seconds(.66)
	assert_eq(hands.weapon.loaded(), hands.weapon.magazine() - 1)
	assert_eq(_rig()._action, &"reload_shotgun")
	assert_lt(_rig()._action_share, .3)
	await seconds(.62)
	assert_eq(hands.weapon.loaded(), hands.weapon.magazine())
	assert_false(hands.is_reloading())
	assert_eq(_rig()._action, &"")


func test_equip_interrupts_loading_and_a_shot_interrupts_a_reload() -> void:
	await open_sandbox("weapons/range")
	var hands := _select(2)
	hands.weapon.set_loaded(0)
	assert_true(hands.reload())
	await seconds(.6)
	assert_eq(_rig()._action, &"reload_rifle")
	_select(0)
	assert_eq(_rig()._action, &"")
	hands.weapon.set_loaded(1)
	assert_true(hands.reload())
	await seconds(.23)
	assert_true(hands.pull_trigger())
	assert_eq(_rig()._action, &"fire_pistol")
	assert_false(hands.is_reloading())
	await seconds(.06)
	assert_gt(hands._motion._part.travel, 0.0)
	await seconds(.3)
	assert_eq(hands._motion._part.travel, 0.0)


func test_a_jam_does_not_grant_an_extra_bolt() -> void:
	await open_sandbox("weapons/range")
	var hands := _select(3)
	hands.is_jammed = true
	hands.weapon.set_loaded(0)
	assert_true(hands.reload())
	assert_eq(_rig()._action, &"clear_jam")
	await seconds(1.6)
	assert_false(hands.is_jammed)
	assert_eq(hands.weapon.loaded(), 0)
	assert_true(hands.reload())
	assert_eq(_rig()._action, &"reload_crossbow")
	await seconds(2.1)
	assert_eq(hands.weapon.loaded(), 1)
	assert_eq(_rig()._action, &"")


func test_a_gun_strikes_at_the_original_melee_time() -> void:
	await open_sandbox("weapons/range")
	_select(0)
	var attacker := MeleeAttacker.of(sandbox.player)
	assert_true(attacker.attack_light())
	assert_eq(_rig()._action, &"gun_club")
	assert_eq(_rig()._until_strike, attacker.moveset.number(&"light", "windup_seconds"))


func test_throw_leaves_the_hand_on_the_launch_tick() -> void:
	await open_sandbox("weapons/range")
	var inventory := InventoryComponent.of(sandbox.player)
	inventory.hotbar.clear()
	inventory.backpack.clear()
	Debug.execute("equip bottle")
	var hands := WeaponHands.of(sandbox.player)
	Input.action_press(&"block")
	await seconds(.36)
	assert_eq(_rig()._action, &"throw_ready")
	assert_true(hands._motion._held.visible)
	hands.throw()
	Input.action_release(&"block")
	assert_eq(_rig()._action, &"throw")
	assert_true(hands._motion._held == null or not hands._motion._held.visible)
	var flights := sandbox.world.find_children("*", "WeaponThrown", true, false)
	assert_eq(flights.size(), 1)
	var bottle := flights.front() as WeaponThrown
	assert_lt(
		bottle._picture.global_position.distance_to(_rig().socket(&"hand_r").global_position), .01
	)
	assert_eq(bottle.global_position, sandbox.player.global_position)
	await seconds(.12)
	assert_true(bottle._picture.position.is_zero_approx())
