extends ScenarioTest
## Characters can find their way between any two connected cells of a level, and only those.

const PAIRS: int = 60
## A path may be this much longer than the shortest walk from cell to cell.
const DETOUR: float = 1.1
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var _location: MapLocation = null


func after_each() -> void:
	Content.tuning(&"world").clear_overrides()
	super()


func test_corner_shop() -> void:
	await _check_map("world/corner_shop")


func test_pump_house() -> void:
	await _check_map("world/pump_house")


func test_town_block() -> void:
	await _check_map("world/town_block")


func _check_map(sandbox_name: String) -> void:
	Content.tuning(&"world").override("stream.load_radius_m", 1000.0)
	await open_sandbox(sandbox_name)
	_location = get_tree().get_first_node_in_group(MapLocation.GROUP) as MapLocation
	WorldStreamer.current(get_tree()).load_now(Vector2.ZERO)
	for node: Node in sandbox.find_children("*", "MapDoor", true, false):
		(node as MapDoor).unlock()
		(node as MapDoor).open()
	await _navigation_settled()
	for level: Layers.Level in [Layers.Level.BELOW, Layers.Level.STREET, Layers.Level.ROOF]:
		_check_level(level)


## The engine rebuilds its navigation map on another thread, in real time, while headless
## frames take almost none. So wait until the map has stopped changing for a while.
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


func _check_level(level: Layers.Level) -> void:
	var groups: Dictionary[Vector2i, int] = _connected_cells(level)
	var cells: Array[Vector2i] = groups.keys()
	if cells.is_empty():
		return
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 11
	var problems: PackedStringArray = []
	for _pair: int in PAIRS:
		var from: Vector2i = cells[random.randi() % cells.size()]
		var to: Vector2i = cells[random.randi() % cells.size()]
		var problem: String = _check_path(from, to, level, groups)
		if problem != "":
			problems.append("%s to %s: %s" % [from, to, problem])
	assert_eq("\n".join(problems), "", "%s paths" % Layers.LEVEL_NAMES[level])


func _check_path(
	from: Vector2i, to: Vector2i, level: Layers.Level, groups: Dictionary[Vector2i, int]
) -> String:
	var connected: bool = groups[from] == groups[to]
	var goal: Vector2 = _location.cell_to_world(to)
	var world: World2D = sandbox.get_world_2d()
	var path: PackedVector2Array = NavigationServer2D.map_get_path(
		world.navigation_map,
		_location.cell_to_world(from),
		goal,
		true,
		Layers.nav_bit(Layers.NavKind.WALK, level)
	)
	var arrives: bool = not path.is_empty() and path[path.size() - 1].distance_to(goal) < 1.0
	if arrives != connected:
		return "arrives is %s, not %s" % [arrives, connected]
	if not connected:
		return ""
	var walls: Array[Layers.Category] = [
		Layers.Category.SOLID, Layers.Category.LOW, Layers.Category.GAP
	]
	var length: float = 0.0
	for index: int in path.size() - 1:
		length += path[index].distance_to(path[index + 1])
		var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			path[index], path[index + 1], Layers.mask(walls, level)
		)
		if not world.direct_space_state.intersect_ray(ray).is_empty():
			return "crosses a wall between %s and %s" % [path[index], path[index + 1]]
	var shortest: float = Units.PER_METRE * _steps_between(from, to, groups)
	if length > shortest * DETOUR + 1.0:
		return "is %d units long, a plain walk is %d" % [length, shortest]
	return ""


func _steps_between(from: Vector2i, to: Vector2i, groups: Dictionary[Vector2i, int]) -> int:
	var steps: Dictionary[Vector2i, int] = {from: 0}
	var queue: Array[Vector2i] = [from]
	var at: int = 0
	while not steps.has(to):
		var cell: Vector2i = queue[at]
		at += 1
		for side: Vector2i in SIDES:
			if groups.has(cell + side) and not steps.has(cell + side):
				steps[cell + side] = steps[cell] + 1
				queue.append(cell + side)
	return steps[to]


## Gives every walkable cell the number of its connected group, by plain flood fill.
func _connected_cells(level: Layers.Level) -> Dictionary[Vector2i, int]:
	var groups: Dictionary[Vector2i, int] = {}
	for part: MapPart in _location.parts:
		if part.level == level:
			_add_open_cells(part, groups)
	var next: int = 1
	for start: Vector2i in groups:
		if groups[start] != 0:
			continue
		var queue: Array[Vector2i] = [start]
		groups[start] = next
		while not queue.is_empty():
			var cell: Vector2i = queue.pop_back()
			for side: Vector2i in SIDES:
				if groups.get(cell + side, -1) == 0:
					groups[cell + side] = next
					queue.append(cell + side)
		next += 1
	return groups


func _add_open_cells(part: MapPart, groups: Dictionary[Vector2i, int]) -> void:
	var corner: Vector2i = part.chunk * MapPart.CELLS
	for y: int in MapPart.CELLS:
		for x: int in MapPart.CELLS:
			if part.ground[y].unicode_at(x) != MapPart.NO_TILE:
				groups[corner + Vector2i(x, y)] = 0
	for numbers: PackedInt32Array in [part.solid, part.low, part.gap]:
		for rect: Rect2 in MapPart.rects(numbers, 1.0):
			for y: int in range(int(rect.position.y), int(rect.end.y)):
				for x: int in range(int(rect.position.x), int(rect.end.x)):
					groups.erase(corner + Vector2i(x, y))
	for data: Dictionary in part.markers:
		if data["type"] in [&"window", &"container"]:
			groups.erase(data["cell"])
