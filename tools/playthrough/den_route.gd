class_name DenRoute
extends RefCounted
## Finds a way through a den that keeps clear of sleepers, water and growth, as a careful
## player would. Works on the cells of its map, so a den can be drawn again.

const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
## How far from sleepers, best first. A narrow passage may leave less.
const CLEARANCES_M: Array[float] = [2.5, 1.5, 0.0]

var _player: Node2D
var _den: MapLocation


func _init(player: Node2D, den: MapLocation) -> void:
	_player = player
	_den = den


## The cells from the player to one beside `goal`. Empty when there is no way.
func to(goal: Vector2) -> Array[Vector2i]:
	for clear_m: float in CLEARANCES_M:
		var cells: Array[Vector2i] = _search(_den.world_to_cell(goal), clear_m)
		if not cells.is_empty():
			return cells
	return []


func _search(goal: Vector2i, clear_m: float) -> Array[Vector2i]:
	var start: Vector2i = _den.world_to_cell(_player.global_position)
	var came_from: Dictionary[Vector2i, Vector2i] = {start: start}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		if absi(cell.x - goal.x) + absi(cell.y - goal.y) <= 1:
			var cells: Array[Vector2i] = [cell]
			while came_from[cells[0]] != cells[0]:
				cells.push_front(came_from[cells[0]])
			return cells
		for side: Vector2i in SIDES:
			var next: Vector2i = cell + side
			if not came_from.has(next) and _is_free(_den.cell_to_world(next), clear_m):
				came_from[next] = cell
				queue.append(next)
	return []


func _is_free(at: Vector2, clear_m: float) -> bool:
	if not _den.bounds().has_point(at):
		return false
	for node: Node in _player.get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Node2D = node as Node2D
		if LevelBody.level_of(infected) != Layers.Level.BELOW:
			continue
		if infected.global_position.distance_to(at) < Units.m(clear_m):
			return false
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = (
		Layers.bit(Layers.Category.SOLID, Layers.Level.BELOW)
		| Layers.bit(Layers.Category.LOW, Layers.Level.BELOW)
	)
	for hit: Dictionary in _player.get_world_2d().direct_space_state.intersect_point(query):
		var body: Node = hit["collider"] as Node
		if not (body is MapDoor or body.get_parent() is MapDoor or body == _player):
			return false
	return true
