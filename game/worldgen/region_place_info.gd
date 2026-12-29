class_name RegionPlaceInfo
extends RefCounted
## What the generator needs to know about a location before it is placed: its size, its ways
## in, and which cells of its street level can be walked on. Read once from the compiled map.

const NO_GROUND: int = 255
const FOLDER: String = "res://content/locations"

## Markers that leave the ground they are on free to look at.
const WITHOUT_BODY: Array[StringName] = [&"room", &"spawn", &"light", &"vault", &"window", &"door"]

static var _known: Dictionary[StringName, RegionPlaceInfo] = {}

var id: StringName = &""
var name_key: StringName = &""
var size: Vector2i = Vector2i.ZERO
var exits: Array[Vector2i] = []
var is_den: bool = false
var tags: PackedStringArray = []
## One byte for each cell, row by row. 1 where somebody can walk.
var open: PackedByteArray = []
## The ground of the street level: for each cell an index into `ground_names`, or NO_GROUND.
var ground: PackedByteArray = []
var ground_names: PackedStringArray = []
## Walls of the street level, in cells. The map draws them.
var walls: Array[Rect2] = []
## The markers of the street level alone, by type.
var on_street: Dictionary[StringName, Array] = {}
## Cells of the street level where something stands, or that somebody uses.
var things: Dictionary[Vector2i, bool] = {}

var _markers: Dictionary[StringName, Array] = {}


static func of(location_id: StringName) -> RegionPlaceInfo:
	if not _known.has(location_id):
		var scene: PackedScene = load_scene(location_id)
		if scene == null:
			return null
		var location: MapLocation = scene.instantiate() as MapLocation
		_known[location_id] = RegionPlaceInfo.new(location)
		location.free()
	return _known[location_id]


## False for a location that has left the game.
static func exists(location_id: StringName) -> bool:
	return _known.has(location_id) or _path_of(location_id) != ""


## The compiled map of a location. Those of a test region are in a folder that starts with _.
static func load_scene(location_id: StringName) -> PackedScene:
	var path: String = _path_of(location_id)
	if path != "":
		return load(path) as PackedScene
	push_error("There is no compiled map for %s" % location_id)
	return null


static func _path_of(location_id: StringName) -> String:
	var words: PackedStringArray = String(location_id).split(".")
	if words.size() == 3:
		for folder: String in [words[1], "_" + words[1]]:
			var path: String = "%s/%s/%s.tscn" % [FOLDER, folder, words[2]]
			if ResourceLoader.exists(path):
				return path
	return ""


func _init(location: MapLocation) -> void:
	id = location.location_id
	name_key = location.name_key
	size = location.size_cells
	tags = location.tags
	open.resize(size.x * size.y)
	ground.resize(size.x * size.y)
	ground.fill(NO_GROUND)
	for part: MapPart in location.parts:
		for data: Dictionary in part.markers:
			var type: StringName = data["type"]
			if not _markers.has(type):
				_markers[type] = []
			_markers[type].append(data)
		if part.level == Layers.Level.STREET:
			_read_street(part)
	exits = marker_cells(&"exit")
	is_den = _markers.has(&"den")


## Every marker of a type, on any level, as compiled: {type, cell, props}.
func markers(type: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.assign(_markers.get(type, []))
	return result


func marker_cells(type: StringName) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for data: Dictionary in markers(type):
		result.append(data["cell"] as Vector2i)
	return result


## The side of the place that a cell is nearest to, as a direction.
func side_of(cell: Vector2i) -> Vector2i:
	var to_side: Dictionary[Vector2i, int] = {
		Vector2i.DOWN: size.y - 1 - cell.y,
		Vector2i.UP: cell.y,
		Vector2i.LEFT: cell.x,
		Vector2i.RIGHT: size.x - 1 - cell.x,
	}
	var nearest: Vector2i = Vector2i.DOWN
	for side: Vector2i in to_side:
		if to_side[side] < to_side[nearest]:
			nearest = side
	return nearest


func is_open(cell: Vector2i) -> bool:
	return open[cell.y * size.x + cell.x] == 1


func _read_street(part: MapPart) -> void:
	var corner: Vector2i = part.chunk * MapPart.CELLS
	var names: PackedInt32Array = []
	for tile: String in part.palette:
		if not ground_names.has(tile):
			ground_names.append(tile)
		names.append(ground_names.find(tile))
	for y: int in part.ground.size():
		for x: int in part.ground[y].length():
			var code: int = part.ground[y].unicode_at(x)
			if code != MapPart.NO_TILE:
				var cell: Vector2i = corner + Vector2i(x, y)
				_set_open(cell, 1)
				ground[cell.y * size.x + cell.x] = names[code - MapPart.FIRST_TILE]
	for numbers: PackedInt32Array in [part.solid, part.low, part.gap]:
		for rect: Rect2 in MapPart.rects(numbers, 1.0):
			for y: int in range(int(rect.position.y), int(rect.end.y)):
				for x: int in range(int(rect.position.x), int(rect.end.x)):
					_set_open(corner + Vector2i(x, y), 0)
	for rect: Rect2 in MapPart.rects(part.solid, 1.0):
		walls.append(Rect2(rect.position + Vector2(corner), rect.size))
	for at: Vector2i in part.prop_cells:
		things[corner + at] = true
	for data: Dictionary in part.markers:
		var type: StringName = data["type"]
		var cell: Vector2i = data["cell"]
		if type in [&"window", &"container"]:
			_set_open(cell, 0)
		if not type in WITHOUT_BODY:
			things[cell] = true
		if not on_street.has(type):
			on_street[type] = []
		on_street[type].append(data)


func _set_open(cell: Vector2i, value: int) -> void:
	open[cell.y * size.x + cell.x] = value
