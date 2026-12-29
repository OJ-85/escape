extends ScenarioTest
## What other features put at the markers of a map: keys for doors, loot, infected and light.


func _door_with_a_lock() -> MapDoor:
	for node: Node in sandbox.find_children("*", "MapDoor", true, false):
		if (node as MapDoor).is_locked:
			return node as MapDoor
	return null


func test_a_lock_needs_its_key() -> void:
	await open_sandbox("world/corner_shop")
	var inventory: InventoryComponent = InventoryComponent.of(sandbox.player)
	var door: MapDoor = _door_with_a_lock()
	assert_false(door.use(sandbox.player), "empty hands open nothing")
	inventory.give(ItemStack.create(&"item.lockpick", 2))
	inventory.give(ItemStack.create(&"item.shop_key", 1))
	assert_true(door.use(sandbox.player))
	assert_eq(inventory.count_of(&"item.lockpick"), 2, "the key comes first")
	assert_eq(inventory.count_of(&"item.shop_key"), 1, "and is kept")
	door.close()
	door.lock()
	inventory.spend(&"item.shop_key", 1)
	assert_false(door.use(sandbox.player), "a lockpick takes time, see the loot scenarios")
	assert_true(LockpickSystem.current(get_tree()).is_picking())


func test_spawns_appear_once_and_stay_dead() -> void:
	await open_sandbox("world/corner_shop")
	var streamer: WorldStreamer = WorldStreamer.current(get_tree())
	streamer.load_now(Vector2.ZERO)
	var before: int = get_tree().get_node_count_in_group(Groups.INFECTED)
	assert_eq(before, 2)
	var husk: Infected = get_tree().get_first_node_in_group(Groups.INFECTED) as Infected
	HealthComponent.of(husk).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))
	await wait_physics_frames(2)
	streamer.update_around(Vector2(100000, 0))
	await wait_physics_frames(2)
	streamer.load_now(Vector2.ZERO)
	await wait_physics_frames(2)
	assert_eq(get_tree().get_node_count_in_group(Groups.INFECTED), 1)


func test_a_lamp_lights_its_room() -> void:
	await open_sandbox("world/corner_shop")
	var lamp: MapLight = sandbox.find_children("*", "MapLight", true, false)[0] as MapLight
	GameClock.set_time(1, 1.0)
	await wait_physics_frames(3)
	var senses: SensesSystem = SensesSystem.current(get_tree())
	assert_gt(senses.light_at(lamp.global_position, Layers.Level.STREET).x, 0.5)
