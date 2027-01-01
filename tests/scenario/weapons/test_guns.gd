extends ScenarioTest
## The player shoots, reloads and wears out guns through the input actions.


func _hands() -> WeaponHands:
	return WeaponHands.of(sandbox.player)


func _inventory() -> InventoryComponent:
	return InventoryComponent.of(sandbox.player)


func _health(entity_name: String) -> HealthComponent:
	return HealthComponent.of(sandbox.world.find_child(entity_name, true, false))


func _lost(entity_name: String) -> float:
	return _health(entity_name).max_health - _health(entity_name).health


## Puts a loaded weapon into the hand, aims it and waits for a steady hand.
func _aim(item: String, direction: Vector2 = Vector2.RIGHT) -> void:
	Debug.execute("equip %s" % item)
	for index: int in _inventory().hotbar.size():
		var stack: ItemStack = _inventory().hotbar.at(index)
		if stack != null and stack.item_id == StringName("item." + item):
			_inventory().select(index)
	Debug.execute("rounds")
	bot.aim_at(sandbox.player.global_position + direction * 100.0)
	Input.action_press(&"block")
	await seconds(0.8)


func test_a_shot_hits_the_first_body_and_uses_a_round() -> void:
	await open_sandbox("weapons/range")
	await _aim("pistol")
	assert_true(_hands().is_aiming)
	await press(&"attack_light")
	assert_almost_eq(_lost("Near"), 32.0, 0.5)
	assert_eq(_lost("Behind"), 0.0)
	assert_eq(_lost("Upstairs"), 0.0)
	assert_eq(_hands().weapon.loaded(), 7)
	assert_lt(_hands().weapon.condition(), 1.0)


func test_a_rifle_goes_through_bodies() -> void:
	await open_sandbox("weapons/range")
	await _aim("rifle")
	await press(&"attack_light")
	assert_true(_health("Near").is_dead())
	assert_true(_health("Behind").is_dead())


func test_a_shotgun_is_deadly_near_and_weak_far_away() -> void:
	await open_sandbox("weapons/range")
	sandbox.player.global_position = Vector2(-150, 0)
	await _aim("shotgun")
	await press(&"attack_light")
	assert_true(_health("Near").is_dead())
	await seconds(1.0)
	sandbox.player.global_position = Vector2(-30, -100)
	await press(&"attack_light")
	assert_lt(_lost("Far"), 30.0)


func test_shots_stop_at_walls() -> void:
	await open_sandbox("weapons/range")
	sandbox.player.global_position = Vector2(-200, 120)
	await _aim("rifle")
	await press(&"attack_light")
	assert_eq(_lost("Hidden"), 0.0)


func test_without_aiming_a_gun_is_a_club() -> void:
	await open_sandbox("weapons/range")
	await _aim("pistol")
	Input.action_release(&"block")
	sandbox.player.global_position = Vector2(-134, 0)
	await seconds(0.2)
	await press(&"attack_light")
	await seconds(0.6)
	assert_almost_eq(_lost("Near"), 9.0, 0.5)
	assert_eq(_hands().weapon.loaded(), 8, "no shot was fired")


func test_reloading_takes_time_and_rounds() -> void:
	await open_sandbox("weapons/range")
	await _aim("pistol")
	_hands().weapon.set_loaded(1)
	var carried: int = _hands().reserve()
	await press(&"attack_light")
	await seconds(0.4)
	await press(&"attack_light")
	assert_true(_hands().is_reloading(), "an empty gun reloads by itself")
	assert_eq(_hands().weapon.loaded(), 0)
	await seconds(2.0)
	assert_eq(_hands().weapon.loaded(), 8)
	assert_eq(_hands().reserve(), carried - 8)


func test_a_shotgun_can_be_fired_between_two_shells() -> void:
	await open_sandbox("weapons/range")
	await _aim("shotgun")
	_hands().weapon.set_loaded(0)
	await press(&"reload")
	await seconds(1.4)
	assert_eq(_hands().weapon.loaded(), 2)
	await press(&"attack_light")
	assert_eq(_hands().weapon.loaded(), 1)
	assert_false(_hands().is_reloading())


func test_putting_the_gun_away_stops_the_reload() -> void:
	await open_sandbox("weapons/range")
	await _aim("pistol")
	_hands().weapon.set_loaded(0)
	await press(&"reload")
	var pistol: WeaponStack = _hands().weapon
	_inventory().select(_inventory().selected + 1)
	await seconds(2.0)
	assert_eq(pistol.loaded(), 0)


func test_a_jam_is_cleared_by_reloading() -> void:
	await open_sandbox("weapons/range")
	WeaponStack.tuning().override("wear.jam_chance", 1000.0)
	await _aim("pistol")
	Debug.execute("wear 10")
	await press(&"attack_light")
	WeaponStack.tuning().clear_overrides()
	assert_true(_hands().is_jammed)
	assert_eq(_hands().weapon.loaded(), 8, "the round stays in")
	await seconds(0.4)
	await press(&"reload")
	await seconds(1.0)
	assert_false(_hands().is_jammed)


