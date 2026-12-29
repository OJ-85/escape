extends ScenarioTest
## Brennock as a real world: the bot crosses it on foot and by roof, gets up and down every
## building, claims its homes and meets the people of the bus terminal.

const PLACE: String = "location.brennock.%s"
## Set by tools/brennock/nightly.sh: the seeds to cross, as "2 3". One crossing takes too long to
## walk several in every check. The unit tests look at 200 seeds without walking.
const SEEDS: String = "BRENNOCK_SEEDS"
const LEG_CELLS: int = 15
const START: String = "bridgehead"
const CROSSING: String = "freight_tunnel"


func _open(run_seed: int = 1) -> void:
	sandbox = Bot.load_sandbox("brennock")
	sandbox.run_seed = run_seed
	add_child_autofree(sandbox)
	bot = Bot.new(get_tree())
	await wait_physics_frames(3)
	# These tests are about the map. Fights have tests of their own.
	HealthComponent.of(sandbox.player).invulnerable = true


func _seeds(usual: Array[int]) -> Array[int]:
	var wanted: Array[int] = []
	for word: String in OS.get_environment(SEEDS).split(" ", false):
		wanted.append(word.to_int())
	return usual if wanted.is_empty() else wanted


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


func _climb(marker: MapMarker) -> bool:
	var from: Layers.Level = marker.level
	var link: TraversalLink = TraversalLink.nearest(
		get_tree(), marker.global_position(), from, Units.m(0.5)
	)
	link.use(sandbox.player)
	var arrived: Callable = func() -> bool:
		return _level() != from and not TraversalComponent.of(sandbox.player).is_moving()
	return await bot.wait_until(arrived, 5.0)


func test_the_player_walks_from_the_bridge_to_the_tunnel() -> void:
	for run_seed: int in _seeds([1]):
		await _open(run_seed)
		var goal: Vector2i = _plan().crossing_cell(&"crossing.brennock_stacks")
		var way: Array[Vector2i] = _way_to(goal)
		assert_gt(way.size(), 120, "the crossing is far from the start")
		# In legs, because only the ground near the player is there to find a path on.
		for step: int in range(LEG_CELLS, way.size() + LEG_CELLS, LEG_CELLS):
			var cell: Vector2i = way[mini(step, way.size() - 1)]
			if not await bot.go_to(_plan().cell_to_world(cell), 48.0, 30.0):
				fail_test("stuck on the way to %s with seed %d" % [cell, run_seed])
				return
		var at: Vector2i = _plan().world_to_cell(sandbox.player.global_position)
		assert_lt(at.distance_to(goal), 3.0, "arrived with seed %d" % run_seed)
		sandbox.free()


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


func test_the_bot_crosses_the_city_by_roof_only() -> void:
	for run_seed: int in _seeds([1]):
		await _open(run_seed)
		var up: MapMarker = _way_up(START)
		await _put_player(up.global_position())
		assert_true(await _climb(up), "gets onto the first roof")
		var locations: Array[MapLocation] = []
		locations.assign(get_tree().get_nodes_in_group(MapLocation.GROUP))
		var runner: RoofRunner = RoofRunner.new(bot, _plan(), locations)
		var goal: Vector2i = _plan().world_to_cell(_way_up(CROSSING).global_position())
		if not await runner.run(goal):
			fail_test("seed %d: %s" % [run_seed, runner.problem])
			return
		assert_eq(_level(), Layers.Level.ROOF)
		gut.p("seed %d: %s" % [run_seed, runner.legs])
		sandbox.free()


## Plans the ways in more layouts than the bot has time to run through.
func test_every_roof_is_joined_to_the_first_one() -> void:
	for run_seed: int in _seeds([10, 11, 12]):
		await _open(run_seed)
		var locations: Array[MapLocation] = []
		locations.assign(get_tree().get_nodes_in_group(MapLocation.GROUP))
		var runner: RoofRunner = RoofRunner.new(bot, _plan(), locations)
		var start: Vector2i = _plan().world_to_cell(_way_up(START).global_position())
		for link: Dictionary in RegionRoofways.new(_plan(), run_seed).links:
			for index: int in [link["a"], link["b"]]:
				var place: RegionPlace = _plan().places[index]
				var port: Vector2i = RegionRoofways.ports_of(place)[0]["cells"][0]
				# A port that no catwalk leads to is only the end of a walkway, but still roof.
				assert_gt(
					runner.way(start, port).size(), 0, "%s %d" % [place.location_id, run_seed]
				)
				assert_gt(
					runner.way(port, start).size(), 0, "%s %d" % [place.location_id, run_seed]
				)
		sandbox.free()


func _way_up(place: String) -> MapMarker:
	for marker: MapMarker in _location(place).markers(&"link"):
		if marker.level == Layers.Level.STREET and marker.text("to") == "roof":
			return marker
	return null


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
			assert_true(await _climb(marker), marker.save_id)
			assert_true(_can_walk_on(), "%s leads somewhere" % marker.save_id)
			used += 1
	assert_gt(used, 24)


## Whether the player has room to go on after a climb.
func _can_walk_on() -> bool:
	var body: CharacterBody2D = sandbox.player as CharacterBody2D
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if not body.test_move(body.global_transform, direction * Units.m(1.5)):
			return true
	return false


func test_both_hideouts_can_be_claimed_once_they_are_clear() -> void:
	await _open()
	for place: String in ["cannery_loft", "print_works"]:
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


func test_the_terminal_is_safe_and_full_of_people() -> void:
	await _open()
	var hall: MapMarker = null
	for marker: MapMarker in _location("bus_terminal").markers(&"marker"):
		if marker.text("id") == "brennock.terminal.hall":
			hall = marker
	await _put_player(hall.global_position())
	# People take their places about twice a second.
	await seconds(1.0)
	var people: NpcSystem = NpcSystem.current(get_tree())
	for id: StringName in [&"npc.main.osei", &"npc.main.sayre", &"npc.brennock.novak"]:
		assert_not_null(people.find(id), id)
	var near: float = Units.m(20)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var at: Vector2 = (node as Node2D).global_position
		assert_gt(at.distance_to(hall.global_position()), near, "no infected in the hall")
