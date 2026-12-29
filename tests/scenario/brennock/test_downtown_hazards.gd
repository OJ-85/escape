extends ScenarioTest
## Weak roofs and car alarms in play.


func _player() -> PlayerController:
	return sandbox.player as PlayerController


func _roof() -> DowntownWeakRoof:
	for node: Node in get_tree().get_nodes_in_group(DowntownWeakRoof.GROUP):
		if (node as DowntownWeakRoof).covers(_player().global_position + Vector2(Units.m(3), 0)):
			return node as DowntownWeakRoof
	return null


func _alarm() -> DowntownCarAlarm:
	return get_tree().get_nodes_in_group(DowntownCarAlarm.GROUP)[0] as DowntownCarAlarm


## Back and forth over the roof, as fast or as slow as asked.
func _pace(roof: DowntownWeakRoof, tilt: float, laps: int) -> void:
	for lap: int in laps:
		var way: Vector2 = Vector2.RIGHT if lap % 2 == 0 else Vector2.LEFT
		var end: float = roof.global_position.x + way.x * (roof.size.x / 2.0 - 8.0)
		for _frame: int in 600:
			if roof.is_open or (end - _player().global_position.x) * way.x <= 0.0:
				break
			bot.steer(way * tilt)
			await bot.frames(1)
	bot.steer(Vector2.ZERO)


func test_careful_steps_are_safe() -> void:
	await open_sandbox("brennock/weak_roof")
	var roof: DowntownWeakRoof = _roof()
	await _pace(roof, 0.4, 4)
	assert_eq(roof.strain, 0.0)


func test_running_wears_it_out_until_it_falls_in() -> void:
	await open_sandbox("brennock/weak_roof")
	HealthComponent.of(_player()).heal(1000.0)
	var roof: DowntownWeakRoof = _roof()
	watch_signals(Events.senses)
	await _pace(roof, 1.0, 1)
	assert_false(roof.is_open, "once is safe")
	assert_gt(roof.strain, 0.2)
	await _pace(roof, 1.0, 12)
	assert_true(roof.is_open)
	await seconds(1.5)
	assert_eq(LevelBody.level_of(_player()), Layers.Level.STREET, "down it goes")
	assert_true(_player().has_control())
	assert_false(HealthComponent.of(_player()).is_dead())
	var probe: TraversalProbe = TraversalProbe.new(_player(), 11.0)
	assert_false(probe.can_stand(roof.global_position, Layers.Level.ROOF), "a hole is left")


func test_the_infected_fall_with_it() -> void:
	await open_sandbox("brennock/weak_roof")
	var roof: DowntownWeakRoof = _roof()
	var husk: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", roof.global_position, Layers.Level.ROOF
	)
	var before: float = HealthComponent.of(husk).health
	roof.collapse()
	await seconds(0.3)
	assert_eq(LevelBody.level_of(husk), Layers.Level.STREET)
	assert_lt(HealthComponent.of(husk).health, before)


func test_a_hole_stays_in_the_save() -> void:
	await open_sandbox("brennock/weak_roof")
	var roof: DowntownWeakRoof = _roof()
	roof.wear(0.4)
	var worn: Dictionary = JSON.parse_string(JSON.stringify(roof.save_state()))
	roof.load_state({})
	assert_eq(roof.strain, 0.0)
	roof.load_state(worn)
	assert_almost_eq(roof.strain, 0.4, 0.001)
	roof.load_state({"strain": 1.0, "open": true})
	await seconds(0.2)
	var probe: TraversalProbe = TraversalProbe.new(_player(), 11.0)
	assert_false(probe.can_stand(roof.global_position, Layers.Level.ROOF))


func test_a_car_lets_careful_people_by_and_screams_at_the_rest() -> void:
	await open_sandbox("brennock/car_alarm")
	var car: DowntownCarAlarm = _alarm()
	var beside: Vector2 = car.global_position + Vector2(0, -6)
	_player().global_position = beside + Vector2(-Units.m(4), 0)
	for _frame: int in 400:
		bot.steer(Vector2.RIGHT * 0.4)
		await bot.frames(1)
		if _player().global_position.x > beside.x + Units.m(4):
			break
	assert_eq(car.state, DowntownCarAlarm.State.ARMED, "slowly past it")
	watch_signals(Events.senses)
	for _frame: int in 200:
		bot.steer(Vector2.LEFT)
		await bot.frames(1)
		if car.state != DowntownCarAlarm.State.ARMED:
			break
	bot.steer(Vector2.ZERO)
	assert_eq(car.state, DowntownCarAlarm.State.RINGING, "in a hurry")
	await seconds(2.0)
	var heard: Array[StringName] = []
	for index: int in get_signal_emit_count(Events.senses, "noise_emitted"):
		var noise: NoiseEvent = get_signal_parameters(Events.senses, "noise_emitted", index)[0]
		heard.append(noise.id)
	assert_gt(heard.count(&"noise.brennock.car_alarm"), 1, "again and again")
	await seconds(Content.tuning(&"brennock").number("car_alarm.ring_seconds"))
	assert_eq(car.state, DowntownCarAlarm.State.DEAD, "until the battery is flat")


func test_patience_earns_a_battery() -> void:
	await open_sandbox("brennock/car_alarm")
	var car: DowntownCarAlarm = _alarm()
	_player().global_position = car.global_position + Vector2(0, 4)
	await seconds(0.2)
	assert_true(await bot.use(car, 6.0))
	assert_eq(car.state, DowntownCarAlarm.State.DEAD)
	assert_gt(InventoryComponent.of(_player()).count_of(&"item.battery"), 0)
