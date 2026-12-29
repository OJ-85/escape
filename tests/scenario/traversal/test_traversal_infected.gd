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


func _go_up() -> void:
	_player.place(_cell(5, 6), Layers.Level.ROOF)


func _is_up(infected: Infected) -> bool:
	return LevelBody.level_of(infected) == Layers.Level.ROOF


func test_a_sprinter_follows_onto_the_roof_and_a_husk_waits_below() -> void:
	_player.place(_cell(2, 6), STREET)
	await seconds(0.2)
	var sprinter: Infected = await _spawn(&"enemy.sprinter", 1, 10)
	var husk: Infected = await _spawn(&"enemy.husk", 1, 9)
	await seconds(0.3)
	_go_up()
	assert_true(await bot.wait_until(_is_up.bind(sprinter), 10.0), "up the pipe")
	assert_eq(sprinter.state, Infected.State.CHASE, "and still hunting")
	var is_close: Callable = func() -> bool:
		return sprinter.global_position.distance_to(_player.global_position) < Units.m(1.6)
	assert_true(await bot.wait_until(is_close, 8.0))
	assert_false(_is_up(husk))
	assert_eq(husk.state, Infected.State.CHASE, "it waits")
	var gives_up: Callable = func() -> bool: return husk.state != Infected.State.CHASE
	assert_true(await bot.wait_until(gives_up, 40.0), "but not for ever")
	assert_false(_is_up(husk))


func test_a_blow_throws_a_climber_back_down() -> void:
	_player.place(_cell(2, 6), STREET)
	await seconds(0.2)
	var sprinter: Infected = await _spawn(&"enemy.sprinter", 1, 10)
	_go_up()
	var moves: TraversalClimber = _climber(sprinter)
	assert_true(await bot.wait_until(moves.is_hanging, 10.0), "it hangs on the edge")
	await wait_physics_frames(3)
	assert_true(_is_up(sprinter), "within reach of the player")
	var before: float = HealthComponent.of(sprinter).health
	HealthComponent.of(sprinter).apply_damage(DamageInfo.create(1.0, DamageInfo.BLUNT))
	await wait_physics_frames(3)
	assert_false(_is_up(sprinter))
	assert_eq(sprinter.state, Infected.State.STAGGER)
	assert_lt(HealthComponent.of(sprinter).health, before - 5.0, "the fall hurts")


func _climber(infected: Infected) -> TraversalClimber:
	(sandbox.world.get_node("Traversal") as TraversalSystem).equip_infected()
	return infected.get_node(NodePath(TraversalClimber.NAME)) as TraversalClimber
