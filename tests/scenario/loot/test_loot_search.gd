extends ScenarioTest
## Searching takes time and is heard, a gun can be found, and night brings more.

var _noises: Array[StringName] = []


func after_each() -> void:
	if Events.senses.noise_emitted.is_connected(_on_noise):
		Events.senses.noise_emitted.disconnect(_on_noise)
	super()


func _on_noise(noise: NoiseEvent) -> void:
	_noises.append(noise.id)


func _container(node_name: String) -> LootContainer:
	return sandbox.world.find_child(node_name, true, false) as LootContainer


func _screen() -> InventoryScreen:
	return get_tree().get_first_node_in_group(InventoryScreen.GROUP) as InventoryScreen


func test_the_player_searches_a_locker_and_finds_a_gun() -> void:
	await open_sandbox("loot")
	Events.senses.noise_emitted.connect(_on_noise)
	var locker: LootContainer = _container("Locker")
	assert_true(await walk_to(locker.global_position + Vector2(0, 40)))
	_noises.clear()
	await hold(&"interact", 0.8)
	assert_false(_screen().visible, "letting go early finds nothing")
	assert_eq(_noises.count(&"noise.loot.search_loud"), 2, "heard while it lasts")
	await seconds(0.7)
	assert_eq(_noises.count(&"noise.loot.search_loud"), 2)

	await hold(&"interact", 2.4)
	assert_true(_screen().visible)
	_screen().take_all()
	await press(&"inventory")
	var inventory: InventoryComponent = InventoryComponent.of(sandbox.player)
	assert_eq(inventory.held().item_id, &"item.pistol")
	assert_gt(WeaponStack.of(inventory.held()).loaded(), 0)
	assert_eq(locker.interactable.prompt_key, LootContainer.EMPTY)

	_noises.clear()
	await hold(&"interact", 0.3)
	assert_true(_screen().visible, "opening it again is quick")
	assert_does_not_have(_noises, &"noise.loot.search_loud")


func test_night_brings_something_new_once() -> void:
	await open_sandbox("loot")
	var growth: LootContainer = _container("Growth")
	var grid: ItemGrid = ItemStorage.of(growth).grid
	assert_true(await bot.use(growth))
	await press(&"inventory")
	assert_eq(grid.count_of(&"item.bloom"), 0)
	assert_false(growth.needs_search())

	GameClock.advance_to_hour(23.5)
	assert_true(growth.needs_search())
	assert_true(await bot.use(growth))
	assert_true(_screen().visible)
	assert_gt(grid.count_of(&"item.bloom"), 0)
	_screen().take_all()
	await press(&"inventory")
	assert_true(Services.save.save_game(&"test"))
	assert_true(Services.save.load_game(&"test"))
	assert_false(growth.needs_search(), "and is not there again")
	GameClock.advance_to_hour(12.0)
	GameClock.advance_to_hour(23.5)
	assert_false(growth.needs_search())
	assert_eq(grid.count_of(&"item.bloom"), 0)
