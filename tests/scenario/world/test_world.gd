extends ScenarioTest
## The player in compiled maps: doors, links between levels, and chunks that come and go.

const FRAME_LIMIT_MS: float = 20.0


func _location() -> MapLocation:
	return get_tree().get_first_node_in_group(MapLocation.GROUP) as MapLocation


func _at(cell: Vector2i) -> Vector2:
	return _location().cell_to_world(cell)


func _thing(cell: Vector2i, level: Layers.Level = Layers.Level.STREET) -> MapThing:
	for node: Node in sandbox.find_children("*", "MapThing", true, false):
		var thing: MapThing = node as MapThing
		if thing.marker.cell == cell and thing.marker.level == level:
			return thing
	return null


func test_player_opens_a_door_and_walks_in() -> void:
	watch_signals(Events.world)
	await open_sandbox("world/corner_shop")
	assert_true(await walk_to(_at(Vector2i(7, 12))))
	assert_false(await walk_to(_at(Vector2i(7, 10)), 6.0, 1.0), "the closed door stops the player")
	await press(&"interact")
	assert_true((_thing(Vector2i(7, 11)) as MapDoor).is_open)
	assert_true(await walk_to(_at(Vector2i(7, 10))), "the open door lets the player in")
	assert_signal_emitted_with_parameters(
		Events.world, "location_entered", [&"location.sandbox.corner_shop"]
	)


func test_a_door_does_not_close_on_somebody() -> void:
	await open_sandbox("world/corner_shop")
	var door: MapDoor = _thing(Vector2i(7, 11)) as MapDoor
	door.open()
	await wait_physics_frames(2)
	assert_true(await walk_to(_at(Vector2i(7, 11))))
	assert_false(door.close())
	assert_true(await walk_to(_at(Vector2i(7, 13))))
	assert_true(door.close())


func test_closed_doors_and_walls_block_sight_and_windows_do_not() -> void:
	await open_sandbox("world/corner_shop")
	var street: Layers.Level = Layers.Level.STREET
	var door: MapDoor = _thing(Vector2i(7, 11)) as MapDoor
	var inside: Vector2 = _at(Vector2i(7, 10))
	var outside: Vector2 = _at(Vector2i(7, 13))
	assert_false(SightQuery.is_clear(sandbox, inside, outside, street))
	door.open()
	await wait_physics_frames(2)
	assert_true(SightQuery.is_clear(sandbox, inside, outside, street))
	var window: Vector2 = _at(Vector2i(14, 11))
	assert_true(
		SightQuery.is_clear(sandbox, window + Vector2(0, -32), window + Vector2(0, 32), street)
	)
	var growth: Vector2 = _at(Vector2i(21, 4))
	assert_false(
		SightQuery.is_clear(sandbox, growth + Vector2(-64, 0), growth + Vector2(64, 0), street)
	)


func test_player_climbs_to_the_roof_and_cannot_step_off() -> void:
	await open_sandbox("world/pump_house")
	var ladder: Vector2i = Vector2i(5, 4)
	sandbox.player.global_position = _at(ladder)
	await wait_physics_frames(3)
	await hold(&"interact", 0.7)
	await wait_physics_frames(3)
	assert_eq(LevelBody.level_of(sandbox.player), Layers.Level.ROOF)
	assert_false(await walk_to(_at(Vector2i(16, 4)), 6.0, 4.0), "the roof edge stops the player")
	assert_lt(sandbox.player.global_position.x, _at(Vector2i(14, 4)).x)
	for chunk: MapChunk in WorldStreamer.current(get_tree()).chunks():
		assert_eq(chunk.visible, chunk.part.level != Layers.Level.BELOW)
	assert_true(await walk_to(_at(ladder)))
	await hold(&"interact", 0.7)
	await wait_physics_frames(3)
	assert_eq(LevelBody.level_of(sandbox.player), Layers.Level.STREET)


func test_doors_keep_their_state_while_their_chunk_is_away() -> void:
	await open_sandbox("world/town_block")
	var streamer: WorldStreamer = WorldStreamer.current(get_tree())
	var near: Vector2 = _at(Vector2i(5, 18))
	streamer.load_now(near)
	var doors: Array[MapMarker] = _location().markers(&"door")
	var cell: Vector2i = doors[0].cell
	(_thing(cell) as MapDoor).unlock()
	(_thing(cell) as MapDoor).open()
	var far: Vector2 = _at(Vector2i(94, 62))
	sandbox.player.global_position = far
	streamer.load_now(far)
	await wait_physics_frames(3)
	assert_null(_thing(cell), "the chunk is gone")
	sandbox.player.global_position = near
	streamer.load_now(near)
	assert_true((_thing(cell) as MapDoor).is_open)


func test_ground_is_always_there_while_moving_fast() -> void:
	await open_sandbox("world/town_block")
	var location: MapLocation = _location()
	var streamer: WorldStreamer = WorldStreamer.current(get_tree())
	var most: int = 0
	for step: int in 240:
		sandbox.player.global_position = _at(Vector2i(1, 1)).lerp(
			_at(Vector2i(94, 62)), step / 240.0
		)
		await wait_process_frames(1)
		most = maxi(most, streamer.chunks().size())
		var here: Vector2i = Vector2i(
			Vector2(location.world_to_cell(sandbox.player.global_position)) / MapPart.CELLS
		)
		if step % 10 == 0:
			var is_ready: bool = streamer.chunks().any(
				func(chunk: MapChunk) -> bool: return chunk.is_built and chunk.part.chunk == here
			)
			assert_true(is_ready, "chunk %s" % here)
	assert_lt(most, location.parts.size(), "only part of the map is loaded")


## Runs across the map at sprint speed. Other programs can slow down any single frame, so the
## same crossing is timed three times and the best of the three counts.
func test_streaming_never_takes_a_long_frame() -> void:
	await open_sandbox("world/town_block")
	var best: float = INF
	for _run: int in 3:
		best = minf(best, await _slowest_frame_ms())
	gut.p("Slowest frame while streaming: %.1f ms" % best)
	assert_lt(best, FRAME_LIMIT_MS)


func _slowest_frame_ms() -> float:
	var from: Vector2 = _at(Vector2i(1, 21))
	var to: Vector2 = _at(Vector2i(94, 21))
	sandbox.player.global_position = from
	WorldStreamer.current(get_tree()).load_now(from)
	await wait_process_frames(30)
	var step: float = Units.m(6.5) / 60.0
	var slowest: float = 0.0
	var last: int = Time.get_ticks_usec()
	while sandbox.player.global_position.x < to.x:
		sandbox.player.global_position.x += step
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		slowest = maxf(slowest, (now - last) / 1000.0)
		last = now
	return slowest
