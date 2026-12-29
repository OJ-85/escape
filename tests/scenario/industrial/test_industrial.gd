extends ScenarioTest
## The machines in a yard: gas burns when somebody shoots, power moves between circuits, and
## the crane crushes whoever stands below it.

const YARD: String = "industrial/machine_yard"


func _open() -> void:
	await open_sandbox(YARD)
	WorldStreamer.current(get_tree()).load_now(Vector2.ZERO)
	await wait_physics_frames(3)


func _map() -> MapLocation:
	return get_tree().get_nodes_in_group(MapLocation.GROUP)[0] as MapLocation


func _cell(x: int, y: int) -> Vector2:
	return _map().cell_to_world(Vector2i(x, y))


func _plant() -> IndustrialPlant:
	return IndustrialSystem.current(get_tree()).plant_of(_map())


func _health() -> HealthComponent:
	return HealthComponent.of(sandbox.player)


func _put_player(x: int, y: int) -> void:
	sandbox.player.call(&"place", _cell(x, y), Layers.Level.STREET)
	await wait_physics_frames(3)


func _husk(x: int, y: int) -> Infected:
	return InfectedSystem.current(get_tree()).spawn(&"enemy.husk", _cell(x, y), Layers.Level.STREET)


func _all_of(type: String) -> Array[Node]:
	return sandbox.find_children("*", type, true, false)


func _switch(circuit: StringName) -> IndustrialSwitch:
	for node: Node in _all_of("IndustrialSwitch"):
		if (node as IndustrialSwitch).circuit == circuit:
			return node as IndustrialSwitch
	return null


func test_a_shot_in_the_gas_burns_every_pocket_in_the_hall() -> void:
	await _open()
	var husk: Infected = _husk(7, 5)
	watch_signals(IndustrialEvents.bus())
	NoiseEmitter.of(sandbox.player).emit_noise(&"noise.weapons.pistol")
	await seconds(0.5)
	assert_signal_not_emitted(IndustrialEvents.bus(), "gas_burned", "outside nothing happens")
	await _put_player(6, 10)
	_health().invulnerable = true
	await seconds(0.2)
	sandbox.player.global_position = _cell(7, 7)
	NoiseEmitter.of(sandbox.player).emit_noise(&"noise.weapons.pistol")
	await seconds(0.6)
	assert_signal_emit_count(IndustrialEvents.bus(), "gas_burned", 2, "one sets off the other")
	assert_eq(husk.state, Infected.State.DEAD)


func test_the_blast_hurts_the_player_but_not_through_a_wall() -> void:
	await _open()
	await _put_player(12, 14)
	IndustrialLeak.ignite_at(get_tree(), _cell(6, 5), Layers.Level.STREET)
	await seconds(0.5)
	assert_eq(_health().health, _health().max_health)
	await _put_player(9, 5)
	for node: Node in _all_of("IndustrialLeak"):
		(node as IndustrialLeak).pocket.fill = 1.0
	IndustrialLeak.ignite_at(get_tree(), _cell(6, 5), Layers.Level.STREET)
	await seconds(0.5)
	assert_lt(_health().health, _health().max_health * 0.7)


func test_closing_the_valve_makes_the_hall_safe() -> void:
	await _open()
	await _put_player(5, 11)
	var valve: IndustrialValve = _all_of("IndustrialValve")[0] as IndustrialValve
	assert_true(await bot.use(valve, 10.0))
	assert_false(_plant().is_open(&"main"))
	await seconds(Content.tuning(&"industrial").number("gas.clear_seconds"))
	watch_signals(IndustrialEvents.bus())
	IndustrialLeak.ignite_at(get_tree(), _cell(6, 5), Layers.Level.STREET)
	await seconds(0.5)
	assert_signal_not_emitted(IndustrialEvents.bus(), "gas_burned")


func test_gas_takes_the_breath_of_whoever_has_no_respirator() -> void:
	await _open()
	await _put_player(6, 6)
	var stamina: MeterComponent = MeterComponent.of(sandbox.player, MeterComponent.STAMINA)
	await seconds(2.0)
	assert_lt(stamina.value, stamina.maximum * 0.9)
	InventoryComponent.of(sandbox.player).equipment.add(ItemStack.create(&"item.respirator", 1))
	stamina.value = stamina.maximum
	await seconds(2.0)
	assert_eq(stamina.value, stamina.maximum)


func test_a_live_cable_sets_off_gas_by_itself() -> void:
	await _open()
	watch_signals(IndustrialEvents.bus())
	_plant().turn(&"side")
	assert_true(_plant().is_live(&"yard"))
	await seconds(Content.tuning(&"industrial").number("gas.fill_seconds") + 2.0)
	assert_signal_emitted(IndustrialEvents.bus(), "gas_burned")


func test_live_water_shocks_and_dead_water_does_not() -> void:
	await _open()
	var husk: Infected = _husk(16, 19)
	await _put_player(17, 19)
	await seconds(1.0)
	assert_eq(_health().health, _health().max_health)
	_switch(&"water").use()
	await seconds(1.2)
	assert_lt(_health().health, _health().max_health)
	var before: float = HealthComponent.of(husk).max_health
	assert_lt(HealthComponent.of(husk).health, before)


func test_a_third_circuit_trips_them_all() -> void:
	await _open()
	watch_signals(IndustrialEvents.bus())
	_switch(&"water").use()
	_switch(&"crane").use()
	assert_eq(_plant().live_count(), 0)
	assert_signal_emitted(IndustrialEvents.bus(), "grid_tripped")


func test_power_opens_the_shutter_and_the_load_crushes_what_is_below() -> void:
	await _open()
	var shutter: IndustrialShutter = _all_of("IndustrialShutter")[0] as IndustrialShutter
	assert_false(shutter.is_up)
	_switch(&"crane").use()
	await seconds(0.3)
	assert_true(shutter.is_up)
	await _put_player(34, 14)
	assert_true(await walk_to(_cell(34, 10)), "through the open shutter")
	var crane: IndustrialCrane = _all_of("IndustrialCrane")[0] as IndustrialCrane
	var control: IndustrialCraneControl = (
		_all_of("IndustrialCraneControl")[0] as IndustrialCraneControl
	)
	await seconds(1.0)
	assert_gt(crane.cycle.place, 0.1, "it travels")
	assert_true(await bot.use(control, 10.0))
	assert_eq(crane.cycle.phase, IndustrialCraneCycle.Phase.WARNING)
	var husk: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", crane.load_position(), Layers.Level.STREET
	)
	await seconds(Content.tuning(&"industrial").number("crane.warning_seconds") + 0.2)
	assert_eq(husk.state, Infected.State.DEAD)


func test_what_was_switched_stays_so_after_loading() -> void:
	await _open()
	var plant: IndustrialPlant = _plant()
	plant.turn(&"main")
	plant.throw(&"yard")
	Services.save.save_game(&"industrial_test")
	plant.turn(&"main")
	plant.throw(&"yard")
	Services.save.load_game(&"industrial_test")
	assert_false(_plant().is_open(&"main"))
	assert_false(_plant().is_live(&"yard"))
