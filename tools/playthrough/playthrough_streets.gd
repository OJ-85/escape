class_name PlaythroughStreets
extends RefCounted
## Which cells of the open region a careful person walks on, and the way over them.

## The region it was made for.
var region: StringName = &""

var _grid: AStarGrid2D = null


func _init(tree: SceneTree) -> void:
	region = RegionService.current().region_id
	_grid = _make_grid(tree, RegionPlay.current(tree).fill)


func way(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	return _grid.get_id_path(_open_cell(from), to, true)


## Goes round a cell where something bad happened, unless there is no other way.
func avoid(centre: Vector2i, radius: int, weight: float) -> void:
	var area: Rect2i = Rect2i(centre, Vector2i.ONE).grow(radius)
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var cell: Vector2i = Vector2i(x, y)
			if not _grid.is_in_boundsv(cell) or _grid.is_point_solid(cell):
				continue
			if Vector2(cell).distance_to(Vector2(centre)) <= radius:
				_grid.set_point_weight_scale(cell, _grid.get_point_weight_scale(cell) + weight)


## Prefers open streets to walking through houses, where doors and sleepers wait.
func _make_grid(tree: SceneTree, fill: RegionFill) -> AStarGrid2D:
	var grid: AStarGrid2D = AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, fill.size)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y: int in fill.size.y:
		for x: int in fill.size.x:
			var cell: Vector2i = Vector2i(x, y)
			if not fill.is_walkable(cell):
				grid.set_point_solid(cell)
			elif fill.cell_kind(cell) == RegionFill.Cell.PLACE_OPEN:
				grid.set_point_weight_scale(cell, 1.5)
	for node: Node in tree.get_nodes_in_group(MapLocation.GROUP):
		for marker: MapMarker in (node as MapLocation).markers(&"door"):
			if marker.level != Layers.Level.STREET:
				continue
			var cell: Vector2i = fill.plan.world_to_cell(marker.global_position())
			if not grid.is_in_boundsv(cell):
				continue
			if marker.text("lock") != "":
				grid.set_point_solid(cell)
			else:
				grid.set_point_weight_scale(cell, 12.0)
	return grid


## The player may stand on the edge of a cell that counts as shut.
func _open_cell(cell: Vector2i) -> Vector2i:
	if not _grid.is_point_solid(cell):
		return cell
	for ring: int in range(1, 4):
		for y: int in range(-ring, ring + 1):
			for x: int in range(-ring, ring + 1):
				if not _grid.is_point_solid(cell + Vector2i(x, y)):
					return cell + Vector2i(x, y)
	return cell
