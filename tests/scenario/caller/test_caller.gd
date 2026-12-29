extends InfectedTypesScenario
## The Caller out of doors: it calls whoever cannot see it, and seizes whoever comes.


func test_it_calls_with_one_sentence_until_somebody_comes() -> void:
	await open_yard()
	health_of(player()).invulnerable = true
	place_player(Vector2(-400, 0))
	var caller: Infected = await spawn(&"enemy.caller", Vector2(-160, 100))
	watch_signals(Events.ui)
	await seconds(24.0)
	assert_eq(caller.state, Infected.State.DORMANT, "it waits, and does not mind noises")
	assert_signal_emitted(Events.ui, "subtitle_requested")
	var said: Dictionary[StringName, bool] = {}
	for index: int in get_signal_emit_count(Events.ui, "subtitle_requested"):
		said[get_signal_parameters(Events.ui, "subtitle_requested", index)[1]] = true
	assert_eq(said.keys(), [(caller.behaviour as CallerBehaviour).line], "never another one")

	place_player(caller.global_position + Vector2(-70, 0))
	var springs: Callable = func() -> bool: return caller.behaviour.call(&"is_special") as bool
	assert_true(await bot.wait_until(springs, 1.0))


func test_it_is_silent_when_nobody_is_near() -> void:
	await open_yard()
	await spawn(&"enemy.caller", player().global_position + Vector2(Units.m(24.0), 0))
	watch_signals(Events.ui)
	await seconds(12.0)
	assert_signal_not_emitted(Events.ui, "subtitle_requested")


func test_its_pounce_hits_whoever_stands_still() -> void:
	await open_yard()
	place_player(Vector2(-400, 0))
	var caller: Infected = await spawn(&"enemy.caller", Vector2(-330, 0), PI)
	assert_true(
		await bot.wait_until(func() -> bool: return health_of(player()).health < 100.0, 3.0)
	)
	assert_ne(caller.state, Infected.State.DORMANT)


func test_a_blow_ends_the_pounce() -> void:
	await open_yard()
	place_player(Vector2(-400, 0))
	var caller: Infected = await spawn(&"enemy.caller", Vector2(-330, 0), PI)
	var springs: Callable = func() -> bool: return caller.behaviour.call(&"is_special") as bool
	assert_true(await bot.wait_until(springs, 1.0))
	CombatBody.of(caller).stagger(1.0)
	await seconds(0.7)
	assert_eq(health_of(player()).health, 100.0)
