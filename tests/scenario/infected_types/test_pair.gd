extends InfectedTypesScenario


func test_an_ankle_is_held_until_the_crawler_is_gone() -> void:
	await open_yard()
	var crawler := await spawn(&"enemy.crawler", Vector2(-400, 40))
	assert_true(await bot.wait_until(is_held, 2.))
	await seconds(.32)
	var link := StealthTakedown.of(player())._pair
	assert_eq(link.first, &"grip")
	assert_eq(link.second, &"gripped")
	var hand := crawler.rig().socket(&"hand_l")
	var hero := player().get_node("Visual") as ArtRig
	assert_lt(hand.global_position.distance_to(hero.socket(&"leg_l").global_position), .01)
	crawler.free()
	await seconds(.1)
	assert_eq(link.first, &"")
	assert_eq(link.second, &"")
	assert_false(is_held())
