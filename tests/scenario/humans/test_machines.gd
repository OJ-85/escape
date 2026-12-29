extends HumansScenario
## Turrets, searchlights and drones.


func after_each() -> void:
	var def: EnemyDef = Content.enemies.get_def(&"enemy.fca_searchlight") as EnemyDef
	HumanTraits.of(def).sweep_dps = def.params["sweep_dps"]
	super()


func _machine(id: StringName, at_m: Vector2) -> HumanMachine:
	return add(id, at_m) as HumanMachine


func _exposure(at: Vector2) -> float:
	return SensesSystem.current(get_tree()).light_at(at, Layers.Level.STREET).x


## Keeps a searchlight still, so that places in and beside its beam stay there.
func _fixed_searchlight() -> HumanMachine:
	await open_sandbox("humans/yard")
	GameClock.set_time(1, 23.5)
	hide_player()
	var light: HumanMachine = _machine(&"enemy.fca_searchlight", Vector2(5, 3.5))
	light.global_rotation = PI
	light.traits.sweep_dps = 0.0
	await seconds(1.0)
	return light


func test_the_beam_lights_exactly_what_it_shows() -> void:
	var light: HumanMachine = await _fixed_searchlight()
	assert_true(light.lamp.enabled)
	var ambient: float = LightingSystem.current(get_tree()).ambient_exposure(
		light.global_position, Layers.Level.STREET
	)
	var from: Vector2 = light.lamp.global_position
	for gap_m: float in [2.0, 5.0, 9.0]:
		for degrees: float in [0.0, 8.0, 30.0, 180.0]:
			var way: Vector2 = Vector2.from_angle(PI + deg_to_rad(degrees)) * Units.m(gap_m)
			var expected: float = clampf(ambient + light.lamp.strength_at(from + way), 0.0, 1.0)
			var label: String = "%d m, %d degrees" % [gap_m, degrees]
			assert_almost_eq(_exposure(from + way), expected, 0.02, label)
			if degrees >= 30.0:
				assert_almost_eq(expected, ambient, 0.001, label)


func test_stepping_into_the_beam_gives_the_player_away() -> void:
	var light: HumanMachine = await _fixed_searchlight()
	var senses: SensesSystem = SensesSystem.current(get_tree())
	# Beside the beam, as near as inside it.
	sandbox.player.global_position = light.global_position + Vector2(-160, 130)
	await seconds(1.5)
	var outside: float = senses.visibility
	assert_eq(light.alert, HumanMachine.Alert.CALM)
	sandbox.player.global_position = light.global_position + Vector2(-200, 0)
	await seconds(0.2)
	assert_gt(senses.visibility, outside * 3.0, "the display shows it too")
	assert_almost_eq(
		LightSensor.of(sandbox.player).exposure, _exposure(sandbox.player.global_position), 0.05
	)
	assert_true(await until(func() -> bool: return light.alert == HumanMachine.Alert.CERTAIN, 3.0))


func test_a_wall_keeps_the_beam_off() -> void:
	var light: HumanMachine = await _fixed_searchlight()
	light.global_position = Vector2(64, 0)
	# Behind the wall in the middle of the yard.
	sandbox.player.global_position = Vector2(-310, 0)
	await seconds(2.0)
	assert_lt(LightSensor.of(sandbox.player).exposure, 0.2)
	assert_eq(light.alert, HumanMachine.Alert.CALM)


func test_a_searchlight_brings_troopers() -> void:
	var light: HumanMachine = await _fixed_searchlight()
	var trooper: Human = add(&"enemy.fca_trooper", Vector2(14, -8)) as Human
	trooper.global_rotation = 0.0
	sandbox.player.global_position = light.global_position + Vector2(-200, 0)
	player_health().invulnerable = true
	assert_true(await until(func() -> bool: return trooper.state == Human.State.FIGHT, 6.0))


