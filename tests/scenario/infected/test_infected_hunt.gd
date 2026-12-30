extends ScenarioTest
## Infected in the yard: a wall stands between the player and a husk.


func _husk() -> Infected:
	return sandbox.world.find_child("Husk", true, false) as Infected


func _wait_for(condition: Callable, time_limit: float) -> bool:
	for frame: int in roundi(time_limit * Engine.physics_ticks_per_second):
		if condition.call() as bool:
			return true
		await wait_physics_frames(1)
	return false


func test_a_husk_walks_around_the_wall_to_a_noise() -> void:
	await open_sandbox("infected/yard")
	var husk: Infected = _husk()
	sandbox.player.position = Vector2(-900, -600)
	var spot: Vector2 = Vector2(-100, 0)
	var noise: NoiseEvent = NoiseEvent.new()
	noise.position = spot
	noise.radius_m = 12.0
	Events.senses.noise_emitted.emit(noise)
	assert_eq(husk.state, Infected.State.INVESTIGATE)
	assert_true(
		await _wait_for(func() -> bool: return husk.position.distance_to(spot) < 48.0, 20.0),
		"it arrives, now at %s" % husk.position
	)
	assert_true(
		await _wait_for(func() -> bool: return husk.state == Infected.State.IDLE, 10.0),
		"it finds nothing and calms down"
	)


func test_a_sprinter_chases_on_sight_attacks_and_loses_the_player() -> void:
	await open_sandbox("infected/yard")
	# By day, so that the player is lit. Sprinters do not sleep.
	GameClock.set_time(1, 12.0)
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	var sprinter: Infected = system.spawn(&"enemy.sprinter", Vector2(-700, 0), Layers.Level.STREET)
	watch_signals(Events.senses)
	var health: HealthComponent = HealthComponent.of(sandbox.player)
	assert_true(
		await _wait_for(func() -> bool: return health.health < health.max_health, 12.0),
		"it reaches the player and hits"
	)
	assert_signal_emitted_with_parameters(Events.senses, "player_noticed", [sprinter])
	var blow: float = sprinter.def.attack_damage * RunMode.current().damage_taken()
	var lost: float = health.max_health - health.health
	assert_between(lost, blow - 1.0, blow + 1.0, "one hit, once")

	sandbox.world.change_level(sandbox.player, Layers.Level.ROOF)
	assert_true(
		await _wait_for(
			func() -> bool:
				return sprinter.state in [Infected.State.INVESTIGATE, Infected.State.IDLE],
			12.0
		),
		"on a roof the player is lost"
	)
	assert_signal_emitted_with_parameters(Events.senses, "player_lost", [sprinter])
	# The first hit may have left a bleeding wound, so tell attacks from other damage.
	var hits: Array[StringName] = []
	var count: Callable = func(entity: Node, info: DamageInfo) -> void:
		gut.p("%s lost %.1f to %s" % [entity.name, info.amount, info.type])
		if entity == sandbox.player and info.meta.has(&"enemy"):
			hits.append(info.type)
	Events.combat.entity_damaged.connect(count)
	await seconds(3.0)
	Events.combat.entity_damaged.disconnect(count)
	assert_eq(hits.size(), 0, "attacks never cross levels")


func test_a_wall_hides_the_player() -> void:
	await open_sandbox("infected/yard")
	GameClock.set_time(1, 12.0)
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	var sprinter: Infected = system.spawn(&"enemy.sprinter", Vector2(60, 0), Layers.Level.STREET)
	sprinter.rotation = PI
	sandbox.player.position = Vector2(-100, 0)
	await wait_physics_frames(2)
	assert_eq(sprinter.perception.notice_rate(sandbox.player), 0.0)


func test_distant_infected_still_travel() -> void:
	await open_sandbox("infected/yard")
	var husk: Infected = _husk()
	# Nobody is near enough to see it, so it takes the cheapest steps.
	sandbox.player.position = Vector2(-Units.m(120), 0)
	await seconds(1.0)
	assert_eq(husk.detail, InfectedSystem.Detail.MINIMAL)
	husk.behaviour.investigate(Vector2(-100, 0))
	assert_true(
		await _wait_for(func() -> bool: return husk.position.x < -60.0, 30.0),
		"it gets around the wall, now at %s" % husk.position
	)
