extends InfectedTypesScenario
## The Cantor: its hum strengthens others and sickens the player, and walls and blows stop it.


func _load() -> MeterComponent:
	return MeterComponent.of(player(), MeterComponent.VIRAL_LOAD)


func _hums(cantor: Infected) -> bool:
	return (cantor.behaviour as CantorBehaviour).is_humming()


## One that hums, with a husk beside it.
func _open() -> Array[Infected]:
	await open_yard()
	health_of(player()).invulnerable = true
	place_player(Vector2(-450, 0))
	var husk: Infected = await spawn(&"enemy.husk", Vector2(-170, 120))
	var cantor: Infected = await spawn(&"enemy.cantor", Vector2(-170, 0), PI)
	_load().value = 0.0
	hunt(cantor)
	assert_true(await bot.wait_until(func() -> bool: return _hums(cantor), 4.0), "it hums")
	await seconds(0.5)
	return [cantor, husk]


func test_its_hum_makes_others_stronger_and_the_player_sicker() -> void:
	var pair: Array[Infected] = await _open()
	var husk: Infected = pair[1]
	assert_not_null(CantorFervour.of(husk))
	assert_eq(husk.state, Infected.State.DORMANT, "the hum wakes nobody")
	var before: float = health_of(husk).health
	hit(husk, 10.0)
	assert_between(before - health_of(husk).health, 3.0, 8.0, "it feels little of a blow")
	await seconds(2.0)
	assert_between(_load().value, 1.0, 3.0)

	CombatBody.of(pair[0]).stagger(1.0)
	assert_false(_hums(pair[0]), "a blow ends it")
	await seconds(1.5)
	assert_null(CantorFervour.of(husk), "and the strength is gone soon after")


func test_a_wall_keeps_the_hum_out() -> void:
	await _open()
	place_player(Vector2(40, 0))
	await seconds(0.3)
	var before: float = _load().value
	await seconds(2.0)
	assert_eq(_load().value, before)


func test_it_has_to_draw_breath() -> void:
	var cantor: Infected = (await _open())[0]
	assert_true(await bot.wait_until(func() -> bool: return not _hums(cantor), 9.0))
	var before: float = _load().value
	await seconds(3.0)
	assert_eq(_load().value, before, "a pause to strike in")
	assert_true(await bot.wait_until(func() -> bool: return _hums(cantor), 9.0), "then again")


func test_death_ends_the_hum() -> void:
	var pair: Array[Infected] = await _open()
	kill(pair[0])
	await seconds(1.5)
	assert_null(CantorFervour.of(pair[1]))
	var before: float = _load().value
	await seconds(1.0)
	assert_eq(_load().value, before)
