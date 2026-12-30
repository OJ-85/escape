extends InfectedTypesScenario
## The crawler and the lurker: how they strike, and what beats them.


func test_a_crawler_grabs_and_a_dodge_breaks_its_grip() -> void:
	await open_yard()
	var crawler: Infected = await spawn(&"enemy.crawler", Vector2(-400, 100))
	assert_eq(crawler.state, Infected.State.DORMANT, "it hides at once")
	crawler.hear(noise_at(player().position, 10.0))
	assert_eq(crawler.state, Infected.State.DORMANT, "noise does not lure it out")
	place_player(Vector2(-400, 64))
	assert_true(await bot.wait_until(func() -> bool: return is_held(), 2.0), "caught")
	await seconds(1.2)
	assert_lt(health_of(player()).health, 100.0, "it bites")
	Input.action_press(&"move_up")
	await press(&"dodge")
	await seconds(0.6)
	Input.action_release(&"move_up")
	assert_false(is_held(), "a dodge gets the player out of reach")
	assert_true(health_of(player()).health > 0.0)


func test_killing_the_crawler_frees_its_prey() -> void:
	await open_yard()
	var crawler: Infected = await spawn(&"enemy.crawler", Vector2(-400, 40))
	assert_true(await bot.wait_until(func() -> bool: return is_held(), 2.0))
	kill(crawler)
	assert_false(is_held())


func test_a_crawler_that_leaves_the_world_frees_its_prey() -> void:
	await open_yard()
	var crawler: Infected = await spawn(&"enemy.crawler", Vector2(-400, 40))
	assert_true(await bot.wait_until(func() -> bool: return is_held(), 2.0))
	crawler.free()
	assert_false(is_held())


func test_a_crawler_is_outrun_and_hides_again() -> void:
	await open_yard()
	health_of(player()).invulnerable = true
	var crawler: Infected = await spawn(&"enemy.crawler", Vector2(-400, 100))
	crawler.perception.alert_to(player())
	crawler.set_state(Infected.State.CHASE)
	await seconds(0.5)
	place_player(Vector2(-900, -600))
	assert_true(
		await bot.wait_until(func() -> bool: return crawler.state == Infected.State.DORMANT, 25.0),
		"back into hiding, now %s" % Infected.State.find_key(crawler.state)
	)
	assert_lt(crawler.position.distance_to(crawler.home), Units.m(1.5))


func test_a_lurker_drops_on_who_walks_below() -> void:
	await open_yard()
	var lurker: Infected = await spawn(&"enemy.lurker", Vector2(-400, 100))
	assert_almost_eq(rig_of(lurker).modulate.a, 0.0, 0.001, "nothing shows in the dark")
	hit(lurker, 1000.0)
	assert_false(health_of(lurker).is_dead(), "out of reach on the ceiling")
	place_player(Vector2(-400, 70))
	await seconds(0.8)
	var drop: float = lurker.def.param("drop_damage") * RunMode.current().damage_taken()
	assert_lte(health_of(player()).health, 100.0 - drop + 0.1)
	assert_gt(rig_of(lurker).modulate.a, 0.9, "and now it is seen")
	hit(lurker, 1000.0)
	assert_true(health_of(lurker).is_dead())


func test_a_beam_of_light_brings_a_lurker_down() -> void:
	await open_yard()
	var lurker: Infected = await spawn(&"enemy.lurker", Vector2(-280, 0))
	await seconds(1.0)
	assert_eq(lurker.state, Infected.State.DORMANT, "in the dark it waits")
	TorchLight.of(player()).lend(true)
	player().rotation = 0.0
	assert_true(
		await bot.wait_until(func() -> bool: return lurker.state == Infected.State.STAGGER, 3.0),
		"it falls, stunned"
	)
	assert_eq(health_of(player()).health, 100.0)
	hit(lurker, 1000.0)
	assert_true(health_of(lurker).is_dead(), "an easy kill")
