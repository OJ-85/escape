class_name DriftField
extends RefCounted
## A flow field: for every cell around the horde, which way leads to the goal. It is worked out
## once for everybody, a few cells per frame, while the old one stays in use.

enum Cell { UNKNOWN, OPEN, CLOSED }
enum Step { REACH, FLOW, READY }

## Cells along one side. One cell is one metre.
const SIDE: int = 96
const NONE: int = -1
const DIRECTIONS: Array[Vector2i] = [
	Vector2i.RIGHT,
	Vector2i.DOWN,
	Vector2i.LEFT,
	Vector2i.UP,
	Vector2i(1, 1),
	Vector2i(-1, 1),
	Vector2i(-1, -1),
	Vector2i(1, -1)
]

var level: Layers.Level = Layers.Level.STREET
## Where the field really leads: the place nearest to the wish that can be walked to.
var goal: Vector2 = Vector2.INF
var is_ready: bool:
	get:
		return _step == Step.READY

var _host: Node2D = null
var _corner: Vector2i = Vector2i.ZERO
var _cells: PackedByteArray = []
var _distance: PackedInt32Array = []
var _queue: PackedInt32Array = []
var _head: int = 0
var _step: Step = Step.READY
var _wish: Vector2 = Vector2.ZERO
var _best: int = NONE
var _best_distance: float = INF


## `from` is where the horde stands, on open ground.
func _init(host: Node2D, from: Vector2, wish: Vector2, on_level: Layers.Level) -> void:
	_host = host
	level = on_level
	_wish = wish
	@warning_ignore("integer_division")
	_corner = (
		_cell_of((from + wish.clamp(from - _half(), from + _half())) / 2.0)
		- (Vector2i.ONE * (SIDE / 2))
	)
	_cells.resize(SIDE * SIDE)
	_distance.resize(SIDE * SIDE)
	_begin(_index(_cell_of(from)))
	_step = Step.REACH


## Works on up to this many cells.
func advance(cells: int) -> void:
	for _cell: int in cells:
		if _step == Step.READY:
			return
		if _head >= _queue.size():
			_finish_step()
			continue
		var index: int = _queue[_head]
		_head += 1
		if _step == Step.REACH:
			var away: float = _centre(index).distance_squared_to(_wish)
			if away < _best_distance:
				_best_distance = away
				_best = index
		_spread(index)


## Steps to the goal from here, or NONE where the horde cannot be.
func distance_at(at: Vector2) -> int:
	var index: int = _index(_cell_of(at))
	return NONE if index == NONE else _distance[index]


## Which way to walk from here. Zero at the goal and outside the field.
func direction_at(at: Vector2) -> Vector2:
	var here: Vector2i = _cell_of(at)
	var index: int = _index(here)
	if index == NONE:
		return Vector2.ZERO
	var lost: bool = _distance[index] == NONE
	var best: int = _distance[index] if not lost else SIDE * SIDE
	var towards: Vector2i = Vector2i.ZERO
	for side: Vector2i in DIRECTIONS:
		var next: int = _index(here + side)
		if next == NONE or _distance[next] == NONE or _distance[next] >= best:
			continue
		if not lost and not _is_passable(here, side):
			continue
		best = _distance[next]
		towards = side
	if towards == Vector2i.ZERO:
		return Vector2.ZERO
	var straight: Vector2 = Vector2(towards).normalized()
	if not lost and not _is_beside_a_wall(here):
		return straight
	# Beside a wall, and out of one, the middle of the next cell is the safe way.
	return at.direction_to(_centre(_index(here + towards)))


func _begin(start: int) -> void:
	_distance.fill(NONE)
	_queue.clear()
	_head = 0
	if start != NONE:
		_distance[start] = 0
		_queue.append(start)


func _finish_step() -> void:
	if _step == Step.REACH and _best != NONE:
		goal = _centre(_best)
		_begin(_best)
		_step = Step.FLOW
	else:
		_step = Step.READY


func _spread(index: int) -> void:
	var here: Vector2i = _position(index)
	for side: Vector2i in DIRECTIONS:
		var next: int = _index(here + side)
		if next == NONE or _distance[next] != NONE:
			continue
		if _is_open(next) and _is_passable(here, side):
			_distance[next] = _distance[index] + 1
			_queue.append(next)


## Nobody squeezes diagonally past the corner of a wall.
func _is_passable(here: Vector2i, side: Vector2i) -> bool:
	if side.x == 0 or side.y == 0:
		return true
	return (
		_is_open(_index(here + Vector2i(side.x, 0)))
		and _is_open(_index(here + Vector2i(0, side.y)))
	)


func _is_beside_a_wall(here: Vector2i) -> bool:
	for side: Vector2i in DIRECTIONS:
		if not _is_open(_index(here + side)):
			return true
	return false


func _is_open(index: int) -> bool:
	if index == NONE:
		return false
	if _cells[index] == Cell.UNKNOWN:
		_cells[index] = Cell.OPEN if _look_up(_centre(index)) else Cell.CLOSED
	return _cells[index] == Cell.OPEN


## The map knows best. Sandboxes without a map are asked for their walls.
func _look_up(at: Vector2) -> bool:
	var location: MapLocation = NightMapGrid.location_at(_host.get_tree(), at)
	if location != null:
		return NightMapGrid.of(location).is_open(location.world_to_cell(at), level)
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = Layers.mask([Layers.Category.SOLID, Layers.Category.LOW], level)
	return _host.get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


func _half() -> Vector2:
	return Vector2.ONE * Units.m(SIDE) / 2.0


func _cell_of(at: Vector2) -> Vector2i:
	return Vector2i((at / Units.PER_METRE).floor())


func _index(cell: Vector2i) -> int:
	var local: Vector2i = cell - _corner
	if local.x < 0 or local.y < 0 or local.x >= SIDE or local.y >= SIDE:
		return NONE
	return local.y * SIDE + local.x


func _position(index: int) -> Vector2i:
	@warning_ignore("integer_division")
	return _corner + Vector2i(index % SIDE, index / SIDE)


func _centre(index: int) -> Vector2:
	return (Vector2(_position(index)) + Vector2.ONE * 0.5) * Units.PER_METRE