func test_a_gamepad_clears_a_jam() -> void:
	await open_sandbox("weapons/range")
	await _aim("pistol")
	_hands().is_jammed = true
	for down: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = JOY_BUTTON_X
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await wait_physics_frames(2)
	UiService.current().use_keyboard()
	await seconds(1.0)
	assert_false(_hands().is_jammed)


func test_a_broken_gun_does_not_fire() -> void:
	await open_sandbox("weapons/range")
	await _aim("pistol")
	Debug.execute("wear 0")
	await press(&"attack_light")
	assert_eq(_hands().weapon.loaded(), 8)
	assert_eq(_lost("Near"), 0.0)


func test_some_bolts_can_be_picked_up_again() -> void:
	await open_sandbox("weapons/range")
	await _aim("crossbow")
	for _shot: int in 6:
		Debug.execute("rounds")
		await press(&"attack_light")
		await seconds(0.4)
	var bolts: int = 0
	for node: Node in sandbox.world.find_children("*", "ItemPickup", true, false):
		bolts += (node as ItemPickup).stack.count
	assert_between(bolts, 1, 6)


func test_melee_weapons_wear_and_weaken() -> void:
	await open_sandbox("weapons/range")
	_inventory().hotbar.clear()
	Debug.execute("equip baseball_bat")
	bot.aim_at(Vector2(1000, 0))
	sandbox.player.global_position = Vector2(-136, 0)
	await seconds(0.3)
	await press(&"attack_light")
	await seconds(0.6)
	assert_almost_eq(_lost("Near"), 20.0, 0.5)
	assert_eq(_hands().weapon.durability(), _hands().weapon.def.durability - 1.0)
	Debug.execute("wear 0")
	sandbox.player.global_position = _dummy_front()
	await press(&"attack_light")
	await seconds(0.6)
	assert_almost_eq(_lost("Near"), 26.0, 0.5, "a broken bat does little")


func test_mods_add_to_a_hit() -> void:
	await open_sandbox("weapons/range")
	_inventory().hotbar.clear()
	Debug.execute("equip baseball_bat")
	Debug.execute("mod burn_wrap")
	Debug.execute("mod uv_strip 1")
	bot.aim_at(Vector2(1000, 0))
	sandbox.player.global_position = Vector2(-136, 0)
	await seconds(0.3)
	await press(&"attack_light")
	await seconds(0.6)
	assert_almost_eq(_lost("Near"), 29.0, 0.5, "the bat and the fire, but not the light")


func _dummy_front() -> Vector2:
	return (
		(sandbox.world.find_child("Near", true, false) as Node2D).global_position - Vector2(36, 0)
	)


# --- Noise


## How far away an infected that sleeps with its back to the shooter still hears a gun.
func _heard_at(item: String, metres: float) -> bool:
	await open_sandbox("weapons/range")
	GameClock.set_time(1, 23.5)
	await _aim(item, Vector2.LEFT)
	var at: Vector2 = sandbox.player.global_position + Vector2(Units.m(metres), 0)
	var husk: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", at, Layers.Level.STREET
	)
	await seconds(0.2)
	assert_eq(husk.state, Infected.State.IDLE, "it knows nothing yet")
	await press(&"attack_light")
	await seconds(0.2)
	var heard: bool = husk.state == Infected.State.INVESTIGATE
	Input.action_release(&"block")
	return heard


func test_each_gun_is_heard_as_far_as_its_noise_reaches(
	item: String = use_parameters(["pistol", "shotgun", "rifle", "crossbow"])
) -> void:
	var def: WeaponDef = Content.weapons.get_def(StringName("weapon." + item)) as WeaponDef
	var radius: float = (Content.noises.get_def(def.noise) as NoiseDef).radius_m
	assert_true(await _heard_at(item, radius * 0.7), "%s inside its radius" % item)
	sandbox.free()
	assert_false(await _heard_at(item, radius * 1.1), "%s outside its radius" % item)


func test_eight_pellets_leave_eight_marks_but_only_one_spent_case() -> void:
	await open_sandbox("weapons/range")
	sandbox.player.global_position = Vector2(-200, 120)
	await _aim("shotgun")
	var host := sandbox.world.level_container(Layers.Level.STREET)
	var effects := sandbox.world.find_children("*", "ArtEffects", true, false)[0] as ArtEffects
	var before := effects.decal_count()
	var barrel := WeaponTracer.barrel(sandbox.player, &"weapon.shotgun", Vector2.INF)
	assert_true(barrel.is_finite())
	await press(&"attack_light")
	var cases := host.find_children("*", "ShotPicture", false, false)
	assert_eq(cases.size(), 1)
	if cases.size() == 1:
		assert_lt((cases[0] as ShotPicture).position.distance_to(barrel), 4.0)
	assert_eq(effects.decal_count() - before, 8)
	for mark: Sprite2D in effects._decals:
		assert_gt(mark.z_index, MapChunk.TOP_Z)
		assert_between(mark.position.x, -109., -106.)
	await seconds(2.0)
	assert_true(host.find_children("*", "ShotPicture", false, false).is_empty())
