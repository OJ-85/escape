class_name RegionGround
extends RefCounted
## Turns a RegionFill into a MapLocation, so that WorldStreamer builds the ground between the
## locations chunk by chunk, exactly like a compiled map.

const FULL: int = MapPart.CELLS
const NAME: String = "ground"
## Splits each cell into a middle and a rim as wide as the clearance of tools/mapc, because a
## body needs that much room beside a wall. In world units from the corner of the cell.
const CLEARANCE: int = 12
const CELL: int = 32
const PIECES: int = 3

var _fill: RegionFill = null
var _size: Vector2i = Vector2i.ZERO
## 1 for every cell somebody can walk on.
var _open: PackedByteArray = []


static func build(fill: RegionFill) -> MapLocation:
	return RegionGround.new(fill)._build()


func _init(fill: RegionFill) -> void:
	_fill = fill
	_size = fill.size
	_open.resize(fill.cells.size())
	for index: int in fill.cells.size():
		_open[index] = 1 if RegionFill.is_walkable_kind(fill.cells[index]) else 0


func _build() -> MapLocation:
	var def: RegionDef = _fill.plan.def
	var location: MapLocation = MapLocation.new()
	# The second word of a location ID names the region, and with it the look of plain tiles.
	location.location_id = StringName("location.%s.%s" % [String(def.id).get_slice(".", 1), NAME])
	location.name = "Ground"
	location.name_key = def.name_key
	location.size_cells = _size
	location.position = def.corner()
	var parts: Dictionary[Vector2i, MapPart] = {}
	for y: int in ceili(_size.y / float(FULL)):
		for x: int in ceili(_size.x / float(FULL)):
			var chunk: Vector2i = Vector2i(x, y)
			parts[chunk] = _part(chunk)
	_add_things(parts)
	location.parts.assign(parts.values())
	return location


func _add_things(parts: Dictionary[Vector2i, MapPart]) -> void:
	for prop: Dictionary in _fill.props:
		var cell: Vector2i = prop["cell"]
		var part: MapPart = parts[_chunk_of(cell)]
		part.prop_cells.append(cell % FULL)
		part.prop_assets.append(prop["asset"] as String)
		part.prop_angles.append(prop["angle"] as float)
	for marker: Dictionary in _fill.markers:
		parts[_chunk_of(marker["cell"] as Vector2i)].markers.append(marker)


static func _chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(Vector2(cell) / FULL)


func _part(chunk: Vector2i) -> MapPart:
	var part: MapPart = MapPart.new()
	part.chunk = chunk
	part.level = Layers.Level.STREET
	var letters: Dictionary[int, int] = {}
	var bodies: Dictionary[int, PackedByteArray] = {}
	var is_plain: bool = true
	for y: int in FULL:
		var row: PackedByteArray = []
		row.resize(FULL)
		row.fill(MapPart.NO_TILE)
		for x: int in FULL:
			var cell: Vector2i = chunk * FULL + Vector2i(x, y)
			if cell.x >= _size.x or cell.y >= _size.y:
				is_plain = false
				continue
			var index: int = cell.y * _size.x + cell.x
			var tile: int = _fill.tiles[index]
			if tile != RegionFill.NO_TILE:
				if not letters.has(tile):
					letters[tile] = MapPart.FIRST_TILE + letters.size()
					part.palette.append(_fill.palette[tile])
				row[x] = letters[tile]
			var kind: int = _fill.cells[index]
			if kind != RegionFill.Cell.OPEN:
				is_plain = false
				if not bodies.has(kind):
					bodies[kind] = PackedByteArray()
					bodies[kind].resize(FULL * FULL)
				bodies[kind][y * FULL + x] = 1
		part.ground.append(row.get_string_from_ascii())
	part.solid = _rects(bodies, RegionFill.Cell.SOLID)
	part.low = _rects(bodies, RegionFill.Cell.LOW)
	part.veil = _rects(bodies, RegionFill.Cell.VEIL)
	_add_walkable(part, is_plain and _is_rim_open(chunk))
	return part


func _rects(bodies: Dictionary[int, PackedByteArray], kind: RegionFill.Cell) -> PackedInt32Array:
	var numbers: PackedInt32Array = []
	if bodies.has(kind):
		for rect: Rect2i in merge(bodies[kind], FULL):
			numbers.append_array([rect.position.x, rect.position.y, rect.size.x, rect.size.y])
	return numbers


## Covers the marked squares of a grid with few rectangles, growing right and then down.
static func merge(marks: PackedByteArray, width: int) -> Array[Rect2i]:
	var left: PackedByteArray = marks.duplicate()
	var result: Array[Rect2i] = []
	var height: int = floori(left.size() / float(width))
	var start: int = left.find(1)
	while start >= 0:
		var x: int = start % width
		var y: int = floori(start / float(width))
		var end_x: int = x
		while end_x < width and left[y * width + end_x] == 1:
			end_x += 1
		var end_y: int = y + 1
		while end_y < height and _is_run(left, end_y * width, x, end_x, width):
			end_y += 1
		for row: int in range(y, end_y):
			for index: int in range(row * width + x, row * width + end_x):
				left[index] = 0
		result.append(Rect2i(x, y, end_x - x, end_y - y))
		start = left.find(1, start)
	return result


