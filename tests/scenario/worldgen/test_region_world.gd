extends ScenarioTest
## A laid out region as a real world: it opens quickly, and characters find their way from its
## start to every place, across the seams between the ground and the locations.

const REGION: String = "worldgen/region"
const LOAD_LIMIT_MS: int = 10000
const SEEDS: Array[int] = [1, 2]
## A path may be this much longer than the shortest walk from cell to cell.
const DETOUR: float = 1.1


func after_each() -> void:
	Content.tuning(&"world").clear_overrides()
	super()


func _plan() -> RegionPlan:
	return sandbox.get(&"plan") as RegionPlan


func test_a_region_opens_in_time() -> void:
	var start: int = Time.get_ticks_msec()
	await open_sandbox(REGION)
	var spent: int = Time.get_ticks_msec() - start
	gut.p("The region opened in %d ms" % spent)
	assert_lt(spent, LOAD_LIMIT_MS)
	assert_gt(WorldStreamer.current(get_tree()).chunks().size(), 8)


func test_paths_lead_to_every_place() -> void:
	Content.tuning(&"world").override("stream.load_radius_m", 1000.0)
	for run_seed: int in SEEDS:
		await _open_whole_region(run_seed)
		var start: Vector2 = _plan().cell_to_world(_plan().start_cell())
		var problems: PackedStringArray = []
		for place: RegionPlace in _plan().places:
			for exit: Vector2i in place.info().exits:
				var problem: String = _path_problem(start, place.cell + exit)
				if problem != "":
					problems.append("%s: %s" % [place.location_id, problem])
		assert_eq("\n".join(problems), "", "paths with seed %d" % run_seed)
		sandbox.free()


func _open_whole_region(run_seed: int) -> void:
	sandbox = Bot.load_sandbox(REGION)
	sandbox.run_seed = run_seed
	sandbox.spawn_player = false
	add_child_autofree(sandbox)
	for node: Node in sandbox.find_children("*", "MapDoor", true, false):
		(node as MapDoor).unlock()
		(node as MapDoor).open()
	await _navigation_settled()


## The engine rebuilds its navigation map on another thread, in real time.
func _navigation_settled() -> void:
	var map: RID = sandbox.get_world_2d().navigation_map
	var last: int = -1
	var quiet_frames: int = 0
	while quiet_frames < 20:
		OS.delay_msec(5)
		await wait_physics_frames(1)
		var now: int = NavigationServer2D.map_get_iteration_id(map)
		quiet_frames = quiet_frames + 1 if now == last else 0
		last = now


func _path_problem(from: Vector2, to_cell: Vector2i) -> String:
	var goal: Vector2 = _plan().cell_to_world(to_cell)
	var world: World2D = sandbox.get_world_2d()
	var walk: int = Layers.nav_bit(Layers.NavKind.WALK, Layers.Level.STREET)
	var path: PackedVector2Array = NavigationServer2D.map_get_path(
		world.navigation_map, from, goal, true, walk
	)
	if path.is_empty() or path[-1].distance_to(goal) > 1.0:
		return "no way, it ends at %s" % [path[-1] if not path.is_empty() else from]
	var walls: Array[Layers.Category] = [Layers.Category.SOLID, Layers.Category.LOW]
	var length: float = 0.0
	for index: int in path.size() - 1:
		length += path[index].distance_to(path[index + 1])
		var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			path[index], path[index + 1], Layers.mask(walls, Layers.Level.STREET)
		)
		if not world.direct_space_state.intersect_ray(ray).is_empty():
			return "crosses a wall between %s and %s" % [path[index], path[index + 1]]
	var steps: int = _steps_to(to_cell)
	if length > steps * Units.PER_METRE * DETOUR + 1.0:
		return "is %d m long, a plain walk is %d m" % [Units.to_metres(length), steps]
	return ""


## The shortest walk from the start, by plain search over the cells.
func _steps_to(goal: Vector2i) -> int:
	var fill: RegionFill = sandbox.get(&"fill") as RegionFill
	var start: Vector2i = _plan().start_cell()
	var steps: PackedInt32Array = []
	steps.resize(fill.cells.size())
	var queue: PackedInt32Array = [start.y * fill.size.x + start.x]
	steps[queue[0]] = 1
	var target: int = goal.y * fill.size.x + goal.x
	var at: int = 0
	while steps[target] == 0 and at < queue.size():
		var index: int = queue[at]
		at += 1
		for step: int in [-1, 1, -fill.size.x, fill.size.x]:
			if steps[index + step] == 0 and RegionFill.is_walkable_kind(fill.cells[index + step]):
				steps[index + step] = steps[index] + 1
				queue.append(index + step)
	return steps[target] - 1
