extends ScenarioTest


func test_night_search_closes_then_reopens_and_stays_empty_on_reload() -> void:
	await open_sandbox("loot")
	var box := sandbox.world.find_child("Growth", true, false) as LootContainer
	assert_true(await bot.use(box))
	await press(&"inventory")
	assert_true(is_instance_valid(box._look._goods))
	GameClock.advance_to_hour(23.5)
	assert_true(box.needs_search())
	assert_eq(box.visual.get_child_count(), 1)
	assert_true(await bot.use(box))
	assert_true(box._look._goods.visible)
	var inventory := get_tree().get_first_node_in_group(InventoryScreen.GROUP) as InventoryScreen
	inventory.take_all()
	assert_false(box._look._goods.visible)
	await press(&"inventory")
	assert_true(Services.save.save_game(&"test"))
	assert_true(Services.save.load_game(&"test"))
	assert_false(box._look._goods.visible)
	assert_gt(box.visual.get_child_count(), 1)
