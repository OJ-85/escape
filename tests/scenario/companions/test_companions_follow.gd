extends ScenarioTest
## Somebody goes with the player: over every roof, through the streets, up ladders and home.

const PLACES: Array[String] = ["block_b", "block_c", "block_d", "block_a"]
const LEG_CELLS: int = 15

var _witness: CompanionWitness = null


func _open(scene: String, run_seed: int = 1) -> void:
	sandbox = Bot.load_sandbox(scene)
	sandbox.run_seed = run_seed
	add_child_autofree(sandbox)
	bot = Bot.new(get_tree())
	await wait_physics_frames(3)
	HealthComponent.of(sandbox.player).invulnerable = true


func _system() -> CompanionSystem:
	return CompanionSystem.current(get_tree())


func _plan() -> RegionPlan:
	return sandbox.get(&"plan") as RegionPlan


func _bring() -> void:
	Debug.execute("companion companions.teo here")
	await bot.frames(3)
	HealthComponent.of(_system().find(CompanionWitness.TEO)).invulnerable = true
	_witness = CompanionWitness.new()
	sandbox.add_child(_witness)


func _put(at: Vector2, level: Layers.Level) -> void:
	sandbox.player.call(&"place", at, level)
	WorldStreamer.current(get_tree()).load_now(at)
	await bot.frames(3)


func test_a_companion_follows_over_every_roof_of_a_region() -> void:
	for run_seed: int in [1, 2]:
		await _open("worldgen/roofs", run_seed)
		var locations: Array[MapLocation] = []
		locations.assign(get_tree().get_nodes_in_group(MapLocation.GROUP))
		var runner: RoofRunner = RoofRunner.new(bot, _plan(), locations)
		var home: RegionPlace = _plan().place(&"location.worldgen.block_a")
		await _put(_plan().cell_to_world(home.cell + Vector2i(12, 12)), Layers.Level.ROOF)
		await _bring()
		for place_name: String in PLACES:
			var place: RegionPlace = _plan().place(StringName("location.worldgen." + place_name))
			if not await runner.run(place.cell + Vector2i(12, 12)):
				fail_test("the player, seed %d: %s" % [run_seed, runner.problem])
				return
			assert_true(
				await bot.wait_until(func() -> bool: return _witness.is_beside(4.0), 20.0),
				"beside the player on %s with seed %d" % [place_name, run_seed]
			)
		assert_eq(_witness.frames_by_level.keys(), [Layers.Level.ROOF], "never in the street")
		assert_eq(_witness.jumps, 0, "went the whole way with seed %d" % run_seed)
		gut.p("%s, companion %d" % [runner.legs, _witness.moves])
		assert_gt(_witness.moves, 1, "leaps and rides of their own")
		sandbox.free()


func test_a_companion_follows_across_millrace() -> void:
	await _open("millrace", 1)
	await _bring()
	var way: Array[Vector2i] = _way_to(_plan().crossing_cell(&"crossing.millrace_brennock"))
	for step: int in range(LEG_CELLS, way.size() + LEG_CELLS, LEG_CELLS):
		var cell: Vector2i = way[mini(step, way.size() - 1)]
		if not await bot.go_to(_plan().cell_to_world(cell), 48.0, 30.0):
			fail_test("the player is stuck on the way to %s" % cell)
			return
	assert_true(await bot.wait_until(func() -> bool: return _witness.is_beside(4.0), 20.0))
	assert_eq(_witness.jumps, 0, "walked all of it")
	gut.p("furthest behind: %.1f m" % _witness.furthest_m)


## One run shows only some of the places, so the second run adds those the first did not have.
func test_a_companion_follows_up_and_down_every_kind_of_ladder() -> void:
	var used: Dictionary[StringName, bool] = {}
	for run_seed: int in [1, 2]:
		await _open("millrace", run_seed)
		_witness = null
		for location: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
			for marker: MapMarker in (location as MapLocation).markers(&"link"):
				if marker.level == Layers.Level.STREET and not used.has(marker.save_id):
					used[marker.save_id] = true
					await _climb_together(marker)
		sandbox.free()
	assert_gt(used.size(), 8)


func _climb_together(marker: MapMarker) -> void:
	await _put(marker.global_position(), Layers.Level.STREET)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		node.queue_free()
	if _witness == null:
		await _bring()
	assert_true(await bot.wait_until(func() -> bool: return _witness.is_beside(4.0), 15.0))
	await bot.frames(3)
	var jumps: int = _witness.jumps
	for level: Layers.Level in [Layers.Level.STREET, Layers.Level.ROOF]:
		var link: TraversalLink = TraversalLink.nearest(
			get_tree(), sandbox.player.global_position, level, Units.m(3.0)
		)
		if link == null:
			continue
		await bot.go_to(link.global_position, 10.0, 5.0)
		link.use(sandbox.player)
		var moves: TraversalComponent = TraversalComponent.of(sandbox.player)
		assert_true(await bot.wait_until(func() -> bool: return not moves.is_moving(), 15.0))
		assert_true(
			await bot.wait_until(func() -> bool: return _witness.is_beside(4.0), 15.0),
			"%s from %s" % [marker.save_id, Layers.Level.find_key(level)]
		)
	assert_eq(_witness.jumps, jumps, marker.save_id)


## The shortest walk from the start, by plain search over the cells.
func _way_to(goal: Vector2i) -> Array[Vector2i]:
	var fill: RegionFill = sandbox.get(&"fill") as RegionFill
	var start: Vector2i = _plan().start_cell()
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
