class_name EncounterWays
extends RefCounted
## Takes the ground under the big things of an encounter out of the walkable area, so that
## everybody finds a way around them, and gives it back when the encounter goes.

## The walkable area of the maps keeps this far from walls. It suits every body on the street.
const MARGIN: float = 13.0
## Corners nearer than this are one corner. The engine only joins edges that share both ends.
const TOUCH: float = 1.0

var _boxes: Array[PackedVector2Array] = []
## What each region was before, by the region.
var _before: Dictionary[NavigationRegion2D, NavigationPolygon] = {}
var _streamer: WorldStreamer = null


func _init(tree: SceneTree) -> void:
	_streamer = WorldStreamer.current(tree)
	_bus().chunk_loaded.connect(_carve_chunk)


## Closes the ground under a box of this size in units.
func close(box: Transform2D, size: Vector2) -> void:
	var half: Vector2 = size / 2.0 + Vector2.ONE * MARGIN
	var corners: PackedVector2Array = [
		-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)
	]
	_boxes.append(box * corners)
	if _streamer == null:
		return
	for chunk: MapChunk in _streamer.chunks():
		if chunk.is_built:
			_carve_chunk(chunk)


func open_all() -> void:
	_bus().chunk_loaded.disconnect(_carve_chunk)
	for region: Variant in _before.keys():
		if is_instance_valid(region):
			(region as NavigationRegion2D).navigation_polygon = _before[region]
	_before.clear()
	_boxes.clear()


func _bus() -> WorldMapEvents:
	return Events.domain(&"world_map") as WorldMapEvents


func _carve_chunk(chunk: MapChunk) -> void:
	if chunk.part.level != Layers.Level.STREET or _boxes.is_empty():
		return
	for child: Node in chunk.get_children():
		var region: NavigationRegion2D = child as NavigationRegion2D
		if region == null:
			continue
		var whole: NavigationPolygon = _before.get(region, region.navigation_polygon)
		var local: Array[PackedVector2Array] = []
		for box: PackedVector2Array in _boxes:
			local.append(region.global_transform.affine_inverse() * box)
		var carved: NavigationPolygon = carve(whole, local)
		if carved != whole:
			_before[region] = whole
			region.navigation_polygon = carved


## The area without the boxes, which must be convex and turn the way `close` makes them.
## Returns the area itself when no box touches it.
static func carve(area: NavigationPolygon, boxes: Array[PackedVector2Array]) -> NavigationPolygon:
	var pieces: Array[PackedVector2Array] = []
	for index: int in area.get_polygon_count():
		var points: PackedVector2Array = []
		for corner: int in area.get_polygon(index):
			points.append(area.vertices[corner])
		pieces.append(points)
	var is_touched: bool = false
	for box: PackedVector2Array in boxes:
		var left: Array[PackedVector2Array] = []
		for piece: PackedVector2Array in pieces:
			if Geometry2D.intersect_polygons(piece, box).is_empty():
				left.append(piece)
			else:
				is_touched = true
				left.append_array(_around(piece, box))
		pieces = left
	return _join(pieces) if is_touched else area


## Cuts along one side of the box after another and keeps what lies outside.
static func _around(
	piece: PackedVector2Array, box: PackedVector2Array
) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	var rest: PackedVector2Array = piece
	for index: int in box.size():
		var from: Vector2 = box[index]
		var out: Vector2 = from.direction_to(box[(index + 1) % box.size()]).rotated(-PI / 2.0)
		var outside: PackedVector2Array = _half(rest, from, out)
		if outside.size() >= 3:
			result.append(outside)
		rest = _half(rest, from, -out)
		if rest.size() < 3:
			break
	return result


## The part of a convex piece on the side of the line that `towards` points to.
static func _half(piece: PackedVector2Array, on: Vector2, towards: Vector2) -> PackedVector2Array:
	var result: PackedVector2Array = []
	for index: int in piece.size():
		var a: Vector2 = piece[index]
		var b: Vector2 = piece[(index + 1) % piece.size()]
		var side_a: float = (a - on).dot(towards)
		var side_b: float = (b - on).dot(towards)
		if side_a >= 0.0:
			result.append(a)
		if side_a * side_b < 0.0:
			result.append(a.lerp(b, side_a / (side_a - side_b)))
	return result


## Makes neighbours share their corners: a corner on another piece's edge becomes its corner too.
static func _join(pieces: Array[PackedVector2Array]) -> NavigationPolygon:
	var corners: PackedVector2Array = []
	var outlines: Array[PackedInt32Array] = []
	for piece: PackedVector2Array in pieces:
		var outline: PackedInt32Array = []
		for point: Vector2 in piece:
			var number: int = _corner(corners, point)
			if not outline.has(number):
				outline.append(number)
		if outline.size() >= 3:
			outlines.append(outline)
	var result: NavigationPolygon = NavigationPolygon.new()
	result.vertices = corners
	for outline: PackedInt32Array in outlines:
		var full: PackedInt32Array = []
		for index: int in outline.size():
			var a: int = outline[index]
			var b: int = outline[(index + 1) % outline.size()]
			full.append(a)
			full.append_array(_between(corners, a, b, outline))
		result.add_polygon(full)
	return result


static func _corner(corners: PackedVector2Array, point: Vector2) -> int:
	for index: int in corners.size():
		if corners[index].distance_squared_to(point) < TOUCH * TOUCH:
			return index
	corners.append(point)
	return corners.size() - 1


## The corners that lie on the edge from a to b, in that order.
static func _between(
	corners: PackedVector2Array, a: int, b: int, outline: PackedInt32Array
) -> Array[int]:
	var result: Array[int] = []
	var from: Vector2 = corners[a]
	var to: Vector2 = corners[b]
	for index: int in corners.size():
		if outline.has(index):
			continue
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(corners[index], from, to)
		if near.distance_squared_to(corners[index]) < TOUCH * TOUCH:
			result.append(index)
	result.sort_custom(
		func(one: int, two: int) -> bool:
			return from.distance_squared_to(corners[one]) < from.distance_squared_to(corners[two])
	)
	return result
