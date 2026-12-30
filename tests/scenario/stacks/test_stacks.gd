extends ScenarioTest
## The Stacks as a real world: the player crosses it on foot, gets onto its roofs, finds homes to
## claim and somebody to trade with. Every place is loaded only when the player comes near.

const PLACE: String = "location.stacks.%s"
## Runs to walk through. More seeds are checked without walking, in the unit tests.
const SEEDS: Array[int] = [1, 2, 3]
const LEG_CELLS: int = 15
## In which every place has to come up once.
const MOST_RUNS: int = 12


func _open(run_seed: int = 1) -> void:
	sandbox = Bot.load_sandbox("stacks/stacks")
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
		var goal: Vector2i = _plan().crossing_cell(&"crossing.stacks_coldwater")
		var way: Array[Vector2i] = _way_to(goal)
		assert_gt(way.size(), 120, "the crossing is far from the start")
		# In legs, because only the ground near the player is there to find a path on.
		for step: int in range(LEG_CELLS, way.size() + LEG_CELLS, LEG_CELLS):
			var cell: Vector2i = way[mini(step, way.size() - 1)]
			if not await bot.go_to(_plan().cell_to_world(cell), 48.0, 30.0):
				var at_cell: Vector2i = _plan().world_to_cell(sandbox.player.global_position)
				var stuck: String = "stuck at %s on the way to %s with seed %d"
				fail_test(stuck % [at_cell, cell, run_seed])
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
	var left: Dictionary[StringName, bool] = _places_to_climb()
	assert_gt(left.size(), 8)
	for run_seed: int in range(1, MOST_RUNS + 1):
		await _open(run_seed)
		for place: RegionPlace in _plan().places:
			if left.erase(place.location_id):
				await _climb_in(_location(String(place.location_id).get_slice(".", 2)))
		sandbox.free()
		if left.is_empty():
			break
	assert_eq(left.keys(), [], "climbed everywhere")


func _places_to_climb() -> Dictionary[StringName, bool]:
	var def: RegionDef = RegionDef.find(&"region.stacks")
	var ids: Array = def.sites["pool"] + def.drawn["scenes"]["pool"]
	for entry: Dictionary in def.landmarks + def.crossings:
		ids.append(entry["location"])
	var result: Dictionary[StringName, bool] = {}
	for id: String in ids:
		if not RegionPlaceInfo.of(StringName(id)).markers(&"link").is_empty():
			result[StringName(id)] = true
	return result


func _climb_in(map: MapLocation) -> void:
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


## Whether the player has room to go on after a climb.
func _can_walk_on() -> bool:
	var body: CharacterBody2D = sandbox.player as CharacterBody2D
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if not body.test_move(body.global_transform, direction * Units.m(1.5)):
			return true
	return false


func test_both_hideouts_can_be_claimed_once_they_are_clear() -> void:
	await _open()
	for place: String in ["pilot_house", "signal_box"]:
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
	for den_name: String in ["cold_store", "grain_silos", "refinery"]:
		var way_in: MapMarker = _location(den_name).markers(&"den")[0]
		await _put_player(way_in.global_position() + Vector2(0, Units.m(1)))
		var entrance: Node2D = null
		for node: Node in sandbox.find_children("*", "DenEntrance", true, false):
			if (node as DenEntrance).den_id == StringName("den.stacks.%s" % den_name):
				entrance = node as Node2D
		assert_true(await bot.use(entrance, 10.0), "a way into the %s" % den_name)
		await seconds(0.3)
		var system: DenSystem = DenSystem.current(get_tree())
		assert_true(system.is_open(), den_name)
		assert_eq(LevelBody.level_of(sandbox.player), Layers.Level.BELOW, den_name)
		Debug.execute("den leave")
		await seconds(0.3)


func test_the_dens_without_a_boss_die_with_their_heart() -> void:
	for den_name: String in ["cold_store", "grain_silos"]:
		await open_sandbox("stacks/" + den_name)
		HealthComponent.of(sandbox.player).invulnerable = true
		var system: DenSystem = DenSystem.current(get_tree())
		var place: MapLocation = system.get_tree().get_first_node_in_group(MapLocation.GROUP)
		await _put_player(
			place.markers(&"den_heart")[0].global_position() + Vector2(0, -Units.m(1)),
			Layers.Level.BELOW
		)
		var heart: DenGrowth = null
		for node: Node in get_tree().get_nodes_in_group(DenGrowth.GROUP):
			if (node as DenGrowth).is_heart:
				heart = node as DenGrowth
		assert_true(await bot.use(heart, 10.0), den_name)
		assert_true(system.state_of(StringName("den.stacks." + den_name)).is_cleared, den_name)
		sandbox.free()


func test_the_people_of_the_dock_are_at_home() -> void:
	await _open()
	for marker: MapMarker in _location("ferry_dock").markers(&"spawn"):
		# People take their places about twice a second, and never appear in plain sight. So come
		# from further away, as somebody on foot does.
		for metres: float in [22.0, 4.0]:
			await _put_player(marker.global_position() + Vector2(0, Units.m(metres)))
			await seconds(1.0)
		var id: StringName = StringName(marker.props["npc"] as String)
		assert_not_null(NpcSystem.current(get_tree()).find(id), id)


func test_the_trader_can_be_spoken_to() -> void:
	await _open()
	var pier: MapMarker = _location("ferry_dock").markers(&"marker")[-1]
	await _put_player(pier.global_position())
	await seconds(1.0)
	var trader: Node2D = NpcSystem.current(get_tree()).find(&"npc.stacks.mercer")
	assert_not_null(trader)
	assert_true(await bot.use(trader, 40.0))
	assert_true(DialogueStage.current(get_tree()).is_open())


func test_the_scavengers_hold_the_scrapyard() -> void:
	# Not every run has the scrapyard, so look for one that does.
	for run_seed: int in range(1, 20):
		await _open(run_seed)
		if _location("scrapyard") != null:
			break
		sandbox.free()
	await _put_player(_location("scrapyard").markers(&"exit")[0].global_position())
	var kinds: Array[StringName] = []
	for node: Node in get_tree().get_nodes_in_group(HumanSystem.UNITS):
		kinds.append((node as HumanUnit).def.id)
	assert_eq(kinds.count(&"enemy.scavenger"), 2)
	assert_eq(kinds.count(&"enemy.scavenger_gunman"), 1)
