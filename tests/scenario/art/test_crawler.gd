extends InfectedTypesScenario


func test_fingers_then_grab_then_bites_then_a_dodge_breaks_the_grip() -> void:
	await open_yard()
	var enemy := await spawn(&"enemy.crawler", Vector2(-400, 100), -PI / 2)
	var look := enemy.rig() as InfectedCrawlerRig
	assert_eq(look._stance, &"hidden")
	assert_eq(look._body.modulate.a, 0.0)
	assert_eq(look._shadow.modulate.a, 0.0)
	for tip: Sprite2D in look._tips.values():
		assert_true(tip.visible)
		assert_eq(tip.region_rect.size, Vector2(30, 44))
	place_player(Vector2(-400, 64))
	assert_true(await bot.wait_until(func() -> bool: return look._action == &"grab", 1.0))
	await seconds(.09)
	assert_false(is_held())
	assert_eq(health_of(player()).health, 100.0)
	assert_true(await bot.wait_until(func() -> bool: return is_held(), 1.0))
	await seconds(.12)
	assert_eq(look._stance, &"grip")
	assert_eq(look._body.modulate.a, 1.0)
	assert_false(look._tips[&"hand_l"].visible)
	await seconds(.96)
	assert_lt(health_of(player()).health, 100.0)
	assert_eq(look._stance, &"grip")
	Input.action_press(&"move_up")
	await press(&"dodge")
	assert_true(await bot.wait_until(func() -> bool: return look._action == &"thrown_off", 1.0))
	Input.action_release(&"move_up")
	assert_false(is_held())
	assert_eq(look._stance, &"")
	await seconds(.6)
	assert_ne(look._action, &"thrown_off")


func test_a_miss_does_not_show_the_grip_or_slow_the_player() -> void:
	await open_yard()
	var enemy := await spawn(&"enemy.crawler", Vector2(-400, 100))
	var look := enemy.rig()
	place_player(Vector2(-400, 64))
	assert_true(await bot.wait_until(func() -> bool: return look._action == &"grab", 1.0))
	place_player(Vector2(-400, -110))
	assert_true(await bot.wait_until(func() -> bool: return look._action == &"miss", 1.0))
	assert_false(is_held())
	assert_ne(look._stance, &"grip")
	assert_eq(health_of(player()).health, 100.0)


func test_a_fatal_interruption_clears_the_grip() -> void:
	await open_yard()
	var enemy := await spawn(&"enemy.crawler", Vector2(-400, 40))
	assert_true(await bot.wait_until(func() -> bool: return is_held(), 2.0))
	await seconds(.06)
	kill(enemy)
	assert_eq(enemy.rig()._action, &"dead")
	assert_false(enemy.rig()._stances.has(&"grip"))
	assert_false(is_held())


func test_a_torch_reveals_the_crawler_without_triggering_a_grab() -> void:
	await open_yard()
	var enemy := await spawn(&"enemy.crawler", Vector2(-280, 0))
	var look := enemy.rig() as InfectedCrawlerRig
	assert_true(look._tips[&"hand_r"].visible)
	TorchLight.of(player()).lend(true)
	player().rotation = 0.0
	assert_true(await bot.wait_until(func() -> bool: return look.modulate.a > .95, 2.0))
	assert_eq(look._body.modulate.a, 1.0)
	assert_false(look._tips[&"hand_r"].visible)
	assert_eq(enemy.state, Infected.State.DORMANT)
	assert_false(is_held())


func test_fingers_move_while_the_body_is_still_hidden() -> void:
	await open_yard()
	var enemy := await spawn(&"enemy.crawler", Vector2(-400, 100))
	var look := enemy.rig() as InfectedCrawlerRig
	look.set_process(false)
	look.advance(.2)
	look._expose()
	var first := look._tips[&"hand_l"].position
	look.show_state(Infected.State.ATTACK)
	look.swing(&"grab", enemy.def.param("special_windup_s"), 0)
	look.advance(.07)
	look._expose()
	assert_gt(look._tips[&"hand_l"].position.distance_to(first), Units.m(.028))
	assert_eq(look._body.modulate.a, 0.0)
	look.advance(.28)
	look._expose()
	assert_almost_eq(look._action_share, look.def.clips[&"grab"].strike, .001)
	assert_eq(look._body.modulate.a, 1.0)
	assert_false(look._tips[&"hand_l"].visible)
