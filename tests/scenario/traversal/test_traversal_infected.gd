extends ScenarioTest
## Infected that vault and climb because of a tag, and those that cannot.

const STREET: Layers.Level = Layers.Level.STREET

var _player: PlayerController = null


func before_each() -> void:
	await open_sandbox("traversal/roof_course")
	GameClock.set_time(1, 23.5)
	_player = sandbox.player as PlayerController
	HealthComponent.of(_player).invulnerable = true


func _cell(x: float, y: float) -> Vector2:
	return (Vector2(x, y) + Vector2.ONE * 0.5) * Units.PER_METRE


func _spawn(id: StringName, x: float, y: float) -> Infected:
	WorldStreamer.current(get_tree()).load_now(_player.global_position)
	await bot.navigation_settled()
	var infected: Infected = InfectedSystem.current(get_tree()).spawn(id, _cell(x, y), STREET)
	await wait_physics_frames(2)
	infected.perception.alert_to(_player)
	infected.set_state(Infected.State.CHASE)
	return infected


func test_a_sprinter_vaults_the_fence_and_a_husk_does_not() -> void:
	_player.place(_cell(10, 11), STREET)
	await seconds(0.2)
	var husk: Infected = await _spawn(&"enemy.husk", 12, 17)
	var sprinter: Infected = await _spawn(&"enemy.sprinter", 8, 17)
	var is_over: Callable = func() -> bool: return sprinter.global_position.y < _cell(0, 13.4).y
	assert_true(await bot.wait_until(is_over, 6.0), "the sprinter is over the fence")
	await seconds(1.0)
	assert_false(_climber(sprinter).is_vaulting())
	assert_ne(
		sprinter.collision_mask & Layers.bit(Layers.Category.LOW, STREET), 0, "fences count again"
	)
	await seconds(3.0)
	assert_gt(husk.global_position.y, _cell(0, 14.5).y, "the husk is stuck behind it")


func test_a_climber_follows_onto_the_roof_and_a_sprinter_does_not() -> void:
	_player.place(_cell(2, 6), STREET)
	await seconds(0.2)
	var climber: Infected = await _spawn(&"enemy.sprinter", 1, 10)
	var moves: TraversalClimber = _climber(climber)
	moves.climbs = true
	var other: Infected = await _spawn(&"enemy.sprinter", 1, 2)
	await wait_physics_frames(3)
	_player.place(_cell(5, 6), Layers.Level.ROOF)
	var is_up: Callable = func() -> bool: return LevelBody.level_of(climber) == Layers.Level.ROOF
	assert_true(await bot.wait_until(is_up, 10.0), "up the pipe")
	assert_eq(climber.state, Infected.State.CHASE, "and still hunting")
	var is_close: Callable = func() -> bool:
		return climber.global_position.distance_to(_player.global_position) < Units.m(1.6)
	assert_true(await bot.wait_until(is_close, 5.0))
	assert_eq(LevelBody.level_of(other), STREET)


func _climber(infected: Infected) -> TraversalClimber:
	(sandbox.world.get_node("Traversal") as TraversalSystem).equip_infected()
	return infected.get_node(NodePath(TraversalClimber.NAME)) as TraversalClimber
