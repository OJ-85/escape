extends ScenarioTest
## The real Checkpoint 9 with the disguise: its grounds are closed to a contractor without
## business there, and the lights and turrets hold their fire as well.


func test_the_grounds_are_closed_and_the_road_can_be_opened() -> void:
	await open_sandbox("escape/paper")
	HealthComponent.of(sandbox.player).invulnerable = true
	Debug.execute("disguise on")
	await seconds(0.3)
	var disguise: PaperDisguise = PaperDisguise.current(get_tree())
	assert_true(disguise.is_trespassing(sandbox.player.global_position))
	var permit: Callable = func(_at: Vector2) -> bool: return true
	disguise.permits.append(permit)
	assert_false(disguise.is_trespassing(sandbox.player.global_position))
	assert_true(await bot.go_to(sandbox.player.global_position + Vector2(Units.m(20.0), 0)))
	await seconds(4.0)
	assert_false(disguise.is_blown())
	for node: Node in get_tree().get_nodes_in_group(HumanSystem.UNITS):
		assert_eq((node as HumanUnit).senses.awareness, 0.0, node.name)
