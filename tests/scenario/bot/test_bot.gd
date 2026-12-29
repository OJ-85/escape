extends ScenarioTest
## What the bot does when things go wrong, and what makes it a better or worse player.


func test_it_goes_around_a_wall_to_a_place() -> void:
	await open_sandbox("infected/yard")
	Debug.execute("infected kill")
	assert_true(await bot.go_to(Vector2(200, 0)))
	assert_almost_eq(sandbox.player.position.x, 200.0, 8.0)


func test_it_gives_up_when_there_is_no_way() -> void:
	await open_sandbox("core/room")
	assert_false(await bot.go_to(Vector2(5000, 0), 8.0, 3.0))
	assert_eq(Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down").length(), 0.0)


func test_it_stops_when_its_target_disappears() -> void:
	await open_sandbox("items")
	var crate: Node2D = sandbox.world.find_child("Crate", true, false) as Node2D
	get_tree().create_timer(0.3).timeout.connect(crate.queue_free)
	assert_false(await bot.go_to_node(crate, 10.0))


func test_a_failed_scenario_says_which_step_and_why() -> void:
	var scenario: BotScenario = (
		BotScenario
		. new(
			{
				"sandbox": "core/room",
				"steps":
				[
					{"do": "wait", "seconds": 0.1},
					{"do": "expect", "expect": "level('Player') == 'roof'"},
					{"do": "press", "action": "interact"},
				]
			}
		)
	)
	var problem: String = await scenario.play(self)
	autofree(scenario.sandbox)
	assert_eq(
		problem,
		(
			"step 2 expect level('Player') == 'roof': "
			+ "'level('Player') == 'roof'' is false. level('Player') is street"
		)
	)
	assert_eq(scenario.report.size(), 2, "nothing is played after a failure")


func test_a_skilled_bot_is_hurt_less() -> void:
	var unskilled: float = await _health_after_fight(0.0)
	var skilled: float = await _health_after_fight(1.0)
	gut.p("Health left: %.0f without skill, %.0f with" % [unskilled, skilled])
	assert_gt(skilled, unskilled)


func _health_after_fight(skill: float) -> float:
	await open_sandbox("infected/yard")
	# A longer fight shows the difference better than one husk that falls at once.
	var husk: Node2D = sandbox.world.find_child("Husk", true, false) as Node2D
	HealthComponent.of(husk).max_health = 300.0
	HealthComponent.of(husk).heal(300.0)
	HealthComponent.of(sandbox.player).max_health = 1000.0
	HealthComponent.of(sandbox.player).heal(1000.0)
	await bot.fight(husk, 40.0, skill)
	var left: float = HealthComponent.of(sandbox.player).health
	sandbox.free()
	return left
