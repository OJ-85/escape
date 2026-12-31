extends InfectedTypesScenario


func _mark(enemy: Infected) -> ScreamMark:
	return enemy.find_children("*", "ScreamMark", false, false)[0] as ScreamMark


func test_far_warning_gives_time_to_interrupt_the_inhale() -> void:
	await open_yard()
	var enemy := await spawn(&"enemy.shrieker", player().position + Vector2(320, 0), PI)
	var mark := _mark(enemy)
	hunt(enemy)
	assert_true(await bot.wait_until(mark.is_shown, 3.0))
	assert_false(mark._screaming)
	assert_gt(enemy.behaviour.seconds_to_blow(), .9)
	assert_eq(enemy.rig()._action, &"special")
	await seconds(.6)
	assert_gt(mark._spread(), .55)
	assert_false(mark._screaming)
	enemy.stagger(.5)
	await seconds(.08)
	assert_false(mark.is_shown())
	assert_eq(enemy.rig()._action, &"stagger")


func test_scream_then_retreat_then_stop() -> void:
	await open_yard()
	health_of(player()).invulnerable = true
	var enemy := await spawn(&"enemy.shrieker", player().position + Vector2(210, 0), PI)
	var mark := _mark(enemy)
	hunt(enemy)
	assert_true(await bot.wait_until(func() -> bool: return mark._screaming, 4.0))
	assert_lt(mark._clock, .14)
	assert_true(await bot.wait_until(func() -> bool: return not mark.is_shown(), 2.0))
	enemy.global_position = player().global_position + Vector2(90, 0)
	var rig := enemy.rig()
	assert_true(await bot.wait_until(func() -> bool: return rig._only_gait == &"retreat", 2.0))
	assert_lt(enemy.velocity.dot(Vector2.from_angle(enemy.global_rotation)), 0.0)
	assert_true(await bot.wait_until(func() -> bool: return rig._only_gait == &"", 3.0))
	assert_gt(enemy.global_position.distance_to(player().global_position), Units.m(4))
