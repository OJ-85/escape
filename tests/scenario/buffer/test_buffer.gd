extends ScenarioTest
## The Buffer as a real world: the player crosses it on foot, gets onto its roofs and finds homes
## to claim. The machines of a post stand where the map says and die with its fuse box.

const PLACE: String = "location.buffer.%s"
## Runs to walk through. More seeds are checked without walking, in the unit tests.
const SEEDS: Array[int] = [1, 2, 3]
const LEG_CELLS: int = 15


func _open(run_seed: int = 1) -> void:
	sandbox = Bot.load_sandbox("buffer/region")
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


func test_the_player_walks_from_the_start_to_the_crossing() -> void:
	for run_seed: int in SEEDS:
		await _open(run_seed)
		var goal: Vector2i = _plan().crossing_cell(&"crossing.buffer_line")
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
	assert_gt(used, 0)


## Whether the player has room to go on after a climb.
func _can_walk_on() -> bool:
	var body: CharacterBody2D = sandbox.player as CharacterBody2D
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if not body.test_move(body.global_transform, direction * Units.m(1.5)):
			return true
	return false


func test_both_hideouts_can_be_claimed_once_they_are_clear() -> void:
	await _open()
	for place: String in ["pump_station", "last_house"]:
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


func test_the_fuse_box_darkens_a_post() -> void:
	await _open()
	var post: MapLocation = _location("post_kestrel")
	var box: MapMarker = post.markers(&"fuse_box")[0]
	await _put_player(box.global_position() + Vector2(0, Units.m(1)))
	var machines: Array[HumanMachine] = []
	for node: Node in get_tree().get_nodes_in_group(HumanSystem.UNITS):
		if node is HumanSentry:
			machines.append(node as HumanMachine)
	assert_eq(machines.size(), 3)
	MilitarySystem.current(get_tree()).cut(post.location_id)
	for machine: HumanMachine in machines:
		assert_false(machine.is_powered)


func test_nobody_shoots_at_the_player_in_the_signals_room() -> void:
	await _open()
	var wren: Vector2 = Vector2.ZERO
	for marker: MapMarker in _location("relay_station").markers(&"marker"):
		if marker.text("id", "") == "buffer.relay.wren":
			wren = marker.global_position()
	await _put_player(wren)
	await seconds(20.0)
	var health: HealthComponent = HealthComponent.of(sandbox.player)
	assert_eq(health.health, health.max_health)
	for node: Node in get_tree().get_nodes_in_group(HumanSystem.UNITS):
		assert_lt((node as HumanUnit).senses.awareness, 1.0, node.name)
