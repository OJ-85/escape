extends ScenarioTest
## Mines in play: who sets them off, what they do, and that the player is always told.


func _mines() -> Array[MilitaryMine]:
	return sandbox.get(&"mines") as Array[MilitaryMine]


func _marks() -> MilitaryMineMarks:
	return get_tree().root.find_children("*", "MilitaryMineMarks", true, false)[0]


func _health() -> HealthComponent:
	return HealthComponent.of(sandbox.player)


func _put(at: Vector2) -> void:
	sandbox.player.global_position = at
	await wait_physics_frames(2)


func test_a_mine_shows_in_the_dark_and_behind_the_back() -> void:
	await open_sandbox("buffer/minefield")
	GameClock.set_time(1, 23.9)
	var mine: MilitaryMine = _mines()[14]
	for degrees: float in [0.0, 180.0]:
		sandbox.player.global_rotation = deg_to_rad(degrees)
		await _put(mine.global_position + Vector2(-Units.m(4.0), 0))
		assert_eq(_marks().strength_of(mine), 1.0, "looking %d" % degrees)
	await _put(mine.global_position + Vector2(-Units.m(12.0), 0))
	assert_eq(_marks().strength_of(mine), 0.0)


func test_stepping_on_one_clicks_first_and_then_hurts() -> void:
	await open_sandbox("buffer/minefield")
	var mine: MilitaryMine = _mines()[14]
	await _put(mine.global_position)
	assert_eq(mine.state, MilitaryMine.State.TRIGGERED)
	assert_eq(_health().health, _health().max_health)
	await seconds(1.0)
	assert_false(is_instance_valid(mine))
	assert_lt(_health().health, _health().max_health * 0.6)
	assert_false(_health().is_dead())


func test_running_on_after_the_click_saves_the_player() -> void:
	await open_sandbox("buffer/minefield")
	for mine: MilitaryMine in _mines().slice(1):
		mine.free()
	var last: MilitaryMine = _mines()[0]
	await _put(last.global_position)
	Input.action_press(&"sprint")
	await bot.walk_to(last.global_position + Vector2(-Units.m(8.0), 0))
	Input.action_release(&"sprint")
	assert_false(is_instance_valid(last))
	assert_gt(_health().health, _health().max_health * 0.6)


func test_infected_set_them_off_and_the_authority_does_not() -> void:
	await open_sandbox("buffer/minefield")
	await _put(Vector2(-700, -400))
	var mines: Array[MilitaryMine] = _mines()
	var trooper: HumanUnit = HumanSystem.current(get_tree()).spawn(
		&"enemy.fca_trooper", mines[0].global_position, Layers.Level.STREET
	)
	await seconds(1.0)
	assert_eq(mines[0].state, MilitaryMine.State.BURIED)
	assert_false(trooper.health.is_dead())
	var husk: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", mines[34].global_position, Layers.Level.STREET
	)
	await seconds(1.0)
	assert_eq(husk.state, Infected.State.DEAD)


func test_a_bomb_clears_a_path_but_mines_leave_each_other_alone() -> void:
	await open_sandbox("buffer/minefield")
	await _put(Vector2(-700, -400))
	var count: Callable = func() -> int:
		return get_tree().get_nodes_in_group(MilitaryMine.GROUP).size()
	var middle: Vector2 = _mines()[17].global_position
	_mines()[17].explode()
	await seconds(1.0)
	assert_eq(count.call(), 34, "one misstep is one mine")
	var bomb: ThrowableDef = ThrowableDef.by_id(&"throwable.pipe_bomb")
	WeaponBlast.hurt(
		sandbox.player,
		middle,
		Layers.Level.STREET,
		bomb.blast["radius_m"] as float,
		bomb.blast,
		0.5,
		sandbox.player
	)
	await seconds(1.0)
	assert_lt(count.call(), 30)


func test_one_can_be_disarmed_and_stays_away() -> void:
	await open_sandbox("buffer/minefield")
	for mine: MilitaryMine in _mines().slice(1):
		mine.free()
	var last: MilitaryMine = _mines()[0]
	await _put(last.global_position + Vector2(-Units.m(0.9), 0))
	assert_true(await bot.use(last, 8.0))
	await seconds(0.2)
	assert_false(is_instance_valid(last))
	assert_eq(_health().health, _health().max_health)
	assert_eq(InventoryComponent.of(sandbox.player).count_of(&"item.chemicals"), 1)
	assert_eq(MilitarySystem.current(get_tree()).mines_disarmed, 1)
	assert_true(StoryRules.is_met({"if": "mines_disarmed", "min": 1.0}))
	assert_true(Services.save.is_destroyed(&"sandbox.mine.0"))
