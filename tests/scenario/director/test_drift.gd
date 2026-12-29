extends ScenarioTest
## A Drift of 60 in the streets of the town block.

const FRAMES: int = 300
const EAST: Vector2 = Vector2(700, -368)


func _open() -> DriftHorde:
	await open_sandbox("director/drift")
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	# The player only watches: a rule keeps the horde from hunting unless a test wants it.
	system.target_rules.append(func(_infected: Infected, _target: Node2D) -> bool: return false)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if (node as Infected).def_id != DriftHorde.DEF:
			node.queue_free()
	HealthComponent.of(sandbox.player).invulnerable = true
	(sandbox.player as PlayerController).place(Vector2(-700, -368), Layers.Level.STREET)
	WorldStreamer.current(get_tree()).load_now(sandbox.player.global_position)
	await bot.navigation_settled()
	await seconds(0.5)
	return get_tree().get_first_node_in_group(DriftHorde.GROUP) as DriftHorde


## Metres from the middle within which 9 of 10 members are.
func _spread(horde: DriftHorde) -> float:
	var middle: Vector2 = horde.centre()
	var distances: Array[float] = []
	for member: Infected in horde.members:
		distances.append(Units.to_metres(member.global_position.distance_to(middle)))
	distances.sort()
	return distances[floori(distances.size() * 0.9)]


func _in_walls(horde: DriftHorde) -> int:
	var count: int = 0
	for member: Infected in horde.members:
		var at: Vector2 = member.global_position
		var place: MapLocation = NightMapGrid.location_at(get_tree(), at)
		var grid: NightMapGrid = NightMapGrid.of(place)
		count += int(not grid.is_open(place.world_to_cell(at), Layers.Level.STREET))
	return count


func test_sixty_cross_the_town_as_one_body_inside_the_frame_budget() -> void:
	var horde: DriftHorde = await _open()
	assert_eq(get_tree().get_node_count_in_group(DriftHorde.GROUP), 1, "one horde")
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
	var arrived: Callable = func() -> bool: return horde.centre().distance_to(EAST) < Units.m(10.0)
	assert_true(await bot.wait_until(arrived, 90.0), "it arrives, now at %s" % horde.centre())
	assert_eq(horde.members.size(), 60, "with everybody")
	assert_lt(_spread(horde), 15.0, "still one body")
	assert_eq(_in_walls(horde), 0, "nobody inside a wall")


func test_a_loud_noise_turns_it_around() -> void:
	var horde: DriftHorde = await _open()
	horde.route = [EAST]
	await seconds(6.0)
	assert_gt(horde.centre().x, -1050.0, "on its way east")
	var noise: NoiseEvent = NoiseEvent.new()
	noise.position = Vector2(-1350, -368)
	noise.radius_m = 40.0
	Events.senses.noise_emitted.emit(noise)
	assert_eq(horde.mind, DriftHorde.Mind.LURED)
	var lured: Callable = func() -> bool:
		return horde.centre().distance_to(noise.position) < Units.m(7.0)
	assert_true(await bot.wait_until(lured, 30.0), "it goes to the noise, now %s" % horde.centre())


func test_one_sees_the_player_and_all_come() -> void:
	var horde: DriftHorde = await _open()
	InfectedSystem.current(get_tree()).target_rules.clear()
	(horde.members[30]).perception.alert_to(sandbox.player)
	horde.alarm(sandbox.player)
	await seconds(1.0)
	assert_eq(horde.mind, DriftHorde.Mind.HUNT)
	var near: Callable = func() -> bool:
		return horde.centre().distance_to(sandbox.player.global_position) < Units.m(6.0)
	assert_true(await bot.wait_until(near, 20.0), "now %s" % horde.centre())
