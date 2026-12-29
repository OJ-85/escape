extends ScenarioTest
## The infection in play: infected that ignore their own, strength, den air and the display.

var _meter: MeterComponent = null


func _open() -> void:
	await open_sandbox("viral")
	_meter = MeterComponent.of(sandbox.player, MeterComponent.VIRAL_LOAD)


func _husk(at: Vector2) -> Infected:
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	var husk: Infected = system.spawn(&"enemy.husk", at, Layers.Level.STREET)
	husk.global_rotation = (sandbox.player.global_position - at).angle()
	return husk


func _conditions() -> Array[String]:
	var display: ViralConditions = (
		sandbox.find_children("*", "ViralConditions", true, false)[0] as ViralConditions
	)
	var keys: Array[String] = []
	for entry: Dictionary in display.shown:
		keys.append((entry["key"] as String).trim_prefix("viral.condition."))
	return keys


func test_common_infected_ignore_their_kin_until_one_is_hurt() -> void:
	await _open()
	_meter.value = 60.0
	var husk: Infected = _husk(Vector2(102, 0))
	var other: Infected = _husk(Vector2(102, 40))
	await seconds(3.0)
	assert_ne(husk.state, Infected.State.CHASE)
	assert_eq(HealthComponent.of(sandbox.player).health, 100.0)
	HealthComponent.of(husk).apply_damage(
		DamageInfo.create(5.0, DamageInfo.BLUNT, sandbox.player, &"player")
	)
	var both: Callable = func() -> bool: return _is_hunting(husk) and _is_hunting(other)
	assert_true(await bot.wait_until(both, 5.0), "both hunt now")


func _noise(at: Vector2, radius_m: float) -> NoiseEvent:
	var noise: NoiseEvent = NoiseEvent.new()
	noise.position = at
	noise.radius_m = radius_m
	noise.source = sandbox.player
	return noise


func _is_hunting(husk: Infected) -> bool:
	return husk.state in [Infected.State.CHASE, Infected.State.ATTACK]


func test_kin_are_found_out_at_arms_length() -> void:
	await _open()
	_meter.value = 60.0
	var husk: Infected = _husk(Vector2(70, 0))
	await seconds(2.0)
	assert_true(_is_hunting(husk))


func test_a_loud_noise_gives_kin_away() -> void:
	await _open()
	_meter.value = 60.0
	var husk: Infected = _husk(Vector2(150, 0))
	await seconds(1.0)
	assert_false(_is_hunting(husk))
	Events.senses.noise_emitted.emit(_noise(sandbox.player.global_position, 3.0))
	assert_false(husk.system.may_target(husk, sandbox.player), "quiet steps are fine")
	Events.senses.noise_emitted.emit(_noise(sandbox.player.global_position, 30.0))
	assert_true(husk.system.may_target(husk, sandbox.player))


func test_a_night_among_them_brings_kin_closer_to_turning() -> void:
	await _open()
	_meter.value = 60.0
	await seconds(0.3)
	Events.world.phase_changed.emit(GameClock.NIGHT, GameClock.DAWN)
	assert_almost_eq(_meter.value, 62.0, 0.1)
	_meter.value = 40.0
	await seconds(0.3)
	Events.world.phase_changed.emit(GameClock.NIGHT, GameClock.DAWN)
	assert_almost_eq(_meter.value, 40.0, 0.1, "not before that")


func test_a_clean_player_is_hunted() -> void:
	await _open()
	var husk: Infected = _husk(Vector2(96, 0))
	await seconds(2.0)
	assert_true(husk.state in [Infected.State.CHASE, Infected.State.ATTACK])


func test_turning_makes_blows_stronger_without_adding_up() -> void:
	await _open()
	var melee: MeleeAttacker = MeleeAttacker.of(sandbox.player)
	await press(&"attack_light")
	var plain: float = melee.moveset.damage_scale
	await seconds(1.0)
	_meter.value = 80.0
	for _swing: int in 2:
		await press(&"attack_light")
		var factor: float = Content.tuning(&"viral").number("states.turning.effects.melee_damage")
		# A bat wears a little with every hit, but here it hits nothing.
		assert_almost_eq(melee.moveset.damage_scale, plain * factor, 0.01)
		await seconds(1.0)


func test_den_air_and_wounds_show_on_the_display() -> void:
	await _open()
	assert_eq(_conditions(), [] as Array[String])
	assert_true(await walk_to(Vector2(240, 0)))
	await seconds(1.0)
	assert_gt(_meter.value, 0.0)
	CombatWounds.of(sandbox.player).inflict(CombatWounds.BLEEDING)
	await seconds(0.1)
	assert_eq(_conditions(), ["air", "bleeding"] as Array[String])
	var inventory: InventoryComponent = InventoryComponent.of(sandbox.player)
	for index: int in inventory.backpack.size():
		var stack: ItemStack = inventory.backpack.at(index)
		if stack != null and stack.item_id == ViralBreath.RESPIRATOR:
			inventory.equip(inventory.backpack, index)
	await seconds(0.1)
	assert_eq(_conditions(), ["filter", "bleeding"] as Array[String])


func test_sight_changes_with_the_state_and_goes_back() -> void:
	await _open()
	var senses: SensesSystem = SensesSystem.current(get_tree())
	_meter.value = 80.0
	await seconds(0.1)
	assert_eq(senses.field.night_vision, 1.0)
	GameClock.set_time(1, 12.0)
	await seconds(0.2)
	assert_lt(senses.sight_scale, 1.0, "daylight glares")
	_meter.value = 0.0
	await seconds(0.1)
	assert_almost_eq(senses.sight_scale, 1.0, 0.001)
	assert_almost_eq(senses.field.night_vision, 0.0, 0.001)


func test_gas_uses_up_the_filter_and_then_gets_through() -> void:
	await _open()
	var inventory: InventoryComponent = InventoryComponent.of(sandbox.player)
	inventory.equipment.add(ItemStack.create(&"item.respirator", 1))
	var mask: ItemStack = ViralLoad.of(sandbox.player).breath.respirator()
	GasCloud.release(get_tree(), sandbox.player.global_position, Layers.Level.STREET)
	await seconds(2.0)
	assert_eq(_meter.value, 0.0)
	assert_lt(ViralBreath.filter_left(mask), 1.0)
	mask.state[ViralBreath.FILTER] = 0.0
	await seconds(2.0)
	assert_between(_meter.value, 4.0, 8.0, "three points a second")
