extends ScenarioTest
## The default sandbox room, with the placeholder actor.


func test_player_walks_and_is_stopped_by_walls() -> void:
	await open_sandbox("core/room")
	assert_true(await walk_to(Vector2(0, 100)), "reaches an open spot")
	await hold(&"move_left", 4.0)
	assert_almost_eq(sandbox.player.position.x, -341.0, 2.0, "stops at the west wall")


func test_walking_makes_noise() -> void:
	await open_sandbox("core/room")
	var heard: Array[NoiseEvent] = []
	var listen: Callable = func(noise: NoiseEvent) -> void: heard.append(noise)
	Events.senses.noise_emitted.connect(listen)
	await walk_to(Vector2(0, 150))
	Events.senses.noise_emitted.disconnect(listen)
	assert_gt(heard.size(), 0)
	assert_eq(heard[0].id, &"noise.walk")
	assert_eq(heard[0].source, sandbox.player)


func test_walls_block_only_their_own_level() -> void:
	await open_sandbox("core/room")
	sandbox.world.change_level(sandbox.player, Layers.Level.ROOF)
	await hold(&"move_left", 4.0)
	assert_lt(sandbox.player.position.x, -400.0, "walks over the street wall")


func test_sight_is_blocked_by_walls_on_the_same_level() -> void:
	await open_sandbox("core/room")
	var from: Vector2 = Vector2.ZERO
	var behind_pillar: Vector2 = Vector2(250, 0)
	var street: Layers.Level = Layers.Level.STREET
	assert_false(SightQuery.is_clear(sandbox, from, behind_pillar, street))
	assert_true(SightQuery.is_clear(sandbox, from, Vector2(0, 200), street))
	assert_true(SightQuery.is_clear(sandbox, from, behind_pillar, Layers.Level.ROOF))