func test_a_turret_warns_then_shoots_and_power_stops_it() -> void:
	await open_sandbox("humans/yard")
	sandbox.player.global_position = Vector2(-64, 0)
	var turret: HumanSentry = _machine(&"enemy.fca_turret", Vector2(5, 0)) as HumanSentry
	var noticed: Array[int] = []
	var hurt: Array[int] = []
	turret.alert_changed.connect(
		func(alert: HumanMachine.Alert) -> void:
			if alert == HumanMachine.Alert.CERTAIN:
				noticed.append(Engine.get_physics_frames())
	)
	player_health().damaged.connect(
		func(_info: DamageInfo) -> void: hurt.append(Engine.get_physics_frames())
	)
	assert_true(await until(func() -> bool: return not hurt.is_empty(), 8.0))
	assert_gt(hurt[0] - noticed[0], 30, "half a second to get away")
	turret.is_powered = false
	var before: float = player_health().health
	await seconds(2.0)
	assert_lte(before - player_health().health, 4.0, "only a wound may still bleed")


func test_a_drone_flies_its_route_and_follows_who_it_finds() -> void:
	await open_sandbox("humans/yard")
	hide_player()
	var drone: HumanDrone = _machine(&"enemy.fca_drone", Vector2(2, 0)) as HumanDrone
	drone.route = [Vector2(64, 0), Vector2(0, 100)]
	var arrived: Callable = func() -> bool:
		return drone.global_position.distance_to(Vector2(0, 100)) < 40.0
	assert_true(await until(arrived, 10.0))
	sandbox.player.global_position = Vector2(-100, 60)
	drone.senses.alert_to(sandbox.player)
	await seconds(0.5)
	assert_eq(drone.alert, HumanMachine.Alert.CERTAIN)
	assert_true(await bot.walk_to(Vector2(-240, 300)))
	await seconds(1.0)
	var gap: float = drone.global_position.distance_to(sandbox.player.global_position)
	assert_lt(Units.to_metres(gap), 5.0, "it stays with the player")


func _noise(at: Vector2, radius_m: float) -> NoiseEvent:
	var noise: NoiseEvent = NoiseEvent.new()
	noise.position = at
	noise.radius_m = radius_m
	noise.source = sandbox.player
	return noise


func test_a_drone_loses_who_goes_indoors() -> void:
	await open_sandbox("humans/yard")
	sandbox.player.global_position = Vector2(-250, 60)
	var roof: InteriorShade = InteriorShade.new()
	roof.size = Vector2(320, 320)
	roof.position = Vector2(-500, 60)
	sandbox.world.add_child(roof)
	var drone: HumanDrone = _machine(&"enemy.fca_drone", Vector2(-3, 2)) as HumanDrone
	drone.senses.alert_to(sandbox.player)
	await seconds(1.0)
	assert_eq(drone.alert, HumanMachine.Alert.CERTAIN)
	(sandbox.player as PlayerController).place(roof.position, Layers.Level.STREET)
	await seconds(0.5)
	assert_false(drone.senses.sees_target, "it does not call others in")
	var entered: Array[bool] = [false]
	var calm: Callable = func() -> bool:
		entered[0] = entered[0] or roof.covers(drone.global_position)
		return drone.alert == HumanMachine.Alert.CALM
	assert_true(await until(calm, 20.0))
	drone.hear(_noise(roof.position, 10.0), 1.0)
	await seconds(4.0)
	assert_false(entered[0] or roof.covers(drone.global_position), "it stays outside")


func test_infected_leave_machines_alone() -> void:
	await open_sandbox("humans/yard")
	hide_player()
	var turret: HumanMachine = _machine(&"enemy.fca_turret", Vector2(5, 0))
	var sprinter: Infected = add_infected(&"enemy.sprinter", Vector2(-3, 0))
	assert_false(sprinter.system.may_target(sprinter, turret))
	assert_true(await until(func() -> bool: return sprinter.state == Infected.State.DEAD, 20.0))


func test_a_machine_that_loses_power_lets_go_of_the_player() -> void:
	await open_sandbox("humans/yard")
	var turret: HumanMachine = _machine(&"enemy.fca_turret", Vector2(0, 0))
	var lost: Array[Node] = []
	var on_lost: Callable = func(by: Node) -> void: lost.append(by)
	Events.senses.player_lost.connect(on_lost)
	turret.alert = HumanMachine.Alert.CERTAIN
	turret.senses.alert_to(sandbox.player)
	turret.is_powered = false
	Events.senses.player_lost.disconnect(on_lost)
	assert_eq(lost.size(), 1, "whoever counts hunters is told")
	assert_eq(turret.alert, HumanMachine.Alert.CALM)
