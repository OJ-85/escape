class_name NightMapGrid
extends RefCounted
## Which cells of a location can be walked on, from the compiled map. Unlike physics and
## navigation it also knows the parts that are not loaded. Closed things count as closed:
## doors, windows and containers bar the way.

const BARS: Array[StringName] = [&"door", &"window", &"container"]
const META: StringName = &"night_map_grid"

var location: MapLocation = null
var size: Vector2i = Vector2i.ZERO

## One byte per cell for each level, 1 where one can stand.
var _open: Array[PackedByteArray] = []


## Built once for each location, on first use.
static func of(place: MapLocation) -> NightMapGrid:
	if not place.has_meta(META):
		place.set_meta(META, NightMapGrid.new(place))
	return place.get_meta(META) as NightMapGrid


## The location at a point of the world, or null.
static func location_at(tree: SceneTree, at: Vector2) -> MapLocation:
	for node: Node in tree.get_nodes_in_group(MapLocation.GROUP):
		if (node as MapLocation).bounds().has_point(at):
			return node as MapLocation
	return null


func _init(place: MapLocation) -> void:
	location = place
	size = place.size_cells
	for _level: int in Layers.LEVEL_COUNT:
		var cells: PackedByteArray = []
		cells.resize(size.x * size.y)
		_open.append(cells)
	for part: MapPart in place.parts:
		_read(part)


func is_open(cell: Vector2i, level: Layers.Level) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= size.x or cell.y >= size.y:
		return false
	return _open[level][cell.y * size.x + cell.x] == 1


## All cells of a level, row by row: 1 where one can stand. Not to be changed.
func cells_of(level: Layers.Level) -> PackedByteArray:
	return _open[level]


func _read(part: MapPart) -> void:
	var corner: Vector2i = part.chunk * MapPart.CELLS
	for y: int in part.ground.size():
		for x: int in part.ground[y].length():
			if part.ground[y].unicode_at(x) != MapPart.NO_TILE:
				_write(corner + Vector2i(x, y), part.level, 1)
	for numbers: PackedInt32Array in [part.solid, part.low, part.gap]:
		for rect: Rect2 in MapPart.rects(numbers, 1.0):
			for y: int in range(int(rect.position.y), ceili(rect.end.y)):
				for x: int in range(int(rect.position.x), ceili(rect.end.x)):
					_write(corner + Vector2i(x, y), part.level, 0)
	for data: Dictionary in part.markers:
		if data["type"] in BARS:
			_write(data["cell"] as Vector2i, part.level, 0)


func _write(cell: Vector2i, level: Layers.Level, value: int) -> void:
	if cell.x < size.x and cell.y < size.y:
		_open[level][cell.y * size.x + cell.x] = value