## A run of exactly the same length, so that wide areas are not cut into odd steps.
static func _is_run(marks: PackedByteArray, row: int, from: int, to: int, width: int) -> bool:
	if from > 0 and marks[row + from - 1] == 1:
		return false
	if to < width and marks[row + to] == 1:
		return false
	for index: int in range(row + from, row + to):
		if marks[index] == 0:
			return false
	return true


# --- Walkable area


func _is_open(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < _size.x and y < _size.y and _open[y * _size.x + x] == 1


func _is_rim_open(chunk: Vector2i) -> bool:
	var from: Vector2i = chunk * FULL
	for along: int in range(-1, FULL + 1):
		if not (
			_is_open(from.x + along, from.y - 1)
			and _is_open(from.x + along, from.y + FULL)
			and _is_open(from.x - 1, from.y + along)
			and _is_open(from.x + FULL, from.y + along)
		):
			return false
	return true


func _add_walkable(part: MapPart, is_plain: bool) -> void:
	var rects: Array[Rect2i] = []
	if is_plain:
		rects.append(Rect2i(0, 0, FULL * PIECES, FULL * PIECES))
	else:
		rects = merge(_pieces(part.chunk), FULL * PIECES)
	if rects.is_empty():
		return
	# The engine joins two polygons of one area only along a side with the same ends, so
	# every corner of a neighbour becomes a corner of this one too.
	var by_x: Dictionary[int, Dictionary] = {}
	var by_y: Dictionary[int, Dictionary] = {}
	for rect: Rect2i in rects:
		for x: int in [rect.position.x, rect.end.x]:
			for y: int in [rect.position.y, rect.end.y]:
				by_x.get_or_add(x, {})[y] = true
				by_y.get_or_add(y, {})[x] = true
	var points: Dictionary[Vector2i, int] = {}
	for rect: Rect2i in rects:
		var corners: Array[Vector2i] = []
		for x: int in _between(by_y[rect.position.y], rect.position.x, rect.end.x):
			corners.append(Vector2i(x, rect.position.y))
		for y: int in _between(by_x[rect.end.x], rect.position.y, rect.end.y):
			corners.append(Vector2i(rect.end.x, y))
		var back: Array[int] = _between(by_y[rect.end.y], rect.position.x, rect.end.x)
		back.reverse()
		for x: int in back:
			corners.append(Vector2i(x, rect.end.y))
		var up: Array[int] = _between(by_x[rect.position.x], rect.position.y, rect.end.y)
		up.reverse()
		for y: int in up:
			corners.append(Vector2i(rect.position.x, y))
		var polygon: PackedInt32Array = []
		for corner: Vector2i in corners:
			if not points.has(corner):
				points[corner] = points.size()
			if polygon.is_empty() or polygon[-1] != points[corner]:
				polygon.append(points[corner])
		polygon.remove_at(polygon.size() - 1)
		part.walk_polygons.append(polygon)
	for corner: Vector2i in points:
		part.walk_points.append(Vector2(_units(corner.x), _units(corner.y)))


static func _between(values: Dictionary, low: int, high: int) -> Array[int]:
	var result: Array[int] = []
	for value: int in values:
		if value >= low and value <= high:
			result.append(value)
	result.sort()
	return result


## The world units of a line between pieces, from the corner of the chunk.
static func _units(line: int) -> int:
	var rim: Array[int] = [0, CLEARANCE, CELL - CLEARANCE]
	return floori(line / float(PIECES)) * CELL + rim[line % PIECES]


## Marks the pieces of the chunk's own cells that are far enough from every obstacle.
func _pieces(chunk: Vector2i) -> PackedByteArray:
	var width: int = FULL * PIECES
	var marks: PackedByteArray = []
	marks.resize(width * width)
	for y: int in FULL:
		for x: int in FULL:
			var at: Vector2i = chunk * FULL + Vector2i(x, y)
			if not _is_open(at.x, at.y):
				continue
			if _fill.cell_kind(at) == RegionFill.Cell.PLACE_OPEN:
				continue
			for piece_y: int in PIECES:
				for piece_x: int in PIECES:
					var side: Vector2i = Vector2i(piece_x - 1, piece_y - 1)
					if (
						_is_open(at.x + side.x, at.y)
						and _is_open(at.x, at.y + side.y)
						and _is_open(at.x + side.x, at.y + side.y)
					):
						marks[(y * PIECES + piece_y) * width + x * PIECES + piece_x] = 1
	return marks
