extends ScenarioTest
## The budget: a Drift of 60 on the move inside a frame of 60 per second.

const FRAMES: int = 300
const EAST: Vector2 = Vector2(700, -368)


func test_a_moving_drift_holds_the_frame_budget() -> void:
	await open_sandbox("director/drift")
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	system.target_rules.append(func(_infected: Infected, _target: Node2D) -> bool: return false)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if (node as Infected).def_id != DriftHorde.DEF:
			node.queue_free()
	(sandbox.player as PlayerController).place(Vector2(-700, -368), Layers.Level.STREET)
	WorldStreamer.current(get_tree()).load_now(sandbox.player.global_position)
	await bot.navigation_settled()
	await seconds(0.5)
	var horde: DriftHorde = get_tree().get_first_node_in_group(DriftHorde.GROUP) as DriftHorde
	assert_eq(horde.members.size(), 60)
	horde.route = [EAST]
	var times: Array[float] = []
	var last: int = Time.get_ticks_usec()
	for frame: int in FRAMES:
		await get_tree().physics_frame
		var now: int = Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
	times.sort()
	var median: float = times[floori(FRAMES / 2.0)]
	gut.p("Frame: median %.2f ms, 95%% %.2f ms" % [median, times[floori(FRAMES * 0.95)]])
	assert_lt(median, 1000.0 / 60.0)
