extends ScenarioTest
## Coldwater Valley as a real world: the player crosses it on foot, climbs the fire tower, finds
## homes to claim and somebody to trade with. Places load only when the player comes near.

const PLACE: String = "location.coldwater.%s"
## The ways to walk, by seed. Two hundred seeds are checked without walking, in the unit tests.
const WALKS: Dictionary[int, Array] = {
	1: [&"crossing.coldwater_buffer", &"crossing.stacks_coldwater"],
	2: [&"crossing.stacks_coldwater"],
}
const LEG_CELLS: int = 15


func _open(run_seed: int = 1) -> void:
	sandbox = Bot.load_sandbox("coldwater")
	sandbox.run_seed = run_seed
	add_child_autofree(sandbox)
	bot = Bot.new(get_tree())
	await wait_physics_frames(3)
	# These tests are about the map. Fights have tests of their own.
	HealthComponent.of(sandbox.player).invulnerable = true


func _plan() -> RegionPlan:
	return sandbox.get(&"plan") as RegionPlan


func _location(place: String) -> MapLocation:
	for node: Node in sandbox.find_children("*", "MapLocation", true, false):
		if (node as MapLocation).location_id == StringName(PLACE % place):
			return node as MapLocation
	return null


func _put_player(at: Vector2, level: Layers.Level = Layers.Level.STREET) -> void:
	sandbox.player.call(&"place", at, level)
	WorldStreamer.current(get_tree()).load_now(at)
	await wait_physics_frames(3)


func _kill_infected() -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		HealthComponent.of(node).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))
	await wait_physics_frames(3)


func _level() -> Layers.Level:
	return LevelBody.level_of(sandbox.player)


func test_the_player_walks_from_the_start_to_both_crossings() -> void:
	for run_seed: int in WALKS:
		await _open(run_seed)
		for crossing: StringName in WALKS[run_seed]:
			var here: Vector2i = _plan().world_to_cell(sandbox.player.global_position)
			var way: Array[Vector2i] = _way(here, _plan().crossing_cell(crossing))
			assert_gt(way.size(), 50, "%s is far away" % crossing)
			await _walk(way, run_seed)
		sandbox.free()


## In legs, because only the ground near the player is there to find a path on.
func _walk(way: Array[Vector2i], run_seed: int) -> void:
	for step: int in range(LEG_CELLS, way.size() + LEG_CELLS, LEG_CELLS):
		var cell: Vector2i = way[mini(step, way.size() - 1)]
		if not await bot.go_to(_plan().cell_to_world(cell), 48.0, 30.0):
			fail_test("stuck on the way to %s with seed %d" % [cell, run_seed])
			return
	var at: Vector2i = _plan().world_to_cell(sandbox.player.global_position)
	assert_lt(at.distance_to(way.back() as Vector2i), 3.0, "arrived with seed %d" % run_seed)


## The shortest walk, by plain search over the cells.
func _way(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var fill: RegionFill = sandbox.get(&"fill") as RegionFill
	var from: Dictionary[Vector2i, Vector2i] = {start: start}
	var queue: Array[Vector2i] = [start]
	var index: int = 0
	while not from.has(goal) and index < queue.size():
		var here: Vector2i = queue[index]
		index += 1
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not from.has(here + step) and fill.is_walkable(here + step):
				from[here + step] = here
				queue.append(here + step)
	var way: Array[Vector2i] = []
	var at: Vector2i = goal
	while from.has(at) and at != start:
		way.push_front(at)
		at = from[at]
	return way


func test_every_way_up_and_down_works() -> void:
	await _open()
	var used: int = 0
	for place: RegionPlace in _plan().places:
		var map: MapLocation = _location(String(place.location_id).get_slice(".", 2))
		for marker: MapMarker in map.markers(&"link"):
			if marker.level != Layers.Level.STREET:
				continue
			await _put_player(marker.global_position())
			await _kill_infected()
			var link: TraversalLink = TraversalLink.nearest(
				get_tree(), marker.global_position(), Layers.Level.STREET, 8.0
			)
			link.use(sandbox.player)
			var arrived: Callable = func() -> bool:
				return (
					_level() != Layers.Level.STREET
					and not TraversalComponent.of(sandbox.player).is_moving()
				)
			assert_true(await bot.wait_until(arrived, 5.0), marker.save_id)
			assert_true(_can_walk_on(), "%s leads somewhere" % marker.save_id)
			used += 1
	assert_eq(used, 1, "the valley is flat, except for the fire tower")


## Whether the player has room to go on after a climb.
func _can_walk_on() -> bool:
	var body: CharacterBody2D = sandbox.player as CharacterBody2D
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if not body.test_move(body.global_transform, direction * Units.m(1.5)):
			return true
	return false


func test_both_hideouts_can_be_claimed_once_they_are_clear() -> void:
	await _open()
	for place: String in ["ranger_station", "orchard_farm"]:
		var board: MapMarker = _location(place).markers(&"hideout")[0]
		await _put_player(board.global_position() + Vector2(0, Units.m(1)))
		var home: Hideout = null
		for node: Node in sandbox.find_children("*", "Hideout", true, false):
			if (node as Hideout).area.location == board.location:
				home = node as Hideout
		assert_eq(home.claim_problem(), &"hideout.claim.not_clear", place)
		await _kill_infected()
		assert_eq(home.claim_problem(), &"", place)
		assert_true(await bot.use(home, 10.0), "%s has a board within reach" % place)
		assert_true(home.state.is_claimed, place)


func test_the_dens_open_below_their_buildings() -> void:
	await _open()
	for den_name: String in ["mine", "sawmill", "creamery"]:
		var way_in: MapMarker = _location(den_name).markers(&"den")[0]
		await _put_player(way_in.global_position() + Vector2(0, Units.m(1)))
		var entrance: Node2D = null
		for node: Node in sandbox.find_children("*", "DenEntrance", true, false):
			if (node as DenEntrance).den_id == StringName("den.coldwater.%s" % den_name):
				entrance = node as Node2D
		assert_true(await bot.use(entrance, 10.0), "a way into the %s" % den_name)
		await seconds(0.3)
		var system: DenSystem = DenSystem.current(get_tree())
		assert_true(system.is_open(), den_name)
		assert_eq(LevelBody.level_of(sandbox.player), Layers.Level.BELOW, den_name)
		Debug.execute("den leave")
		await seconds(0.3)


func test_the_trader_can_be_spoken_to() -> void:
	await _open()
	var door: Vector2 = _location("choir_hall").markers(&"exit")[0].global_position()
	await _put_player(door)
	# People take their places about twice a second.
	await seconds(1.0)
	var trader: Node2D = NpcSystem.current(get_tree()).find(&"npc.coldwater.wick")
	assert_not_null(trader)
	assert_true(await bot.use(trader, 40.0))
	assert_true(DialogueStage.current(get_tree()).is_open())


func test_the_choir_leaves_a_visitor_in_peace() -> void:
	await _open()
	await _put_player(_location("choir_hall").markers(&"exit")[0].global_position())
	await seconds(3.0)
	var hall: MapLocation = _location("choir_hall")
	var grounds: Rect2 = Rect2(hall.global_position, Vector2(hall.size_cells) * Units.PER_METRE)
	var threats: int = 0
	for group: StringName in [HumanSystem.UNITS, Groups.INFECTED]:
		for node: Node in get_tree().get_nodes_in_group(group):
			threats += int(grounds.has_point((node as Node2D).global_position))
	assert_eq(threats, 0, "nobody in the settlement attacks")
