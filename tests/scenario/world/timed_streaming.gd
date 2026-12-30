extends ScenarioTest
## Building the map near the player never stops the game.

const FRAME_LIMIT_MS: float = 20.0


func _at(cell: Vector2i) -> Vector2:
	var location: Node = get_tree().get_first_node_in_group(MapLocation.GROUP)
	return (location as MapLocation).cell_to_world(cell)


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
