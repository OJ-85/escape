extends InfectedTypesScenario
## The shrieker, the bloater and the spitter: what they do, and what beats them.

const RESPIRATOR: StringName = &"item.respirator"


func test_a_scream_brings_everybody_in_earshot() -> void:
	await open_yard()
	health_of(player()).invulnerable = true
	var husk: Infected = await spawn(&"enemy.husk", Vector2(500, 300))
	assert_eq(husk.state, Infected.State.DORMANT)
	var shrieker: Infected = await spawn(&"enemy.shrieker", Vector2(-160, 100))
	hunt(shrieker)
	await seconds(0.6)
	assert_eq(husk.state, Infected.State.DORMANT, "not yet, it is still drawing breath")
	assert_true(
		await bot.wait_until(func() -> bool: return husk.state == Infected.State.INVESTIGATE, 3.0),
		"the scream wakes it and it comes"
	)
	await seconds(2.0)
	shrieker.global_position = player().global_position + Vector2(90, 0)
	await seconds(2.0)
	assert_gt(
		shrieker.global_position.distance_to(player().global_position), 110.0, "it backs away"
	)


func test_a_blow_cuts_the_scream_off() -> void:
	await open_yard()
	var husk: Infected = await spawn(&"enemy.husk", Vector2(500, 300))
	var shrieker: Infected = await spawn(&"enemy.shrieker", Vector2(-160, 100))
	hunt(shrieker)
	var draws_breath: Callable = func() -> bool: return shrieker.state == Infected.State.ATTACK
	assert_true(await bot.wait_until(draws_breath, 4.0))
	await seconds(0.6)
	CombatBody.of(shrieker).stagger(0.5)
	await seconds(3.0)
	assert_eq(husk.state, Infected.State.DORMANT)


func test_a_bloater_bursts_into_gas_that_a_respirator_keeps_out() -> void:
	await open_yard()
	var load_meter: MeterComponent = MeterComponent.of(player(), MeterComponent.VIRAL_LOAD)
	load_meter.value = 0.0
	var bloater: Infected = await spawn(&"enemy.bloater", Vector2(-360, 0))
	hit(bloater, 1000.0)
	await seconds(2.0)
	assert_between(load_meter.value, 3.0, 9.0, "two seconds in the gas")

	var inventory: InventoryComponent = InventoryComponent.of(player())
	inventory.backpack.clear()
	inventory.backpack.add(ItemStack.create(RESPIRATOR))
	assert_true(inventory.equip(inventory.backpack, 0))
	assert_true(GasCloud.is_protected(player()))
	var before: float = load_meter.value
	await seconds(2.0)
	assert_eq(load_meter.value, before, "a respirator keeps it out")
	inventory.equipment.clear()
	place_player(Vector2(-600, 0))
	before = load_meter.value
	await seconds(1.0)
	assert_eq(load_meter.value, before, "and so does distance")
	await seconds(12.0)
	assert_eq(get_tree().get_nodes_in_group(Groups.ENTITY).filter(_is_gas).size(), 0, "it clears")


func test_a_hurt_bloater_bursts_on_purpose() -> void:
	await open_yard()
	var bloater: Infected = await spawn(&"enemy.bloater", Vector2(-350, 0), PI)
	hit(bloater, 90.0)
	assert_false(health_of(bloater).is_dead())
	assert_true(await bot.wait_until(func() -> bool: return health_of(bloater).is_dead(), 4.0))


func test_gas_does_not_pass_a_wall() -> void:
	await open_yard()
	var load_meter: MeterComponent = MeterComponent.of(player(), MeterComponent.VIRAL_LOAD)
	load_meter.value = 0.0
	place_player(Vector2(-40, 0))
	GasCloud.release(get_tree(), Vector2(40, 0), Layers.Level.STREET)
	await seconds(2.0)
	assert_eq(load_meter.value, 0.0)


func test_a_spitter_burns_flesh_and_weapon_from_afar() -> void:
	await open_yard()
	var stack: ItemStack = ItemStack.create(&"item.pipe_wrench", 1)
	InventoryComponent.of(player()).hotbar.clear()
	InventoryComponent.of(player()).hotbar.add(stack)
	InventoryComponent.of(player()).select(0)
	await seconds(0.2)
	var weapon: WeaponStack = WeaponHands.of(player()).weapon
	var condition: float = weapon.condition()
	var spitter: Infected = await spawn(&"enemy.spitter", Vector2(-180, 0), PI)
	hunt(spitter)
	assert_true(
		await bot.wait_until(func() -> bool: return health_of(player()).health < 100.0, 4.0),
		"it hits from a distance"
	)
	await seconds(1.5)
	assert_lt(weapon.condition(), condition, "the acid eats the weapon")
	assert_gt(
		spitter.global_position.distance_to(player().global_position),
		Units.m(2.7),
		"it keeps its distance"
	)


func test_a_spitter_that_has_burnt_enough_comes_closer() -> void:
	await open_yard()
	var spitter: Infected = await spawn(&"enemy.spitter", Vector2(-180, 0), PI)
	hunt(spitter)
	# Boxed, because a lambda cannot change a plain number.
	var burnt: Array[float] = [0.0]
	health_of(player()).damaged.connect(
		func(info: DamageInfo) -> void:
			burnt[0] += info.amount if info.type == DamageInfo.ACID else 0.0
	)
	var is_near: Callable = func() -> bool:
		var way: float = spitter.global_position.distance_to(player().global_position)
		return way < Units.m(2.0)
	assert_true(await bot.wait_until(is_near, 25.0), "it does not kill from afar")
	assert_gt(burnt[0], 20.0)
	assert_lt(burnt[0], 45.0)


func test_a_wall_is_cover_from_a_spitter() -> void:
	await open_yard()
	place_player(Vector2(-40, 0))
	var spitter: Infected = await spawn(&"enemy.spitter", Vector2(150, 0), PI)
	hunt(spitter)
	await seconds(1.5)
	assert_eq(health_of(player()).health, 100.0)


func test_acid_eats_a_closed_door() -> void:
	await open_yard()
	var scene: PackedScene = load("res://game/world/things/map_door.tscn")
	var door: MapDoor = scene.instantiate() as MapDoor
	(door.get_node("Saveable") as Saveable).save_id = &"test.types.door"
	door.rotation = PI / 2.0
	sandbox.world.spawn(door, Vector2(-300, 0), Layers.Level.STREET)
	var spitter: Infected = await spawn(&"enemy.spitter", Vector2(-160, 0), PI)
	hunt(spitter)
	assert_true(
		await bot.wait_until(func() -> bool: return health_of(door).health < 90.0, 8.0),
		"it spits at what bars the way"
	)


func _is_gas(node: Node) -> bool:
	return node is GasCloud
