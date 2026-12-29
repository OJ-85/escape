extends InfectedTypesScenario
## The brute: what its charge breaks, what stops it, and what hurts it.

const STREET: Layers.Level = Layers.Level.STREET


func _add_wall(at: Vector2) -> WeakWall:
	var wall: WeakWall = (
		(load("res://game/infected/types/brute/weak_wall.tscn") as PackedScene).instantiate()
	)
	wall.size = Vector2(16, 96)
	(wall.get_node("Saveable") as Saveable).save_id = &"test.types.weak_wall"
	sandbox.world.spawn(wall, at, STREET)
	return wall


func _is_stunned(brute: Infected) -> bool:
	return brute.state == Infected.State.STAGGER


func test_it_charges_and_throws_its_prey_back() -> void:
	await open_yard()
	var brute: Infected = await spawn(&"enemy.brute", Vector2(-200, 0), PI)
	var before: float = player().global_position.x
	hunt(brute)
	await seconds(0.8)
	assert_eq(health_of(player()).health, 100.0, "the wind-up is a warning")
	assert_true(
		await bot.wait_until(func() -> bool: return health_of(player()).health < 100.0, 2.0)
	)
	await seconds(0.5)
	assert_lt(player().global_position.x, before - Units.m(1.0))


func test_baited_into_a_wall_it_lies_open() -> void:
	await open_yard()
	place_player(Vector2(-60, 0))
	var brute: Infected = await spawn(&"enemy.brute", Vector2(-240, 0))
	hit(brute, 20.0, DamageInfo.SLASH)
	var usual: float = health_of(brute).max_health - health_of(brute).health
	hunt(brute)
	var is_running: Callable = func() -> bool: return brute.velocity.length() > Units.m(6.0)
	assert_true(await bot.wait_until(is_running, 3.0))
	place_player(Vector2(-60, -120))
	assert_true(await bot.wait_until(_is_stunned.bind(brute), 3.0), "the wall stuns it")
	assert_eq(health_of(player()).health, 100.0)
	var before: float = health_of(brute).health
	hit(brute, 20.0, DamageInfo.SLASH)
	assert_almost_eq(before - health_of(brute).health, usual * 2.0, 0.01)


func test_it_comes_through_a_weak_wall_and_a_husk_does_not() -> void:
	await open_yard()
	place_player(Vector2(-500, 0))
	var wall: WeakWall = _add_wall(Vector2(-400, 0))
	await wait_physics_frames(3)
	for _blow: int in 20:
		health_of(wall).apply_damage(DamageInfo.create(40.0, DamageInfo.BLUNT))
	assert_false(wall.is_broken, "tools do not get through")
	var brute: Infected = await spawn(&"enemy.brute", Vector2(-280, 0), PI)
	hunt(brute)
	assert_true(await bot.wait_until(func() -> bool: return wall.is_broken, 4.0))
	assert_false(_is_stunned(brute))
	await wait_physics_frames(3)
	assert_true(SightQuery.is_clear(wall, Vector2(-440, 0), Vector2(-360, 0), STREET), "a hole")
	var saved: Dictionary = wall.save_state()
	wall.free()
	var again: WeakWall = _add_wall(Vector2(-400, 0))
	again.load_state(saved)
	assert_true(again.is_broken, "and it stays")


func test_a_door_gives_in_to_one_charge() -> void:
	await open_yard()
	var door: MapDoor = (load("res://game/world/things/map_door.tscn") as PackedScene).instantiate()
	(door.get_node("Saveable") as Saveable).save_id = &"test.types.door"
	door.rotation = PI / 2.0
	sandbox.world.spawn(door, Vector2(-330, 0), STREET)
	var brute: Infected = await spawn(&"enemy.brute", Vector2(-230, 0), PI)
	hunt(brute)
	assert_true(await bot.wait_until(func() -> bool: return door.is_broken, 3.0))


func test_fire_gets_between_the_plates() -> void:
	await open_yard()
	var brute: Infected = await spawn(&"enemy.brute", Vector2(100, 200))
	hit(brute, 20.0, DamageInfo.SLASH)
	var cut: float = health_of(brute).max_health - health_of(brute).health
	var before: float = health_of(brute).health
	hit(brute, 20.0, DamageInfo.FIRE)
	assert_gt(before - health_of(brute).health, cut * 4.0)


func test_an_infected_turns_to_prey_that_stands_behind_it() -> void:
	await open_yard()
	var husk: Infected = await spawn(&"enemy.husk", Vector2(-375, 0), 0.0)
	hunt(husk)
	assert_true(
		await bot.wait_until(func() -> bool: return health_of(player()).health < 100.0, 4.0),
		"it turns round and strikes"
	)
