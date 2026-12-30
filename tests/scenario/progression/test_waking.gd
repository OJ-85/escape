extends ScenarioTest
## The player dies away from home, wakes at dawn beside the right bed and fetches the backpack.

var _inventory: InventoryComponent:
	get:
		return InventoryComponent.of(bot.player)


func before_each() -> void:
	await open_sandbox("progression/two_hideouts")


func after_each() -> void:
	GameClock.reset()
	super()


func _place(at: Vector2) -> void:
	WorldStreamer.current(get_tree()).load_now(at)
	(bot.player as PlayerController).place(at, Layers.Level.STREET)
	await wait_physics_frames(20)


## Sleeps for a day in the hideout of a location and returns where its bed is.
func _sleep_in(location: String) -> Vector2:
	var map: MapLocation = sandbox.find_child(location, true, false) as MapLocation
	await _place(map.bounds().get_center())
	Debug.execute("hideout claim")
	var bed: HideoutBed = null
	for node: Node in sandbox.find_children("*", "HideoutBed", true, false):
		if map.bounds().has_point((node as Node2D).global_position):
			bed = node as HideoutBed
	assert_true(await bot.use(bed))
	assert_true(await bot.wait_until(func() -> bool: return not bed.is_sleeping, 10.0))
	return bed.global_position


func _packs() -> Array[Node]:
	return get_tree().get_nodes_in_group(LostBackpack.GROUP)


func test_wakes_in_the_hideout_slept_in_last_and_recovers_the_backpack() -> void:
	var first: Vector2 = await _sleep_in("Depot")
	var last: Vector2 = await _sleep_in("Workshop")
	assert_gt(first.distance_to(last), 600.0)
	var place: Vector2 = Vector2(0, 300)
	await _place(place)
	_inventory.give(ItemStack.create(&"item.scrap", 7))
	_inventory.backpack.add(ItemStack.create(&"item.shop_key", 1))
	_inventory.hotbar.add(ItemStack.create(&"item.baseball_bat", 1))
	var day: int = GameClock.day()
	Debug.execute("die")
	assert_eq(_inventory.count_of(&"item.scrap"), 7, "nothing happens before the player wakes")
	Debug.execute("wake")
	await wait_physics_frames(5)
	assert_eq(GameClock.phase(), GameClock.DAWN)
	assert_eq(GameClock.day(), day + 1)
	assert_lt(bot.player.global_position.distance_to(last), 80.0)
	assert_false(HealthComponent.of(bot.player).is_dead())
	assert_true((bot.player as PlayerController).has_control())
	assert_eq(_inventory.count_of(&"item.scrap"), 0)
	assert_eq(_inventory.count_of(&"item.baseball_bat"), 1, "the hotbar is kept")
	assert_eq(_inventory.count_of(&"item.shop_key"), 1, "so are things of the story")
	assert_eq(_packs().size(), 1)
	assert_lt((_packs()[0] as Node2D).global_position.distance_to(place), 10.0)
	await _place(place + Vector2(60, 0))
	# Open ground has no navigation, so the bot is steered there by hand.
	assert_true(await walk_to(place, 20.0))
	assert_true(await bot.use(_packs()[0]))
	await wait_physics_frames(3)
	assert_eq(_inventory.count_of(&"item.scrap"), 7)
	assert_eq(_packs().size(), 0)


func test_a_second_death_takes_the_first_backpack() -> void:
	for count: int in [7, 3]:
		_inventory.give(ItemStack.create(&"item.scrap", count))
		Debug.execute("die")
		Debug.execute("wake")
		await wait_physics_frames(5)
	assert_eq(_packs().size(), 1)
	assert_eq((_packs()[0] as LostBackpack).stacks[0].count, 3)


func test_many_deaths_leave_a_weapon_to_fight_with() -> void:
	_inventory.hotbar.add(ItemStack.create(&"item.baseball_bat", 1))
	var bat: WeaponStack = null
	for index: int in _inventory.hotbar.size():
		if WeaponStack.of(_inventory.hotbar.at(index)) != null:
			bat = WeaponStack.of(_inventory.hotbar.at(index))
	for _death: int in 6:
		Debug.execute("die")
		Debug.execute("wake")
		await wait_physics_frames(5)
	assert_almost_eq(bat.condition(), 0.4, 0.01)


func test_a_full_backpack_leaves_the_rest_on_the_ground() -> void:
	_inventory.give(ItemStack.create(&"item.scrap", 7))
	Debug.execute("die")
	Debug.execute("wake")
	await wait_physics_frames(5)
	while _inventory.give(ItemStack.create(&"item.baseball_bat", 1)) == 0:
		pass
	var pack: LostBackpack = _packs()[0] as LostBackpack
	(pack.get_node("Interactable") as Interactable).interact(bot.player)
	assert_eq(pack.stacks[0].count, 7)
	assert_eq(_packs().size(), 1)


func test_nobody_keeps_hunting_who_has_woken() -> void:
	var husk: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", bot.player.global_position + Vector2(200, 0), Layers.Level.STREET
	)
	await wait_physics_frames(5)
	husk.perception.alert_to(bot.player)
	husk.set_state(Infected.State.CHASE)
	Debug.execute("die")
	Debug.execute("wake")
	assert_eq(husk.state, Infected.State.IDLE)


## Whoever got in at night would otherwise kill the player again, dawn after dawn.
func test_nobody_is_left_inside_the_home() -> void:
	var home: Vector2 = await _sleep_in("Workshop")
	var husk: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", home + Vector2(40, 0), Layers.Level.STREET
	)
	await wait_physics_frames(5)
	husk.set_state(Infected.State.CHASE)
	Debug.execute("die")
	Debug.execute("wake")
	await wait_physics_frames(5)
	assert_false(is_instance_valid(husk))
