extends ScenarioTest
## The ultraviolet torch against the Pale, and a perk in a real fight.


func before_each() -> void:
	await open_sandbox("arsenal/arsenal")


func after_each() -> void:
	GameClock.reset()
	super()


func test_the_ultraviolet_torch_drives_a_husk_off() -> void:
	Debug.execute("god")
	var inventory: InventoryComponent = InventoryComponent.of(bot.player)
	for index: int in inventory.backpack.size():
		var stack: ItemStack = inventory.backpack.at(index)
		if stack != null and stack.item_id == &"item.uv_torch":
			inventory.equip(inventory.backpack, index)
			break
	var ahead: Vector2 = Vector2.from_angle(bot.player.global_rotation) * Units.m(3.0)
	var husk: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", bot.player.global_position + ahead, Layers.Level.STREET
	)
	var health: HealthComponent = HealthComponent.of(husk)
	await seconds(0.3)
	var before: float = health.health
	TorchLight.of(bot.player).switch(true)
	assert_true(
		await bot.wait_until(func() -> bool: return health.health < before - 3.0, 6.0), "it burns"
	)
