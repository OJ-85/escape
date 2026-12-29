class_name RoofRunner
extends AStar2D
## Takes a bot over the roofs of a region without ever touching the street: along catwalks, over
## gaps and low walls, and down cables. Plans on the cells of the maps, then plays each leg.

enum Ground { FLOOR, LOW, GAP, SOLID }

const ROOF: Layers.Level = Layers.Level.ROOF
## A leap or a ride costs as much as this many steps, so the runner walks where it can.
const LEAP_COST: float = 12.0
const MAX_GAP: int = 4
const LEG_CELLS: int = 12
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

## Why the run ended early, or empty.
var problem: String = ""
## How many legs of each kind were played: "walk", "leap" and "ride".
var legs: Dictionary[String, int] = {"walk": 0, "leap": 0, "ride": 0}

var _bot: Bot = null
var _plan: RegionPlan = null
var _cells: Dictionary[Vector2i, Ground] = {}
var _ids: Dictionary[Vector2i, int] = {}


func _init(bot: Bot, plan: RegionPlan, locations: Array[MapLocation]) -> void:
	_bot = bot
	_plan = plan
	var cables: Array[Array] = []
	for location: MapLocation in locations:
		var corner: Vector2i = plan.world_to_cell(location.cell_to_world(Vector2i.ZERO))
		for part: MapPart in location.parts:
			if part.level == ROOF:
				_read(part, corner)
		for marker: MapMarker in location.markers(&"link"):
			if marker.level == ROOF and marker.text("kind") == "zipline":
				if marker.text("to") == "roof":
					var land: PackedStringArray = marker.text("land").split(" ")
					var end: Vector2i = Vector2i(land[0].to_int(), land[1].to_int())
					cables.append([corner + marker.cell, corner + end])
	for cell: Vector2i in _cells:
		if _cells[cell] == Ground.FLOOR:
			_ids[cell] = _ids.size()
			add_point(_ids[cell], Vector2(cell))
	for cell: Vector2i in _ids:
		for side: Vector2i in SIDES:
			_connect(cell, _landing(cell, side))
	for cable: Array in cables:
		_connect(cable[0] as Vector2i, cable[1] as Vector2i)


func _read(part: MapPart, corner: Vector2i) -> void:
	var from: Vector2i = corner + part.chunk * MapPart.CELLS
	for y: int in part.ground.size():
		for x: int in part.ground[y].length():
			var cell: Vector2i = from + Vector2i(x, y)
			if part.ground[y].unicode_at(x) != MapPart.NO_TILE:
				_cells[cell] = Ground.FLOOR
	for entry: Array in [
		[part.gap, Ground.GAP], [part.low, Ground.LOW], [part.solid, Ground.SOLID]
	]:
		for rect: Rect2 in MapPart.rects(entry[0] as PackedInt32Array, 1.0):
			for y: int in range(int(rect.position.y), int(rect.end.y)):
				for x: int in range(int(rect.position.x), int(rect.end.x)):
					_cells[from + Vector2i(x, y)] = entry[1]
	for data: Dictionary in part.markers:
		if data["type"] == &"container":
			_cells[corner + (data["cell"] as Vector2i)] = Ground.SOLID
		elif data["type"] == &"weak_roof":
			_keep_off(corner + (data["cell"] as Vector2i), data["props"] as Dictionary)


## There has to be a way around a roof that may have fallen in.
func _keep_off(from: Vector2i, props: Dictionary) -> void:
	var sides: PackedStringArray = (props["size"] as String).split("x")
	for y: int in sides[1].to_int():
		for x: int in sides[0].to_int():
			_cells[from + Vector2i(x, y)] = Ground.SOLID


func _connect(from: Vector2i, to: Vector2i) -> void:
	if from != to and _ids.has(from) and _ids.has(to):
		connect_points(_ids[from], _ids[to], false)


## The next cell, or where a vault or a jump lands. The cell itself when there is no way.
## A gap may have a low wall on either side, as in tools/mapc/validate.py.
func _landing(cell: Vector2i, side: Vector2i) -> Vector2i:
	var gap: int = 0
	var low_before: int = 0
	var low_after: int = 0
	for step: int in range(1, MAX_GAP + 4):
		var at: Vector2i = cell + side * step
		match _cells.get(at, Ground.SOLID):
			Ground.FLOOR:
				return at if gap <= MAX_GAP and maxi(low_before, low_after) <= 1 else cell
			Ground.GAP:
				if low_after > 0:
					return cell
				gap += 1
			Ground.LOW:
				if gap > 0:
					low_after += 1
				else:
					low_before += 1
			_:
				return cell
	return cell


func _compute_cost(from_id: int, to_id: int) -> float:
	var distance: float = get_point_position(from_id).distance_to(get_point_position(to_id))
	return distance if distance < 1.5 else distance + LEAP_COST


func _estimate_cost(from_id: int, end_id: int) -> float:
	return get_point_position(from_id).distance_to(get_point_position(end_id))


func is_roof(cell: Vector2i) -> bool:
	return _ids.has(cell)


func way(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if _ids.has(from) and _ids.has(to):
		for point: Vector2 in get_point_path(_ids[from], _ids[to]):
			result.append(Vector2i(point))
	return result


## Runs from where the player stands on a roof. Returns whether the bot got there by roof only.
func run(to: Vector2i) -> bool:
	var cells: Array[Vector2i] = way(_plan.world_to_cell(_bot.player.global_position), to)
	if cells.is_empty():
		problem = "there is no way over the roofs to %s" % to
		return false
	var at: int = 0
	while at < cells.size() - 1:
		var next: int = at + 1
		if _is_step(cells[at], cells[next]):
			while (
				next < cells.size() - 1
				and next - at < LEG_CELLS
				and _is_step(cells[next], cells[next + 1])
			):
				next += 1
			await _walk(cells[next])
		else:
			await _leap(cells[at], cells[next])
		if problem == "" and LevelBody.level_of(_bot.player) != ROOF:
			problem = "fell off the roof at %s" % cells[at]
		if problem != "":
			return false
		at = next
	return true


func _is_step(from: Vector2i, to: Vector2i) -> bool:
	return (to - from).length_squared() == 1


func _walk(cell: Vector2i) -> void:
	legs["walk"] += 1
	if not await _bot.go_to(_plan.cell_to_world(cell), 8.0, 20.0):
		problem = "stuck on the way to %s" % cell


func _leap(from: Vector2i, to: Vector2i) -> void:
	var traversal: TraversalComponent = TraversalComponent.of(_bot.player)
	var idle: Callable = func() -> bool: return not traversal.is_moving()
	var direction: Vector2 = Vector2(to - from).normalized()
	var link: TraversalLink = TraversalLink.nearest(
		_bot.tree, _plan.cell_to_world(from), ROOF, Units.m(0.5)
	)
	var goal: Vector2 = _plan.cell_to_world(to)
	if link != null and link.landing().distance_to(goal) < Units.m(0.5):
		legs["ride"] += 1
		link.use(_bot.player)
		await _bot.wait_until(idle, 15.0)
	else:
		legs["leap"] += 1
		# A tired runner has to catch their breath first.
		var stamina: MeterComponent = MeterComponent.of(_bot.player, MeterComponent.STAMINA)
		await _bot.wait_until(func() -> bool: return stamina.value > 40.0, 20.0)
		_bot.steer(direction)
		await _bot.frames(3)
		await _bot.press(&"traverse")
		await _bot.wait_until(idle, 5.0)
		_bot.steer(Vector2.ZERO)
	if _bot.player.global_position.distance_to(goal) > Units.m(1.6):
		problem = "missed the leap from %s to %s" % [from, to]
