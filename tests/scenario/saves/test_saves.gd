extends ScenarioTest
## The saves sandbox, through the console commands a developer would use.


func test_a_save_in_the_sandbox_brings_everything_back() -> void:
	await open_sandbox("saves")
	assert_true(await walk_to(Vector2(80, 0)))
	await press(&"interact")
	assert_eq(get_tree().get_node_count_in_group(ExampleBeacon.LIT_GROUP), 1)
	Debug.execute("give scrap 3")
	assert_eq(Debug.execute("save sandbox_test"), "Saved")
	await press(&"interact")
	Debug.execute("give scrap 5")
	assert_true(await walk_to(Vector2.ZERO))
	assert_eq(Debug.execute("load sandbox_test"), "Loaded")
	await wait_physics_frames(2)
	assert_eq(get_tree().get_node_count_in_group(ExampleBeacon.LIT_GROUP), 1)
	assert_eq(InventoryComponent.of(sandbox.player).count_of(&"item.scrap"), 3)
	assert_almost_eq(sandbox.player.global_position.x, 80.0, 8.0)
	Services.save.delete_slot(&"sandbox_test")
